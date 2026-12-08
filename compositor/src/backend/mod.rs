//! Output backends. C1 ships `winit` (nested); the DRM/KMS backend arrives with C2.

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

use crate::state::LunariaState;

pub enum Backend {
    Winit(winit::WinitData),
}

impl Backend {
    pub fn dmabuf_state(&mut self) -> &mut DmabufState {
        match self {
            Backend::Winit(w) => &mut w.dmabuf_state,
        }
    }

    pub fn import_dmabuf(&mut self, dmabuf: &Dmabuf) -> bool {
        match self {
            Backend::Winit(w) => w.backend.renderer().import_dmabuf(dmabuf, None).is_ok(),
        }
    }

    pub fn renderer(&mut self) -> &mut GlesRenderer {
        match self {
            Backend::Winit(w) => w.backend.renderer(),
        }
    }
}

/// Colour shown where nothing is drawn (the shell's wallpaper normally covers it).
pub const CLEAR_COLOR: [f32; 4] = [0.043, 0.071, 0.125, 1.0];

impl LunariaState {
    /// Elements drawn above everything the space renders: the cursor surface of a client.
    pub fn cursor_elements(
        &self,
        renderer: &mut GlesRenderer,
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
        let backend = self
            .backend
            .as_mut()
            .ok_or_else(|| anyhow::anyhow!("no backend"))?;
        let result = capture(backend.renderer(), &output, &self.space, size, mode.size);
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
        if presented {
            let mut feedback = OutputPresentationFeedback::new(output);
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
            let refresh = output
                .current_mode()
                .map(|m| Refresh::fixed(Duration::from_secs_f64(1000.0 / m.refresh as f64)))
                .unwrap_or(Refresh::Unknown);
            feedback.presented(now, refresh, 0, wp_presentation_feedback::Kind::Vsync);
        }
    }
}

/// Renders the space into an offscreen texture and returns top-down RGBA bytes plus the size.
fn capture(
    renderer: &mut GlesRenderer,
    output: &Output,
    space: &smithay::desktop::Space<smithay::desktop::Window>,
    size: Size<i32, Buffer>,
    physical: Size<i32, smithay::utils::Physical>,
) -> anyhow::Result<(Vec<u8>, usize, usize)> {
    use smithay::{backend::renderer::TextureMapping, desktop::space::render_output};

    let mut texture = Offscreen::<smithay::backend::renderer::gles::GlesTexture>::create_buffer(
        renderer,
        Fourcc::Abgr8888,
        size,
    )?;
    let mut tracker = OutputDamageTracker::new(physical, 1.0, Transform::Normal);
    let mut fb = renderer.bind(&mut texture)?;
    render_output::<_, WaylandSurfaceRenderElement<GlesRenderer>, _, _>(
        output,
        renderer,
        &mut fb,
        1.0,
        0,
        [space],
        &[],
        &mut tracker,
        CLEAR_COLOR,
    )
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
