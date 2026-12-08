//! Native backend: DRM/KMS output through libseat, GBM + GLES rendering and libinput input.
//!
//! One GPU (the primary one) is driven; every connected connector on it becomes an output.

use std::{collections::HashMap, path::Path, time::Duration};

use smithay::{
    backend::{
        allocator::{
            Fourcc,
            gbm::{GbmAllocator, GbmBufferFlags, GbmDevice},
        },
        drm::{
            DrmDevice, DrmDeviceFd, DrmError, DrmEvent, DrmEventMetadata, DrmEventTime, DrmNode,
            compositor::FrameFlags,
            exporter::gbm::GbmFramebufferExporter,
            output::{DrmOutput, DrmOutputManager, DrmOutputRenderElements},
        },
        egl::{EGLContext, EGLDevice, EGLDisplay, context::ContextPriority},
        input::InputEvent,
        libinput::{LibinputInputBackend, LibinputSessionInterface},
        renderer::{
            ImportAll, ImportDma, ImportMem, ImportMemWl,
            element::{
                Kind, Wrap,
                memory::{MemoryRenderBuffer, MemoryRenderBufferRenderElement},
                render_elements,
                surface::WaylandSurfaceRenderElement,
            },
            gles::GlesRenderer,
        },
        session::{
            Event as SessionEvent, Session,
            libseat::{LibSeatSession, LibSeatSessionNotifier},
        },
        udev::{UdevBackend, UdevEvent, all_gpus, primary_gpu},
    },
    desktop::{
        Window,
        space::{SpaceRenderElements, space_render_elements},
        utils::OutputPresentationFeedback,
    },
    input::pointer::CursorImageStatus,
    output::{Mode as WlMode, Output, PhysicalProperties},
    reexports::{
        calloop::{
            RegistrationToken,
            timer::{TimeoutAction, Timer},
        },
        drm::control::{Device as ControlDevice, ModeTypeFlags, connector, crtc},
        input::{self, Libinput},
        rustix::fs::OFlags,
        wayland_protocols::wp::presentation_time::server::wp_presentation_feedback,
        wayland_server::backend::GlobalId,
    },
    utils::{DeviceFd, Logical, Monotonic, Point, Time},
    wayland::{
        dmabuf::{DmabufFeedbackBuilder, DmabufGlobal, DmabufState},
        presentation::Refresh,
    },
};
use smithay_drm_extras::{
    display_info,
    drm_scanner::{DrmScanEvent, DrmScanner},
};
use xcursor::{
    CursorTheme,
    parser::{Image, parse_xcursor},
};

use super::{Backend, CLEAR_COLOR};
use crate::state::LunariaState;

/// Formats tried in order for the scanout swapchain (10-bit first, 8-bit as the fallback).
const COLOR_FORMATS: &[Fourcc] = &[
    Fourcc::Abgr2101010,
    Fourcc::Argb2101010,
    Fourcc::Abgr8888,
    Fourcc::Argb8888,
];

render_elements! {
    pub NativeElement<R, E> where R: ImportAll + ImportMem;
    Cursor = MemoryRenderBufferRenderElement<R>,
    Surface = Wrap<E>,
    Space = SpaceRenderElements<R, E>,
}

type Element = NativeElement<GlesRenderer, WaylandSurfaceRenderElement<GlesRenderer>>;
type Feedback = Option<OutputPresentationFeedback>;
type NativeDrmOutput = DrmOutput<GbmAllocator<DrmDeviceFd>, GbmFramebufferExporter<DrmDeviceFd>, Feedback, DrmDeviceFd>;
type NativeManager =
    DrmOutputManager<GbmAllocator<DrmDeviceFd>, GbmFramebufferExporter<DrmDeviceFd>, Feedback, DrmDeviceFd>;

struct Surface {
    output: Output,
    global: GlobalId,
    drm_output: NativeDrmOutput,
    connector: connector::Handle,
    drm_modes: Vec<smithay::reexports::drm::control::Mode>,
    /// A frame was queued and its vblank has not arrived yet.
    queued: bool,
    timer: Option<RegistrationToken>,
}

pub struct UdevData {
    session: LibSeatSession,
    pub renderer: GlesRenderer,
    pub dmabuf_state: DmabufState,
    _dmabuf_global: DmabufGlobal,
    manager: NativeManager,
    scanner: DrmScanner,
    surfaces: HashMap<crtc::Handle, Surface>,
    libinput: Libinput,
    pointers: Vec<input::Device>,
    cursors: CursorCache,
    paused: bool,
    dpms_off: bool,
}

impl UdevData {
    pub fn change_vt(&mut self, vt: i32) {
        if let Err(err) = self.session.change_vt(vt) {
            tracing::warn!(?err, vt, "VT switch failed");
        }
    }

    pub fn dpms_off(&self) -> bool {
        self.dpms_off
    }
}

/// Opens the libseat session; fails clearly when there is no seat to run on.
pub fn open_session() -> anyhow::Result<(LibSeatSession, LibSeatSessionNotifier)> {
    LibSeatSession::new().map_err(|err| {
        anyhow::anyhow!(
            "could not open a seat ({err}). The native backend needs to own a seat: start lunaria-comp \
             from a TTY (or the Lunaria login session). Use --nested to run inside another Wayland session."
        )
    })
}

pub fn init(
    state: &mut LunariaState,
    session: LibSeatSession,
    notifier: LibSeatSessionNotifier,
) -> anyhow::Result<()> {
    let seat = session.seat();
    let mut session = session;
    let path = match primary_gpu(&seat)? {
        Some(path) => path,
        None => all_gpus(&seat)?
            .into_iter()
            .next()
            .ok_or_else(|| anyhow::anyhow!("no GPU found on {seat}"))?,
    };
    let node = DrmNode::from_path(&path).map_err(|e| anyhow::anyhow!("drm node {}: {e}", path.display()))?;
    tracing::info!(gpu = %path.display(), "using GPU");

    let fd = session
        .open(&path, OFlags::RDWR | OFlags::CLOEXEC | OFlags::NOCTTY | OFlags::NONBLOCK)
        .map_err(|e| anyhow::anyhow!("opening {}: {e}", path.display()))?;
    let fd = DrmDeviceFd::new(DeviceFd::from(fd));
    let (drm, drm_notifier) = DrmDevice::new(fd.clone(), true).map_err(|e| anyhow::anyhow!("drm device: {e}"))?;
    let gbm = GbmDevice::new(fd).map_err(|e| anyhow::anyhow!("gbm device: {e}"))?;

    let egl = unsafe { EGLDisplay::new(gbm.clone()) }.map_err(|e| anyhow::anyhow!("egl display: {e}"))?;
    let egl_device = EGLDevice::device_for_display(&egl).map_err(|e| anyhow::anyhow!("egl device: {e}"))?;
    if egl_device.is_software() {
        anyhow::bail!("EGL fell back to software rendering; refusing to run the native backend");
    }
    let render_node = egl_device.try_get_render_node().ok().flatten().unwrap_or(node);
    let context = EGLContext::new_with_priority(&egl, ContextPriority::High)
        .map_err(|e| anyhow::anyhow!("egl context: {e}"))?;
    let renderer = unsafe { GlesRenderer::new(context) }.map_err(|e| anyhow::anyhow!("gles renderer: {e}"))?;

    state.shm_state.update_formats(renderer.shm_formats());
    let formats = renderer.dmabuf_formats();
    let feedback = DmabufFeedbackBuilder::new(render_node.dev_id(), formats)
        .build()
        .map_err(|e| anyhow::anyhow!("dmabuf feedback: {e:?}"))?;
    let mut dmabuf_state = DmabufState::new();
    let dmabuf_global =
        dmabuf_state.create_global_with_default_feedback::<LunariaState>(&state.display_handle, &feedback);

    let allocator = GbmAllocator::new(gbm.clone(), GbmBufferFlags::RENDERING | GbmBufferFlags::SCANOUT);
    let exporter = GbmFramebufferExporter::new(gbm.clone(), render_node.into());
    let render_formats = renderer.egl_context().dmabuf_render_formats().iter().copied().collect::<Vec<_>>();
    let manager = DrmOutputManager::new(
        drm,
        allocator,
        exporter,
        Some(gbm),
        COLOR_FORMATS.iter().copied(),
        render_formats,
    );

    let mut libinput = Libinput::new_with_udev::<LibinputSessionInterface<LibSeatSession>>(session.clone().into());
    libinput
        .udev_assign_seat(&seat)
        .map_err(|()| anyhow::anyhow!("libinput could not take seat {seat}"))?;

    let udev = UdevBackend::new(&seat).map_err(|e| anyhow::anyhow!("udev: {e}"))?;

    state.backend = Some(Backend::Udev(Box::new(UdevData {
        session,
        renderer,
        dmabuf_state,
        _dmabuf_global: dmabuf_global,
        manager,
        scanner: DrmScanner::new(),
        surfaces: HashMap::new(),
        libinput: libinput.clone(),
        pointers: Vec::new(),
        cursors: CursorCache::load(),
        paused: false,
        dpms_off: false,
    })));

    let handle = state.loop_handle.clone();
    handle
        .insert_source(drm_notifier, |event, metadata, state| match event {
            DrmEvent::VBlank(crtc) => state.frame_finish(crtc, metadata.take()),
            DrmEvent::Error(err) => tracing::warn!(%err, "drm error"),
        })
        .map_err(|e| anyhow::anyhow!("drm source: {e}"))?;

    handle
        .insert_source(LibinputInputBackend::new(libinput), |mut event, _, state| {
            if let InputEvent::DeviceAdded { device } = &mut event {
                state.native_input_device_added(device);
            } else if let InputEvent::DeviceRemoved { device } = &event
                && let Some(Backend::Udev(data)) = &mut state.backend
            {
                data.pointers.retain(|d| d != device);
            }
            state.process_input_event(event);
        })
        .map_err(|e| anyhow::anyhow!("libinput source: {e}"))?;

    handle
        .insert_source(notifier, |event, _, state| match event {
            SessionEvent::PauseSession => state.native_pause(),
            SessionEvent::ActivateSession => state.native_resume(),
        })
        .map_err(|e| anyhow::anyhow!("session source: {e}"))?;

    handle
        .insert_source(udev, move |event, _, state| match event {
            UdevEvent::Changed { device_id } if device_id == node.dev_id() => state.scan_connectors(),
            UdevEvent::Removed { device_id } if device_id == node.dev_id() => {
                tracing::error!("the GPU was removed, shutting down");
                state.loop_signal.stop();
            }
            _ => {}
        })
        .map_err(|e| anyhow::anyhow!("udev source: {e}"))?;

    handle
        .insert_source(Timer::from_duration(Duration::from_secs(1)), |_, _, state| {
            state.dpms_tick();
            TimeoutAction::ToDuration(Duration::from_secs(1))
        })
        .map_err(|e| anyhow::anyhow!("dpms timer: {e}"))?;

    if let Err(err) = crate::logind::start(&handle) {
        tracing::warn!(%err, "logind integration unavailable (no lock before suspend)");
    }

    state.scan_connectors();
    Ok(())
}

impl LunariaState {
    fn native_input_device_added(&mut self, device: &mut input::Device) {
        configure_touchpad(device, &self.config.input.touchpad);
        if device.has_capability(input::DeviceCapability::Pointer)
            && let Some(Backend::Udev(data)) = &mut self.backend
        {
            data.pointers.push(device.clone());
        }
    }

    /// Re-applies the touchpad section of the config to every known pointer device.
    pub fn apply_input_config(&mut self) {
        let cfg = self.config.input.touchpad.clone();
        if let Some(Backend::Udev(data)) = &mut self.backend {
            for device in &mut data.pointers {
                configure_touchpad(device, &cfg);
            }
        }
    }

    /// Takes the native backend out of the state for the duration of `f`, always putting it back.
    fn with_native<T>(&mut self, f: impl FnOnce(&mut Self, &mut UdevData) -> T) -> Option<T> {
        let Some(Backend::Udev(mut data)) = self.backend.take() else { return None };
        let out = f(self, &mut data);
        self.backend = Some(Backend::Udev(data));
        Some(out)
    }

    /// Diffs the DRM connectors against our outputs: hotplug in either direction.
    pub fn scan_connectors(&mut self) {
        self.with_native(|state, data| {
            let events = match data.scanner.scan_connectors(data.manager.device()) {
                Ok(events) => events,
                Err(err) => {
                    tracing::warn!(?err, "connector scan failed");
                    return;
                }
            };
            for event in events {
                match event {
                    DrmScanEvent::Connected { connector, crtc: Some(crtc) } => {
                        state.connector_connected(data, connector, crtc)
                    }
                    DrmScanEvent::Disconnected { crtc: Some(crtc), .. } => state.connector_disconnected(data, crtc),
                    _ => {}
                }
            }
        });
        // Windows that sat on a removed output must end up on a remaining one.
        self.output_changed();
    }

    fn connector_connected(&mut self, data: &mut UdevData, connector: connector::Info, crtc: crtc::Handle) {
        let name = format!("{}-{}", connector.interface().as_str(), connector.interface_id());
        let device = data.manager.device();
        let info = display_info::for_connector(device, connector.handle());
        let make = info.as_ref().and_then(|i| i.make()).unwrap_or_else(|| "Unknown".into());
        let model = info.as_ref().and_then(|i| i.model()).unwrap_or_else(|| "Unknown".into());
        let serial = info.as_ref().and_then(|i| i.serial()).unwrap_or_else(|| "Unknown".into());

        let modes = connector.modes();
        let Some(drm_mode) = modes
            .iter()
            .find(|m| m.mode_type().contains(ModeTypeFlags::PREFERRED))
            .or_else(|| modes.first())
            .copied()
        else {
            tracing::warn!(%name, "connector has no modes");
            return;
        };
        let planes = match device.planes(&crtc) {
            Ok(planes) => planes,
            Err(err) => {
                tracing::warn!(%name, ?err, "failed to query planes");
                return;
            }
        };

        let (w, h) = connector.size().unwrap_or((0, 0));
        let output = Output::new(
            name.clone(),
            PhysicalProperties {
                size: (w as i32, h as i32).into(),
                subpixel: connector.subpixel().into(),
                make,
                model,
                serial_number: serial,
            },
        );
        let wl_mode = WlMode::from(drm_mode);
        for m in modes {
            let m = WlMode::from(*m);
            if !output.modes().contains(&m) {
                output.add_mode(m);
            }
        }
        output.set_preferred(wl_mode);
        output.change_current_state(Some(wl_mode), None, None, None);

        let drm_output = match data.manager.lock().initialize_output::<_, Element>(
            crtc,
            drm_mode,
            &[connector.handle()],
            &output,
            Some(planes),
            &mut data.renderer,
            &DrmOutputRenderElements::default(),
        ) {
            Ok(o) => o,
            Err(err) => {
                tracing::warn!(%name, %err, "failed to initialise the output");
                return;
            }
        };

        let x = self
            .space
            .outputs()
            .filter_map(|o| self.space.output_geometry(o))
            .map(|g| g.loc.x + g.size.w)
            .max()
            .unwrap_or(0);
        let global = output.create_global::<LunariaState>(&self.display_handle);
        self.space.map_output(&output, (x, 0));
        tracing::info!(%name, mode = ?wl_mode, "output connected");

        data.surfaces.insert(
            crtc,
            Surface {
                output,
                global,
                drm_output,
                connector: connector.handle(),
                drm_modes: modes.to_vec(),
                queued: false,
                timer: None,
            },
        );
        self.schedule_render(data, crtc, Duration::ZERO);
    }

    fn connector_disconnected(&mut self, data: &mut UdevData, crtc: crtc::Handle) {
        if let Some(surface) = data.surfaces.remove(&crtc) {
            tracing::info!(name = %surface.output.name(), "output disconnected");
            if let Some(token) = surface.timer {
                self.loop_handle.remove(token);
            }
            self.space.unmap_output(&surface.output);
            surface.output.leave_all();
            self.display_handle.remove_global::<LunariaState>(surface.global);
        }
    }

    /// Arms the (single) repaint timer of `crtc`.
    fn schedule_render(&mut self, data: &mut UdevData, crtc: crtc::Handle, delay: Duration) {
        let Some(surface) = data.surfaces.get_mut(&crtc) else { return };
        if let Some(token) = surface.timer.take() {
            self.loop_handle.remove(token);
        }
        let token = self
            .loop_handle
            .insert_source(Timer::from_duration(delay), move |_, _, state| {
                state.with_native(|_, data| {
                    if let Some(s) = data.surfaces.get_mut(&crtc) {
                        s.timer = None;
                    }
                });
                state.render_crtc(crtc);
                TimeoutAction::Drop
            });
        match token {
            Ok(token) => surface.timer = Some(token),
            Err(err) => tracing::warn!(?err, "could not schedule a repaint"),
        }
    }

    fn render_crtc(&mut self, crtc: crtc::Handle) {
        self.with_native(|state, data| state.render_native(data, crtc));
    }

    fn render_native(&mut self, data: &mut UdevData, crtc: crtc::Handle) {
        if data.paused || data.dpms_off {
            return;
        }
        let Some(surface) = data.surfaces.get_mut(&crtc) else { return };
        if surface.queued {
            return;
        }
        let output = surface.output.clone();
        let frame_duration = frame_duration(&output);

        let Some(out_geo) = self.space.output_geometry(&output) else { return };
        let mut elements: Vec<Element> = Vec::new();
        let pointer = self.pointer_location();
        if out_geo.to_f64().contains(pointer) {
            let local = pointer - out_geo.loc.to_f64();
            match &self.cursor_status {
                CursorImageStatus::Hidden => {}
                CursorImageStatus::Surface(_) => elements.extend(
                    self.cursor_elements(&mut data.renderer, out_geo.loc.to_f64())
                        .into_iter()
                        .map(|e| Element::Surface(Wrap::from(e))),
                ),
                CursorImageStatus::Named(icon) => {
                    if let Some((buffer, hotspot)) = data.cursors.get(*icon)
                        && let Ok(element) = MemoryRenderBufferRenderElement::from_buffer(
                            &mut data.renderer,
                            (local - hotspot.to_f64()).to_physical(1.0),
                            buffer,
                            None,
                            None,
                            None,
                            Kind::Cursor,
                        )
                    {
                        elements.push(element.into());
                    }
                }
            }
        }
        if self.session_locked {
            // Only lock surfaces are drawn while locked; the clear colour covers a dead lock client.
            elements.extend(
                super::capture::lock_elements(&mut data.renderer, &self.lock_surfaces)
                    .into_iter()
                    .map(|e| Element::Surface(Wrap::from(e))),
            );
        } else {
            match space_render_elements::<_, Window, _>(&mut data.renderer, [&self.space], &output, 1.0) {
                Ok(space) => elements.extend(space.into_iter().map(Element::from)),
                Err(err) => {
                    tracing::warn!(?err, "output has no mode");
                    return;
                }
            }
        }

        let surface = data.surfaces.get_mut(&crtc).expect("checked above");
        let result = surface
            .drm_output
            .render_frame(&mut data.renderer, &elements, CLEAR_COLOR, FrameFlags::DEFAULT);
        let (rendered, states) = match result {
            Ok(r) => (!r.is_empty, r.states),
            Err(err) => {
                tracing::warn!(%err, "render failed");
                self.schedule_render(data, crtc, frame_duration);
                return;
            }
        };

        if rendered {
            let feedback = self.take_feedback(&output, &states);
            let surface = data.surfaces.get_mut(&crtc).expect("checked above");
            match surface.drm_output.queue_frame(Some(feedback)) {
                Ok(()) => surface.queued = true,
                Err(err) => {
                    tracing::warn!(%err, "queueing the frame failed");
                    self.schedule_render(data, crtc, frame_duration);
                }
            }
        } else {
            // Nothing changed: poll for damage again in about a frame.
            self.schedule_render(data, crtc, frame_duration);
        }
        self.post_repaint(&output, &states, false);
    }

    fn frame_finish(&mut self, crtc: crtc::Handle, metadata: Option<DrmEventMetadata>) {
        let now = self.clock.now();
        self.with_native(|state, data| {
            let Some(surface) = data.surfaces.get_mut(&crtc) else { return };
            surface.queued = false;
            let frame_duration = frame_duration(&surface.output);
            let hw_time = metadata.as_ref().and_then(|m| match m.time {
                DrmEventTime::Monotonic(t) if !t.is_zero() => Some(t),
                _ => None,
            });
            let seq = metadata.as_ref().map(|m| m.sequence).unwrap_or(0) as u64;
            let (clock, flags): (Time<Monotonic>, _) = match hw_time {
                Some(t) => (
                    t.into(),
                    wp_presentation_feedback::Kind::Vsync
                        | wp_presentation_feedback::Kind::HwClock
                        | wp_presentation_feedback::Kind::HwCompletion,
                ),
                None => (now, wp_presentation_feedback::Kind::Vsync),
            };
            match surface.drm_output.frame_submitted() {
                Ok(user_data) => {
                    if let Some(mut feedback) = user_data.flatten() {
                        feedback.presented(clock, Refresh::fixed(frame_duration), seq, flags);
                    }
                    // Repaint late in the frame so clients get most of it to draw.
                    state.schedule_render(data, crtc, frame_duration.mul_f64(0.6));
                }
                Err(err) => {
                    tracing::warn!(%err, "frame_submitted failed");
                    let inactive = matches!(
                        &err,
                        smithay::backend::drm::compositor::FrameError::DrmError(DrmError::DeviceInactive)
                    );
                    if !inactive {
                        state.schedule_render(data, crtc, frame_duration);
                    }
                }
            }
        });
    }

    fn native_pause(&mut self) {
        tracing::info!("session paused (VT switched away)");
        self.with_native(|_, data| {
            data.paused = true;
            data.libinput.suspend();
            data.manager.pause();
        });
    }

    fn native_resume(&mut self) {
        tracing::info!("session resumed");
        self.with_native(|state, data| {
            if data.libinput.resume().is_err() {
                tracing::warn!("libinput resume failed");
            }
            if let Err(err) = data.manager.lock().activate(false) {
                tracing::warn!(?err, "drm activate failed");
            }
            data.paused = false;
            data.dpms_off = false;
            let crtcs: Vec<_> = data.surfaces.keys().copied().collect();
            for crtc in crtcs {
                if let Some(s) = data.surfaces.get_mut(&crtc) {
                    s.queued = false;
                    s.drm_output.reset_buffers();
                }
                state.schedule_render(data, crtc, Duration::ZERO);
            }
        });
    }

    /// Switches every output off (`false`) or back on (`true`).
    pub fn set_dpms(&mut self, on: bool) {
        self.with_native(|state, data| {
            if data.dpms_off != on {
                return;
            }
            let crtcs: Vec<_> = data.surfaces.keys().copied().collect();
            if !on && data.surfaces.values().any(|s| s.queued) {
                return; // a flip is still in flight; the next tick retries
            }
            for crtc in &crtcs {
                let connector = data.surfaces[crtc].connector;
                set_connector_dpms(data.manager.device(), connector, on);
            }
            data.dpms_off = !on;
            tracing::info!(on, "DPMS");
            if on {
                for crtc in crtcs {
                    if let Some(s) = data.surfaces.get_mut(&crtc) {
                        s.queued = false;
                        s.drm_output.reset_buffers();
                    }
                    state.schedule_render(data, crtc, Duration::ZERO);
                }
            }
        });
    }

    /// Turns the displays off after `[idle] dpms_timeout` seconds without input.
    pub fn dpms_tick(&mut self) {
        let timeout = Duration::from_secs(self.config.idle.dpms_timeout as u64);
        if timeout.is_zero() || self.idle_notifier_state.is_inhibited() {
            return;
        }
        if self.last_activity.elapsed() >= timeout {
            self.set_dpms(false);
        }
    }

    /// Mode switch for `wlr-output-management`; false if the mode is not usable.
    pub fn native_set_mode(&mut self, output: &Output, mode: WlMode) -> bool {
        self.with_native(|state, data| {
            let Some(surface) = data.surfaces.values_mut().find(|s| &s.output == output) else {
                return false;
            };
            let Some(drm_mode) = surface.drm_modes.iter().find(|m| WlMode::from(**m) == mode).copied() else {
                return false;
            };
            match surface
                .drm_output
                .use_mode(drm_mode, &mut data.renderer, &DrmOutputRenderElements::<GlesRenderer, Element>::default())
            {
                Ok(()) => {
                    output.change_current_state(Some(mode), None, None, None);
                    smithay::desktop::layer_map_for_output(output).arrange();
                    let crtc = surface.drm_output.crtc();
                    state.schedule_render(data, crtc, Duration::ZERO);
                    true
                }
                Err(err) => {
                    tracing::warn!(%err, "mode switch failed");
                    false
                }
            }
        })
        .unwrap_or(false)
    }

    /// Switches virtual terminal (Ctrl+Alt+Fn).
    pub fn change_vt(&mut self, vt: i32) {
        if let Some(Backend::Udev(data)) = &mut self.backend {
            data.change_vt(vt);
        }
    }

    pub fn dpms_is_off(&self) -> bool {
        matches!(&self.backend, Some(Backend::Udev(d)) if d.dpms_off())
    }
}

fn frame_duration(output: &Output) -> Duration {
    let refresh = output.current_mode().map(|m| m.refresh).filter(|r| *r > 0).unwrap_or(60_000);
    Duration::from_secs_f64(1000.0 / refresh as f64)
}

fn set_connector_dpms(device: &DrmDevice, connector: connector::Handle, on: bool) {
    let Ok(props) = device.get_properties(connector) else { return };
    for (handle, _) in props {
        let Ok(info) = device.get_property(handle) else { continue };
        if info.name().to_str() == Ok("DPMS") {
            // 0 = On, 3 = Off
            if let Err(err) = device.set_property(connector, handle, if on { 0 } else { 3 }) {
                tracing::warn!(%err, "setting DPMS failed");
            }
            return;
        }
    }
}

fn configure_touchpad(device: &mut input::Device, cfg: &crate::config::Touchpad) {
    // Only touchpads have tap fingers; mice and keyboards are left alone.
    if device.config_tap_finger_count() == 0 {
        return;
    }
    let _ = device.config_tap_set_enabled(cfg.tap);
    if device.config_scroll_has_natural_scroll() {
        let _ = device.config_scroll_set_natural_scroll_enabled(cfg.natural_scroll);
    }
    let method = match cfg.click_method.as_str() {
        "clickfinger" => Some(input::ClickMethod::Clickfinger),
        "button_areas" | "areas" => Some(input::ClickMethod::ButtonAreas),
        _ => None,
    };
    if let Some(method) = method
        && device.config_click_methods().contains(&method)
    {
        let _ = device.config_click_set_method(method);
    }
}

type CursorImage = (MemoryRenderBuffer, Point<i32, Logical>);

/// xcursor images, loaded lazily per cursor icon.
struct CursorCache {
    theme: CursorTheme,
    size: u32,
    loaded: HashMap<&'static str, Option<CursorImage>>,
}

impl CursorCache {
    fn load() -> Self {
        let name = std::env::var("XCURSOR_THEME").unwrap_or_else(|_| "default".into());
        let size = std::env::var("XCURSOR_SIZE").ok().and_then(|s| s.parse().ok()).unwrap_or(24);
        Self { theme: CursorTheme::load(&name), size, loaded: HashMap::new() }
    }

    fn get(&mut self, icon: smithay::input::pointer::CursorIcon) -> Option<(&MemoryRenderBuffer, Point<i32, Logical>)> {
        let key = icon.name();
        if !self.loaded.contains_key(key) {
            let names = std::iter::once(key).chain(icon.alt_names().iter().copied()).chain(["default", "left_ptr"]);
            let image = names.into_iter().find_map(|n| self.theme.load_icon(n)).and_then(|p| read_image(&p, self.size));
            let entry = image.map(|img| {
                let buffer = MemoryRenderBuffer::from_slice(
                    &img.pixels_rgba,
                    Fourcc::Argb8888,
                    (img.width as i32, img.height as i32),
                    1,
                    smithay::utils::Transform::Normal,
                    None,
                );
                (buffer, Point::from((img.xhot as i32, img.yhot as i32)))
            });
            if entry.is_none() {
                tracing::warn!(icon = key, "no xcursor image found");
            }
            self.loaded.insert(key, entry);
        }
        self.loaded.get(key)?.as_ref().map(|(b, h)| (b, *h))
    }
}

fn read_image(path: &Path, size: u32) -> Option<Image> {
    let data = std::fs::read(path).ok()?;
    let images = parse_xcursor(&data)?;
    images.into_iter().min_by_key(|i| (size as i32 - i.size as i32).abs())
}
