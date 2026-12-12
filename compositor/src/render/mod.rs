//! Window visuals: rounded corners, soft shadows, server-side titlebars, focus border, and the
//! scene (everything the space would draw) assembled from them.

pub mod border;
pub mod rounded;
pub mod shadow;
pub mod ssd;

use std::time::Instant;

use smithay::{
    backend::{
        allocator::Fourcc,
        renderer::{
            Bind, Offscreen, Renderer,
            damage::OutputDamageTracker,
            element::{
                Kind,
                memory::{MemoryRenderBuffer, MemoryRenderBufferRenderElement},
                surface::{WaylandSurfaceRenderElement, render_elements_from_surface_tree},
                texture::TextureRenderElement,
            },
            gles::{GlesPixelProgram, GlesRenderer, GlesTexProgram, GlesTexture, element::PixelShaderElement},
        },
    },
    desktop::{LayerSurface, PopupManager, layer_map_for_output},
    output::Output,
    reexports::wayland_server::protocol::wl_surface::WlSurface,
    utils::{Buffer, Logical, Physical, Point, Rectangle, Scale, Size, Transform},
    wayland::shell::wlr_layer::Layer,
};

use self::{
    rounded::ClippedSurface,
    ssd::{TITLE_H, TitleKey},
};
use crate::{
    config::{Decoration, parse_color},
    state::LunariaState,
    wm::{
        WindowId,
        animations::{Xform, ease_out},
    },
};

smithay::backend::renderer::element::render_elements! {
    /// Everything the compositor draws except the cursor and the lock screen.
    pub SceneElement<=GlesRenderer>;
    Surface = WaylandSurfaceRenderElement<GlesRenderer>,
    Clipped = ClippedSurface,
    Shader = PixelShaderElement,
    Titlebar = MemoryRenderBufferRenderElement<GlesRenderer>,
    Texture = TextureRenderElement<GlesTexture>,
}

/// The compiled shaders.
#[derive(Clone)]
pub struct Fx {
    clip: GlesTexProgram,
    shadow: GlesPixelProgram,
    border: GlesPixelProgram,
}

/// A value cached together with the inputs it was built from.
pub struct Cached<K, E>(Option<(K, E)>);

impl<K, E> Default for Cached<K, E> {
    fn default() -> Self {
        Self(None)
    }
}

impl<K: PartialEq, E: Clone> Cached<K, E> {
    fn get(&mut self, key: K, make: impl FnOnce(&K) -> E) -> E {
        if let Some((k, e)) = &self.0
            && *k == key
        {
            return e.clone();
        }
        let e = make(&key);
        self.0 = Some((key, e.clone()));
        e
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
struct BorderKey {
    frame: Rectangle<i32, Logical>,
    radius: f32,
    width: f32,
    color: [f32; 4],
    alpha: f32,
}

/// Per-window render caches, so unchanged windows keep their element ids (and cost no damage).
#[derive(Default)]
pub struct Deco {
    shadow: Cached<shadow::Params, PixelShaderElement>,
    border: Cached<BorderKey, PixelShaderElement>,
    title: Option<(TitleKey, MemoryRenderBuffer)>,
}

/// Per-layer-surface state: when it appeared (for the fade) and its shadow cache.
pub struct LayerFx {
    born: Instant,
    shadow: Cached<shadow::Params, PixelShaderElement>,
}

struct Opts {
    /// Global point that maps to the render target's origin.
    origin: Point<i32, Logical>,
    xform: Option<Xform>,
    popups: bool,
    shadow: bool,
}

fn layer_of(c: [f32; 4], blur: f32, spread: f32, offset_y: f32) -> shadow::Layer {
    shadow::Layer { blur, spread, offset_y, color: c }
}

impl LunariaState {
    fn ensure_fx(&mut self, renderer: &mut GlesRenderer) {
        if self.fx.is_some() || self.fx_failed {
            return;
        }
        let built = (|| {
            Ok::<_, smithay::backend::renderer::gles::GlesError>(Fx {
                clip: rounded::compile(renderer)?,
                shadow: shadow::compile(renderer)?,
                border: border::compile(renderer)?,
            })
        })();
        match built {
            Ok(fx) => self.fx = Some(fx),
            Err(err) => {
                tracing::error!(%err, "window effect shaders failed to compile; windows are drawn plain");
                self.fx_failed = true;
            }
        }
    }

    /// Whether the compositor draws a titlebar for this window.
    pub fn is_ssd(&self, id: WindowId) -> bool {
        use smithay::reexports::wayland_protocols::xdg::decoration::zv1::server::zxdg_toplevel_decoration_v1::Mode;
        let Some(m) = self.wm.get(id) else { return false };
        if m.fullscreen {
            return false;
        }
        let Some(t) = m.window.toplevel() else { return false };
        // Lunaria apps draw their own frame.
        if Self::app_id_of(t.wl_surface()).is_some_and(|a| a.starts_with("lunaria-")) {
            return false;
        }
        t.with_pending_state(|s| s.decoration_mode == Some(Mode::ServerSide))
    }

    /// Height of the titlebar above the window's content.
    pub fn deco_top(&self, id: WindowId) -> i32 {
        if self.is_ssd(id) { TITLE_H } else { 0 }
    }

    /// The window's frame in global coordinates: content geometry plus the titlebar above it.
    pub fn frame_rect(&self, id: WindowId) -> Option<Rectangle<i32, Logical>> {
        let m = self.wm.get(id)?;
        let loc = self.space.element_location(&m.window)?;
        let size = m.window.geometry().size;
        let top = self.deco_top(id);
        Some(Rectangle::new((loc.x, loc.y - top).into(), (size.w, size.h + top).into()))
    }

    /// What a pointer at `pos` grabs on a server-side frame: a button, the titlebar or an edge.
    /// A client-drawn window or a window above in the stack that covers `pos` yields `None`.
    pub fn ssd_hit(&self, pos: Point<f64, Logical>) -> Option<(WindowId, ssd::Hit)> {
        for window in self.space.elements().rev() {
            let Some(id) = self.wm.id_of(window) else { continue };
            let Some(frame) = self.frame_rect(id) else { continue };
            if self.is_ssd(id) {
                let maximized = self.wm.get(id).is_some_and(|m| m.maximized);
                if let Some(hit) = ssd::hit_test(frame, pos, maximized) {
                    return Some((id, hit));
                }
            }
            if frame.to_f64().contains(pos) {
                return None;
            }
        }
        None
    }

    /// Everything the windows and layer surfaces of `output` draw, front to back.
    pub fn scene_elements(&mut self, renderer: &mut GlesRenderer, output: &Output) -> Vec<SceneElement> {
        self.ensure_fx(renderer);
        let fx = self.fx.clone();
        let now = Instant::now();
        let Some(out_geo) = self.space.output_geometry(output) else {
            return Vec::new();
        };
        let scale = output.current_scale().fractional_scale();
        let dec = self.config.decoration.clone();

        for m in &mut self.wm.windows {
            if m.anim.is_some_and(|a| a.done(now)) {
                m.anim = None;
            }
        }
        self.wm.ghosts.retain(|g| !g.done(now));

        let collect_layers = |kinds: &[Layer]| -> Vec<(LayerSurface, Rectangle<i32, Logical>)> {
            let map = layer_map_for_output(output);
            kinds
                .iter()
                .flat_map(|k| {
                    map.layers_on(*k)
                        .rev()
                        .filter_map(|l| map.layer_geometry(l).map(|g| (l.clone(), g)))
                        .collect::<Vec<_>>()
                })
                .collect()
        };
        let upper = collect_layers(&[Layer::Overlay, Layer::Top]);
        let lower = collect_layers(&[Layer::Bottom, Layer::Background]);

        let mut out: Vec<SceneElement> = Vec::new();
        self.layer_scene(renderer, fx.as_ref(), scale, &upper, now, &mut out);

        for g in &self.wm.ghosts {
            let (rect, alpha) = g.at(now);
            let loc = (rect.loc - out_geo.loc.to_f64()).to_physical(scale);
            out.push(SceneElement::Texture(TextureRenderElement::from_static_texture(
                g.id.clone(),
                renderer.context_id(),
                loc,
                g.texture.clone(),
                1,
                Transform::Normal,
                Some(alpha),
                Some(Rectangle::from_size(g.size.to_f64())),
                Some(((rect.size.w).round() as i32, (rect.size.h).round() as i32).into()),
                None,
                Kind::Unspecified,
            )));
        }

        let ids: Vec<WindowId> = self.space.elements().rev().filter_map(|w| self.wm.id_of(w)).collect();
        let opts = Opts { origin: out_geo.loc, xform: None, popups: true, shadow: true };
        for id in ids {
            self.window_scene(renderer, fx.as_ref(), id, scale, &dec, &opts, now, &mut out);
        }

        self.layer_scene(renderer, fx.as_ref(), scale, &lower, now, &mut out);
        self.layer_fx.retain(|s, _| smithay::utils::IsAlive::alive(s));
        out
    }

    #[allow(clippy::too_many_arguments)]
    fn window_scene(
        &mut self,
        renderer: &mut GlesRenderer,
        fx: Option<&Fx>,
        id: WindowId,
        scale: f64,
        dec: &Decoration,
        o: &Opts,
        now: Instant,
        out: &mut Vec<SceneElement>,
    ) {
        let Some(frame) = self.frame_rect(id) else { return };
        let Some(m) = self.wm.get(id) else { return };
        let (window, maximized, fullscreen, anim) = (m.window.clone(), m.maximized, m.fullscreen, m.anim);
        let Some(loc) = self.space.element_location(&window) else { return };
        let Some(toplevel) = window.toplevel().cloned() else { return };
        let surface = toplevel.wl_surface().clone();
        if !smithay::utils::IsAlive::alive(&surface) {
            return;
        }
        let geo = window.geometry();
        let ssd = self.is_ssd(id);
        let focused = self.wm.focused == Some(id);
        let hover = self.wm.ssd_hover.filter(|(i, _)| *i == id).map(|(_, b)| b);
        let mut deco = self.wm.get_mut(id).map(|m| std::mem::take(&mut m.deco)).unwrap_or_default();

        let xf = o
            .xform
            .or_else(|| anim.map(|a| a.xform(frame.to_f64(), now)))
            .unwrap_or_else(Xform::identity);
        let origin = o.origin.to_f64();
        let phys_pt = |p: Point<f64, Logical>| -> Point<i32, Physical> { (p - origin).to_physical(scale).to_i32_round() };
        let fm = xf.rect(frame.to_f64());
        let fm_phys = Rectangle::<i32, Physical>::new(
            phys_pt(fm.loc),
            (((fm.size.w * scale).round()) as i32, ((fm.size.h * scale).round()) as i32).into(),
        );
        let tscale = Scale::from((xf.scale.0 * scale, xf.scale.1 * scale));
        let alpha = xf.alpha;
        let square = maximized || fullscreen;
        let radius = if square { 0.0 } else { dec.radius as f32 };
        let radius_px = radius * scale as f32 * ((xf.scale.0 + xf.scale.1) as f32 / 2.0);
        let fm_rel = Rectangle::<i32, Logical>::new(
            ((fm.loc.x - origin.x).round() as i32, (fm.loc.y - origin.y).round() as i32).into(),
            (fm.size.w.round() as i32, fm.size.h.round() as i32).into(),
        );

        if o.popups {
            for (popup, offset) in PopupManager::popups_for_surface(&surface) {
                let p = loc + offset - popup.geometry().loc;
                let elems: Vec<SceneElement> = render_elements_from_surface_tree(
                    renderer,
                    popup.wl_surface(),
                    phys_pt(xf.point(p.to_f64())),
                    tscale,
                    alpha,
                    Kind::Unspecified,
                );
                out.extend(elems);
            }
        }

        if ssd {
            let key = TitleKey {
                width: frame.size.w,
                title: Self::title_of(&surface).unwrap_or_default(),
                hover,
                focused,
                radius: if maximized { 0 } else { dec.radius },
                fill: parse_color(&dec.titlebar_color),
                text: parse_color(&dec.titlebar_text_color),
            };
            if deco.title.as_ref().is_none_or(|(k, _)| *k != key)
                && let Some(bytes) = ssd::render(&key)
            {
                let size: Size<i32, Buffer> = (key.width.max(1), TITLE_H).into();
                match &mut deco.title {
                    Some((k, buf)) if k.width == key.width => {
                        let _ = buf.render().draw(|mem| {
                            mem.copy_from_slice(&bytes);
                            Ok::<_, ()>(vec![Rectangle::from_size(size)])
                        });
                        *k = key;
                    }
                    slot => {
                        let buf = MemoryRenderBuffer::from_slice(&bytes, Fourcc::Abgr8888, size, 1, Transform::Normal, None);
                        *slot = Some((key, buf));
                    }
                }
            }
            if let Some((_, buf)) = &deco.title
                && let Ok(e) = MemoryRenderBufferRenderElement::from_buffer(
                    renderer,
                    (fm.loc - origin).to_physical(scale),
                    buf,
                    Some(alpha),
                    Some(Rectangle::from_size((frame.size.w as f64, TITLE_H as f64).into())),
                    Some((fm_rel.size.w, (TITLE_H as f64 * xf.scale.1).round() as i32).into()),
                    Kind::Unspecified,
                )
            {
                out.push(SceneElement::Titlebar(e));
            }
        }

        let elems: Vec<WaylandSurfaceRenderElement<GlesRenderer>> = render_elements_from_surface_tree(
            renderer,
            &surface,
            phys_pt(xf.point((loc - geo.loc).to_f64())),
            tscale,
            alpha,
            Kind::Unspecified,
        );
        match fx {
            Some(fx) if radius > 0.0 => out.extend(
                elems
                    .into_iter()
                    .map(|e| SceneElement::Clipped(ClippedSurface::new(e, fx.clip.clone(), fm_phys, radius_px))),
            ),
            _ => out.extend(elems.into_iter().map(SceneElement::Surface)),
        }

        if let Some(fx) = fx
            && !square
        {
            let b = &self.config.border;
            if b.enabled && focused {
                let key = BorderKey {
                    frame: fm_rel,
                    radius: radius * (xf.scale.0 as f32),
                    width: b.width as f32,
                    color: parse_color(&b.color),
                    alpha,
                };
                out.push(SceneElement::Shader(deco.border.get(key, |k| {
                    border::element(&fx.border, k.frame, k.radius, k.width, k.color, k.alpha)
                })));
            }
            if o.shadow {
                let params = shadow::Params {
                    frame: fm_rel,
                    radius: radius * (xf.scale.0 as f32),
                    layers: [
                        layer_of(parse_color(&dec.shadow_color), dec.shadow_radius, dec.shadow_spread, dec.shadow_offset_y),
                        layer_of(parse_color(&dec.outer_shadow_color), dec.outer_shadow_radius, dec.outer_shadow_spread, 0.0),
                    ],
                    alpha,
                };
                out.push(SceneElement::Shader(deco.shadow.get(params, |p| shadow::element(&fx.shadow, p))));
            }
        }

        if let Some(m) = self.wm.get_mut(id) {
            m.deco = deco;
        }
    }

    fn layer_scene(
        &mut self,
        renderer: &mut GlesRenderer,
        fx: Option<&Fx>,
        scale: f64,
        layers: &[(LayerSurface, Rectangle<i32, Logical>)],
        now: Instant,
        out: &mut Vec<SceneElement>,
    ) {
        let fade = self.anim_duration(self.config.decoration.layer_fade_ms);
        for (layer, geo) in layers {
            let surface: WlSurface = layer.wl_surface().clone();
            let rule = self
                .config
                .layer_rule
                .iter()
                .find(|r| r.namespace == layer.namespace())
                .cloned();
            let state = self
                .layer_fx
                .entry(surface.clone())
                .or_insert_with(|| LayerFx { born: now, shadow: Cached::default() });
            let alpha = match fade {
                Some(d) => ease_out(now.saturating_duration_since(state.born).as_secs_f64() / d.as_secs_f64()) as f32,
                None => 1.0,
            };

            let loc: Point<i32, Physical> = geo.loc.to_physical_precise_round(scale);
            for (popup, offset) in PopupManager::popups_for_surface(&surface) {
                let off: Point<i32, Physical> = (offset - popup.geometry().loc).to_f64().to_physical(scale).to_i32_round();
                let elems: Vec<SceneElement> = render_elements_from_surface_tree(
                    renderer,
                    popup.wl_surface(),
                    loc + off,
                    scale,
                    alpha,
                    Kind::Unspecified,
                );
                out.extend(elems);
            }

            let elems: Vec<WaylandSurfaceRenderElement<GlesRenderer>> =
                render_elements_from_surface_tree(renderer, &surface, loc, scale, alpha, Kind::Unspecified);
            let phys_rect = Rectangle::<i32, Physical>::new(
                loc,
                (((geo.size.w as f64 * scale).round()) as i32, ((geo.size.h as f64 * scale).round()) as i32).into(),
            );
            match (fx, &rule) {
                (Some(fx), Some(r)) if r.radius > 0 => out.extend(elems.into_iter().map(|e| {
                    SceneElement::Clipped(ClippedSurface::new(e, fx.clip.clone(), phys_rect, r.radius as f32 * scale as f32))
                })),
                _ => out.extend(elems.into_iter().map(SceneElement::Surface)),
            }
            if let (Some(fx), Some(r)) = (fx, &rule)
                && r.shadow
            {
                let params = shadow::Params {
                    frame: *geo,
                    radius: r.radius as f32,
                    layers: [
                        layer_of(parse_color(&r.shadow_color), r.shadow_radius, r.shadow_spread, r.shadow_offset_y),
                        shadow::Layer::NONE,
                    ],
                    alpha,
                };
                out.push(SceneElement::Shader(state.shadow.get(params, |p| shadow::element(&fx.shadow, p))));
            }
        }
    }

    /// The last picture of a window (frame without shadow), for close and minimize ghosts.
    pub fn snapshot_window(&mut self, id: WindowId) -> Option<(GlesTexture, Size<i32, Logical>)> {
        let frame = self.frame_rect(id)?;
        let scale = self.output()?.current_scale().fractional_scale();
        let mut backend = self.backend.take()?;
        let result = (|| {
            let renderer = backend.renderer();
            self.ensure_fx(renderer);
            let fx = self.fx.clone();
            let dec = self.config.decoration.clone();
            let opts = Opts { origin: frame.loc, xform: Some(Xform::identity()), popups: false, shadow: false };
            let mut elements = Vec::new();
            self.window_scene(renderer, fx.as_ref(), id, scale, &dec, &opts, Instant::now(), &mut elements);
            if elements.is_empty() {
                return None;
            }
            let phys: Size<i32, Physical> =
                (((frame.size.w as f64 * scale).round()) as i32, ((frame.size.h as f64 * scale).round()) as i32).into();
            let mut texture =
                Offscreen::<GlesTexture>::create_buffer(renderer, Fourcc::Abgr8888, (phys.w, phys.h).into()).ok()?;
            {
                let mut fb = renderer.bind(&mut texture).ok()?;
                let mut tracker = OutputDamageTracker::new(phys, 1.0, Transform::Normal);
                tracker.render_output(renderer, &mut fb, 0, &elements, [0.0; 4]).ok()?;
            }
            Some((texture, frame.size))
        })();
        self.backend = Some(backend);
        result
    }
}
