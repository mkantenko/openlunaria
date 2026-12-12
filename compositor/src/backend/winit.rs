//! Nested backend: the compositor runs as a window inside another Wayland session.

use smithay::{
    backend::{
        egl::EGLDevice,
        renderer::{
            ImportDma, ImportMemWl,
            damage::OutputDamageTracker,
            gles::{GlesRenderer, ffi::{self, Gles2}},
        },
        winit::{self, WinitEvent, WinitGraphicsBackend},
    },
    input::pointer::CursorImageStatus,
    reexports::calloop::timer::{TimeoutAction, Timer},
    output::{Mode, Output, PhysicalProperties, Subpixel},
    reexports::winit::cursor::Cursor,
    utils::Transform,
    wayland::dmabuf::{DmabufFeedbackBuilder, DmabufGlobal, DmabufState},
};

use super::{Backend, CLEAR_COLOR};
use crate::{render::SceneElement, state::LunariaState};

pub struct WinitData {
    pub backend: WinitGraphicsBackend<GlesRenderer>,
    damage_tracker: OutputDamageTracker,
    /// GL entry points for the window's context, used without switching the bound surface.
    gl: Gles2,
    /// An idle-frame timer is pending (see `schedule_redraw`).
    idle_timer: bool,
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
        // SAFETY: the renderer's EGL context is current on this thread.
        gl: Gles2::load_with(|s| unsafe { smithay::backend::egl::get_proc_address(s) }),
        idle_timer: false,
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

    let started = std::time::Instant::now();
    let mut elements: Vec<SceneElement> = state
        .cursor_elements(data.backend.renderer(), Default::default())
        .into_iter()
        .map(SceneElement::from)
        .collect();
    // While locked only the lock surfaces are drawn; the clear colour covers a dead lock client.
    let locked = state.session_locked;
    if locked {
        elements.extend(
            super::capture::lock_elements(data.backend.renderer(), &state.lock_surfaces)
                .into_iter()
                .map(SceneElement::from),
        );
    } else {
        elements.extend(state.scene_elements(data.backend.renderer(), &output));
    }
    // `bind` applies a pending window resize, which has to happen before the surface is made
    // current; the renderer itself only makes its target current once the frame starts.
    let age = if data.backend.bind().is_ok() && make_window_current(&mut data.backend) {
        data.backend.buffer_age().unwrap_or(0)
    } else {
        0
    };
    let rendered = data.backend.bind().map(|(renderer, mut fb)| {
        let rendered = data
            .damage_tracker
            .render_output(renderer, &mut fb, age, &elements, CLEAR_COLOR)
            .map(|r| (r.damage.cloned(), r.states));
        // Only a frame that is presented needs it; a clear on every idle frame stalls the GPU.
        if matches!(&rendered, Ok((Some(_), _))) {
            force_opaque(&data.gl);
        }
        rendered
    });

    let mut presented = false;
    match rendered {
        Ok(Ok((damage, states))) => {
            presented = damage.is_some();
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

    super::log_slow_frame(state, started);
    state.space.refresh();
    state.popups.cleanup();
    let _ = state.display_handle.flush_clients();
    schedule_redraw(state, presented);
}

/// Asks the host for the next frame. After a presented frame the host's frame callback paces
/// the loop; after an idle one (nothing changed) the next check waits one refresh instead of
/// spinning.
fn schedule_redraw(state: &mut LunariaState, presented: bool) {
    let Some(Backend::Winit(data)) = &mut state.backend else { return };
    if presented {
        data.backend.window().request_redraw();
        return;
    }
    if data.idle_timer {
        return;
    }
    data.idle_timer = true;
    let timer = Timer::from_duration(std::time::Duration::from_millis(16));
    let inserted = state.loop_handle.insert_source(timer, |_, _, state| {
        if let Some(Backend::Winit(data)) = &mut state.backend {
            data.idle_timer = false;
            data.backend.window().request_redraw();
        }
        TimeoutAction::Drop
    });
    if let Err(err) = inserted {
        tracing::warn!(%err, "cannot schedule redraw");
        if let Some(Backend::Winit(data)) = &mut state.backend {
            data.idle_timer = false;
            data.backend.window().request_redraw();
        }
    }
}

/// Makes the window's surface current on the renderer's context.
///
/// EGL reports a surface's buffer age only while that surface is current, and texture uploads
/// and offscreen renders (between frames and while building the scene) leave a surfaceless
/// context or another target current.
fn make_window_current(backend: &mut WinitGraphicsBackend<GlesRenderer>) -> bool {
    use smithay::backend::egl::ffi::egl;

    let surface = backend.egl_surface().get_surface_handle();
    let context = backend.renderer().egl_context();
    // SAFETY: the context and the surface belong to the same display and are only used on this
    // thread; both outlive the call.
    unsafe {
        egl::MakeCurrent(
            **context.display().get_display_handle(),
            surface,
            surface,
            context.get_context_handle(),
        ) == egl::TRUE
    }
}

/// Sets every pixel's alpha to 1 in the window's back buffer, which must be bound.
///
/// The host composites the window with its alpha channel, and on 10-bit surfaces that channel
/// has two bits: translucent shadows then round to partly transparent pixels, seen as dots.
fn force_opaque(gl: &Gles2) {
    unsafe {
        let scissor = gl.IsEnabled(ffi::SCISSOR_TEST) == ffi::TRUE;
        gl.Disable(ffi::SCISSOR_TEST);
        gl.ColorMask(ffi::FALSE, ffi::FALSE, ffi::FALSE, ffi::TRUE);
        gl.ClearColor(0.0, 0.0, 0.0, 1.0);
        gl.Clear(ffi::COLOR_BUFFER_BIT);
        gl.ColorMask(ffi::TRUE, ffi::TRUE, ffi::TRUE, ffi::TRUE);
        if scissor {
            gl.Enable(ffi::SCISSOR_TEST);
        }
    }
}
