//! Nested backend: the compositor runs as a window inside another Wayland session.

use smithay::{
    backend::{
        egl::EGLDevice,
        renderer::{
            ImportDma, ImportMemWl,
            damage::OutputDamageTracker,
            element::surface::WaylandSurfaceRenderElement,
            gles::GlesRenderer,
        },
        winit::{self, WinitEvent, WinitGraphicsBackend},
    },
    desktop::space::render_output,
    input::pointer::CursorImageStatus,
    output::{Mode, Output, PhysicalProperties, Subpixel},
    reexports::winit::cursor::Cursor,
    utils::Transform,
    wayland::dmabuf::{DmabufFeedbackBuilder, DmabufGlobal, DmabufState},
};

use super::{Backend, CLEAR_COLOR};
use crate::state::LunariaState;

pub struct WinitData {
    pub backend: WinitGraphicsBackend<GlesRenderer>,
    damage_tracker: OutputDamageTracker,
    pub dmabuf_state: DmabufState,
    _dmabuf_global: DmabufGlobal,
}

pub fn init(state: &mut LunariaState) -> anyhow::Result<()> {
    let (mut backend, source) = winit::init::<GlesRenderer>().map_err(|e| anyhow::anyhow!("winit init: {e}"))?;

    let mode = Mode {
        size: backend.window_size(),
        refresh: 60_000,
    };
    let output = Output::new(
        "winit".into(),
        PhysicalProperties {
            size: (0, 0).into(),
            subpixel: Subpixel::Unknown,
            make: "Lunaria".into(),
            model: "Nested".into(),
            serial_number: "0".into(),
        },
    );
    output.create_global::<LunariaState>(&state.display_handle);
    output.change_current_state(Some(mode), Some(Transform::Flipped180), None, Some((0, 0).into()));
    output.add_mode(mode);
    output.set_preferred(mode);
    state.space.map_output(&output, (0, 0));

    state.shm_state.update_formats(backend.renderer().shm_formats());

    let formats = backend.renderer().dmabuf_formats();
    let render_node = EGLDevice::device_for_display(backend.renderer().egl_context().display())
        .and_then(|d| d.try_get_render_node());
    let mut dmabuf_state = DmabufState::new();
    let dmabuf_global = match render_node {
        Ok(Some(node)) => {
            let feedback = DmabufFeedbackBuilder::new(node.dev_id(), formats.clone())
                .build()
                .map_err(|e| anyhow::anyhow!("dmabuf feedback: {e:?}"))?;
            dmabuf_state.create_global_with_default_feedback::<LunariaState>(&state.display_handle, &feedback)
        }
        _ => dmabuf_state.create_global::<LunariaState>(&state.display_handle, formats),
    };

    let damage_tracker = OutputDamageTracker::from_output(&output);
    state.backend = Some(Backend::Winit(Box::new(WinitData {
        backend,
        damage_tracker,
        dmabuf_state,
        _dmabuf_global: dmabuf_global,
    })));

    state
        .loop_handle
        .insert_source(source, move |event, _, state| match event {
            WinitEvent::Resized { size, .. } => {
                if let Some(output) = state.output().cloned() {
                    let mode = Mode { size, refresh: 60_000 };
                    for old in output.modes() {
                        output.delete_mode(old);
                    }
                    output.add_mode(mode);
                    output.change_current_state(Some(mode), None, None, None);
                    output.set_preferred(mode);
                }
                state.rearrange_layers();
            }
            WinitEvent::Input(event) => state.process_input_event(event),
            WinitEvent::Redraw => redraw(state),
            WinitEvent::CloseRequested => state.loop_signal.stop(),
            _ => {}
        })
        .map_err(|e| anyhow::anyhow!("winit source: {e}"))?;
    Ok(())
}

fn redraw(state: &mut LunariaState) {
    let Some(output) = state.output().cloned() else { return };
    let Some(Backend::Winit(mut data)) = state.backend.take() else { return };

    // The host draws named cursors itself; client cursor surfaces are rendered as elements.
    match &state.cursor_status {
        CursorImageStatus::Named(icon) => {
            data.backend.window().set_cursor_visible(true);
            data.backend.window().set_cursor(Cursor::Icon(*icon));
        }
        CursorImageStatus::Hidden | CursorImageStatus::Surface(_) => {
            data.backend.window().set_cursor_visible(false);
        }
    }

    let mut elements = state.cursor_elements(data.backend.renderer(), Default::default());
    // While locked only the lock surfaces are drawn; the clear colour covers a dead lock client.
    let locked = state.session_locked;
    if locked {
        elements.extend(super::capture::lock_elements(data.backend.renderer(), &state.lock_surfaces));
    }
    let age = data.backend.buffer_age().unwrap_or(0);
    let rendered = data.backend.bind().map(|(renderer, mut fb)| {
        render_output::<_, WaylandSurfaceRenderElement<GlesRenderer>, _, _>(
            &output,
            renderer,
            &mut fb,
            1.0,
            age,
            (!locked).then_some(&state.space),
            &elements,
            &mut data.damage_tracker,
            CLEAR_COLOR,
        )
        .map(|r| (r.damage.cloned(), r.states))
    });

    match rendered {
        Ok(Ok((damage, states))) => {
            if let Some(damage) = &damage
                && let Err(err) = data.backend.submit(Some(damage))
            {
                tracing::warn!(%err, "submit failed");
            }
            state.backend = Some(Backend::Winit(data));
            state.post_repaint(&output, &states, damage.is_some());
        }
        other => {
            state.backend = Some(Backend::Winit(data));
            let _ = other;
            tracing::warn!("render failed");
        }
    }

    state.space.refresh();
    state.popups.cleanup();
    let _ = state.display_handle.flush_clients();
    if let Some(Backend::Winit(data)) = &state.backend {
        data.backend.window().request_redraw();
    }
}
