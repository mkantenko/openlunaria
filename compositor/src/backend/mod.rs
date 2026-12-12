//! Output backends: `winit` (nested in another session) and `udev` (native DRM/KMS).

pub mod capture;
pub mod udev;
pub mod winit;

use std::{path::Path, time::Duration};

use smithay::{
    backend::{
        allocator::{Fourcc, dmabuf::Dmabuf},
        renderer::{
            Bind, ExportMem, ImportDma, Offscreen,
            damage::OutputDamageTracker,
            element::{
                RenderElementStates, default_primary_scanout_output_compare,
                surface::WaylandSurfaceRenderElement,
            },
            gles::GlesRenderer,
        },
    },
    desktop::{
        layer_map_for_output,
        utils::{
            OutputPresentationFeedback, surface_presentation_feedback_flags_from_states,
            surface_primary_scanout_output, update_surface_primary_scanout_output,
        },
    },
    output::Output,
    reexports::wayland_protocols::wp::presentation_time::server::wp_presentation_feedback,
    utils::{Buffer, Rectangle, Size, Transform},
    wayland::{dmabuf::DmabufState, presentation::Refresh},
};

use crate::{protocols::output_management::OutputChange, render::SceneElement, state::LunariaState};

pub enum Backend {
    Winit(Box<winit::WinitData>),
    Udev(Box<udev::UdevData>),
}

impl Backend {
    pub fn dmabuf_state(&mut self) -> &mut DmabufState {
        match self {
            Backend::Winit(w) => &mut w.dmabuf_state,
            Backend::Udev(u) => &mut u.dmabuf_state,
        }
    }

    pub fn import_dmabuf(&mut self, dmabuf: &Dmabuf) -> bool {
        match self {
            Backend::Winit(w) => w.backend.renderer().import_dmabuf(dmabuf, None).is_ok(),
            Backend::Udev(u) => u.renderer.import_dmabuf(dmabuf, None).is_ok(),
        }
    }

    pub fn renderer(&mut self) -> &mut GlesRenderer {
        match self {
            Backend::Winit(w) => w.backend.renderer(),
            Backend::Udev(u) => &mut u.renderer,
        }
    }
}

/// Warns about frames that took longer than a 60 Hz refresh; frames during animations are traced.
pub fn log_slow_frame(state: &LunariaState, started: std::time::Instant) {
    let ms = started.elapsed().as_secs_f64() * 1000.0;
    let animating = !state.wm.ghosts.is_empty() || state.wm.windows.iter().any(|m| m.anim.is_some());
    if ms > 16.0 {
        tracing::warn!(frame_ms = format_args!("{ms:.1}"), animating, "slow frame");
    } else if animating {
        tracing::debug!(frame_ms = format_args!("{ms:.1}"), "animation frame");
    }
}

/// Colour shown where nothing is drawn (the shell's wallpaper normally covers it).
pub const CLEAR_COLOR: [f32; 4] = [0.043, 0.071, 0.125, 1.0];

impl LunariaState {
    /// Elements drawn above everything the space renders: the cursor surface of a client.
    pub fn cursor_elements(
        &self,
        renderer: &mut GlesRenderer,
        output_origin: smithay::utils::Point<f64, smithay::utils::Logical>,
    ) -> Vec<WaylandSurfaceRenderElement<GlesRenderer>> {
        use smithay::{
            backend::renderer::element::{Kind, surface::render_elements_from_surface_tree},
            input::pointer::{CursorImageAttributes, CursorImageStatus},
            utils::IsAlive,
        };
        let CursorImageStatus::Surface(surface) = &self.cursor_status else {
            return Vec::new();
        };
        if !surface.alive() {
            return Vec::new();
        }
        let hotspot = smithay::wayland::compositor::with_states(surface, |states| {
            states
                .data_map
                .get::<std::sync::Mutex<CursorImageAttributes>>()
                .and_then(|a| a.lock().ok().map(|a| a.hotspot))
                .unwrap_or_default()
        });
        let pos = self
            .seat
            .get_pointer()
            .map(|p| p.current_location())
            .unwrap_or_default()
            - output_origin
            - hotspot.to_f64();
        render_elements_from_surface_tree(
            renderer,
            surface,
            pos.to_physical(1.0).to_i32_round(),
            1.0,
            1.0,
            Kind::Cursor,
        )
    }

    /// Writes the composed output (without the cursor) to `path` as PNG.
    pub fn screenshot(&mut self, path: &Path) -> anyhow::Result<()> {
        let output = self
            .output()
            .cloned()
            .ok_or_else(|| anyhow::anyhow!("no output"))?;
        let mode = output.current_mode().ok_or_else(|| anyhow::anyhow!("output has no mode"))?;
        let size: Size<i32, Buffer> = (mode.size.w, mode.size.h).into();
        let mut backend = self.backend.take().ok_or_else(|| anyhow::anyhow!("no backend"))?;
        let result = {
            let renderer = backend.renderer();
            let elements = self.output_scene(renderer, &output);
            capture(renderer, &elements, size, mode.size)
        };
        self.backend = Some(backend);
        let (rgba, w, h) = result?;
        let file = std::fs::File::create(path)?;
        let mut enc = png::Encoder::new(std::io::BufWriter::new(file), w as u32, h as u32);
        enc.set_color(png::ColorType::Rgba);
        enc.set_depth(png::BitDepth::Eight);
        enc.write_header()?.write_image_data(&rgba)?;
        Ok(())
    }

    /// Frame callbacks, primary-scanout bookkeeping and presentation feedback after a repaint.
    pub fn post_repaint(&mut self, output: &Output, states: &RenderElementStates, presented: bool) {
        let now = self.clock.now();
        let time: Duration = now.into();
        for window in self.space.elements() {
            window.with_surfaces(|surface, data| {
                update_surface_primary_scanout_output(
                    surface,
                    output,
                    data,
                    None,
                    states,
                    default_primary_scanout_output_compare,
                );
            });
            window.send_frame(output, time, Some(Duration::ZERO), surface_primary_scanout_output);
        }
        let map = layer_map_for_output(output);
        for layer in map.layers() {
            layer.with_surfaces(|surface, data| {
                update_surface_primary_scanout_output(
                    surface,
                    output,
                    data,
                    None,
                    states,
                    default_primary_scanout_output_compare,
                );
            });
            layer.send_frame(output, time, Some(Duration::ZERO), surface_primary_scanout_output);
        }
        drop(map);
        for (_, lock) in &self.lock_surfaces {
            smithay::desktop::utils::send_frames_surface_tree(
                lock.wl_surface(),
                output,
                time,
                Some(Duration::ZERO),
                |_, _| Some(output.clone()),
            );
        }
        if presented {
            let mut feedback = self.take_feedback(output, states);
            let refresh = output
                .current_mode()
                .map(|m| Refresh::fixed(Duration::from_secs_f64(1000.0 / m.refresh as f64)))
                .unwrap_or(Refresh::Unknown);
            feedback.presented(now, refresh, 0, wp_presentation_feedback::Kind::Vsync);
        }
    }

    /// Collects the presentation-time feedback requested by surfaces on `output`.
    pub fn take_feedback(&self, output: &Output, states: &RenderElementStates) -> OutputPresentationFeedback {
        let mut feedback = OutputPresentationFeedback::new(output);
        let map = layer_map_for_output(output);
        for window in self.space.elements() {
            window.take_presentation_feedback(
                &mut feedback,
                surface_primary_scanout_output,
                |surface, _| surface_presentation_feedback_flags_from_states(surface, None, states),
            );
        }
        for layer in map.layers() {
            layer.take_presentation_feedback(
                &mut feedback,
                surface_primary_scanout_output,
                |surface, _| surface_presentation_feedback_flags_from_states(surface, None, states),
            );
        }
        feedback
    }

    /// Records user activity: resets the idle clock and wakes sleeping displays.
    pub fn note_activity(&mut self) {
        self.last_activity = std::time::Instant::now();
        if self.dpms_is_off() {
            self.set_dpms(true);
        }
    }
}

impl crate::protocols::output_management::OutputManagementHandler for LunariaState {
    fn apply_output_config(&mut self, changes: Vec<OutputChange>, test_only: bool) -> bool {
        let native = matches!(self.backend, Some(Backend::Udev(_)));
        // Scale and transform are not implemented by the renderer yet, so only "unchanged" is valid.
        for c in &changes {
            let unsupported = !c.enabled
                || c.scale.is_some_and(|s| (s - c.output.current_scale().fractional_scale()).abs() > 1e-3)
                || c.transform.is_some_and(|t| t != c.output.current_transform())
                || match c.mode {
                    Some(Err(())) => true,
                    Some(Ok(m)) => {
                        !c.output.modes().contains(&m) || (!native && Some(m) != c.output.current_mode())
                    }
                    None => false,
                };
            if unsupported {
                return false;
            }
        }
        if test_only {
            return true;
        }
        let mut ok = true;
        for c in changes {
            if let Some(Ok(mode)) = c.mode
                && Some(mode) != c.output.current_mode()
            {
                ok &= self.native_set_mode(&c.output, mode);
            }
            if let Some(pos) = c.position {
                c.output.change_current_state(None, None, None, Some(pos));
                self.space.map_output(&c.output, pos);
            }
        }
        self.output_changed();
        ok
    }
}

/// Renders `elements` into an offscreen texture and returns top-down RGBA bytes plus the size.
fn capture(
    renderer: &mut GlesRenderer,
    elements: &[SceneElement],
    size: Size<i32, Buffer>,
    physical: Size<i32, smithay::utils::Physical>,
) -> anyhow::Result<(Vec<u8>, usize, usize)> {
    use smithay::backend::renderer::TextureMapping;

    let mut texture = Offscreen::<smithay::backend::renderer::gles::GlesTexture>::create_buffer(
        renderer,
        Fourcc::Abgr8888,
        size,
    )?;
    let mut tracker = OutputDamageTracker::new(physical, 1.0, Transform::Normal);
    let mut fb = renderer.bind(&mut texture)?;
    tracker
        .render_output(renderer, &mut fb, 0, elements, CLEAR_COLOR)
        .map_err(|e| anyhow::anyhow!("render failed: {e:?}"))?;
    let mapping = renderer.copy_framebuffer(&fb, Rectangle::from_size(size), Fourcc::Abgr8888)?;
    let flipped = mapping.flipped();
    let bytes = renderer.map_texture(&mapping)?;

    let (w, h) = (size.w as usize, size.h as usize);
    let mut rgba = Vec::with_capacity(w * h * 4);
    for row in 0..h {
        // `flipped` means the mapping already has its origin at the top-left.
        let src = if flipped { row } else { h - 1 - row };
        rgba.extend_from_slice(&bytes[src * w * 4..(src + 1) * w * 4]);
    }
    Ok((rgba, w, h))
}
