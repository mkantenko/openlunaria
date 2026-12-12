//! The compositor state: every Smithay protocol state plus our own window-management state.

use std::{
    collections::{HashMap, HashSet},
    sync::Arc,
};

use smithay::{
    desktop::{PopupManager, Space, Window, WindowSurfaceType, layer_map_for_output},
    input::{
        Seat, SeatState,
        keyboard::XkbConfig,
        pointer::CursorImageStatus,
    },
    output::Output,
    reexports::{
        calloop::{LoopHandle, LoopSignal},
        wayland_server::{
            Display, DisplayHandle,
            backend::{ClientData, ClientId, DisconnectReason},
            protocol::wl_surface::WlSurface,
        },
    },
    utils::{Clock, Logical, Monotonic, Point},
    wayland::{
        compositor::{CompositorClientState, CompositorState},
        cursor_shape::CursorShapeManagerState,
        fractional_scale::FractionalScaleManagerState,
        idle_inhibit::IdleInhibitManagerState,
        idle_notify::IdleNotifierState,
        input_method::InputMethodManagerState,
        output::OutputManagerState,
        pointer_constraints::PointerConstraintsState,
        presentation::PresentationState,
        relative_pointer::RelativePointerManagerState,
        selection::{
            data_device::DataDeviceState, ext_data_control, primary_selection::PrimarySelectionState,
            wlr_data_control,
        },
        foreign_toplevel_list::{ForeignToplevelHandle, ForeignToplevelListState},
        image_capture_source::{ImageCaptureSourceState, OutputCaptureSourceState},
        image_copy_capture::{ImageCopyCaptureState, Session},
        session_lock::{LockSurface, SessionLockManagerState},
        shell::{
            wlr_layer::{Layer, WlrLayerShellState},
            xdg::{XdgShellState, decoration::XdgDecorationState},
        },
        shm::ShmState,
        single_pixel_buffer::SinglePixelBufferState,
        socket::ListeningSocketSource,
        text_input::TextInputManagerState,
        virtual_keyboard::VirtualKeyboardManagerState,
        virtual_pointer::VirtualPointerManagerState,
        viewporter::ViewporterState,
        xdg_activation::XdgActivationState,
    },
};

use crate::{
    backend::Backend,
    config::Config,
    input::{keybinds::BindTable, layout::PerAppLayouts},
    ipc::Ipc,
    protocols::{
        hyprland_toplevel_export::ToplevelExportState, output_management::OutputManagementState,
        wlr_foreign_toplevel::WlrForeignToplevelState,
    },
    spawn::Procs,
    wm::{WindowId, Wm},
};

#[derive(Default)]
pub struct ClientState {
    pub compositor_state: CompositorClientState,
}

impl ClientData for ClientState {
    fn initialized(&self, _client_id: ClientId) {}
    fn disconnected(&self, _client_id: ClientId, _reason: DisconnectReason) {}
}

/// Keyboard layouts known to the compositor.
pub struct Layouts {
    pub names: Vec<String>,
    pub current: usize,
    pub last: usize,
    pub per_app: PerAppLayouts,
}

impl Layouts {
    pub fn from_config(cfg: &Config) -> Self {
        let names: Vec<String> = cfg
            .input
            .keyboard
            .layout
            .split(',')
            .map(|s| s.trim().to_owned())
            .filter(|s| !s.is_empty())
            .collect();
        Self {
            names: if names.is_empty() { vec!["us".into()] } else { names },
            current: 0,
            last: 0,
            per_app: PerAppLayouts::default(),
        }
    }
}

/// Transient key-handling state (Super tap detection, Alt+Tab switcher session).
#[derive(Default)]
pub struct KeyState {
    /// A lone modifier was pressed and nothing else happened since.
    pub tap_candidate: Option<crate::input::keybinds::Mods>,
    /// Alt+Tab opened the switcher; Alt release commits it.
    pub switcher_active: bool,
    /// Key codes whose press was intercepted, so their release is swallowed too.
    pub swallowed: HashSet<u32>,
}

/// Protocol states are held only to keep their globals alive, so some are never read.
#[allow(dead_code)]
pub struct LunariaState {
    pub clock: Clock<Monotonic>,
    pub socket_name: String,
    pub nested: bool,
    pub display_handle: DisplayHandle,
    pub loop_handle: LoopHandle<'static, LunariaState>,
    pub loop_signal: LoopSignal,

    pub backend: Option<Backend>,

    pub config: Config,
    pub binds: BindTable,
    pub config_mtime: Option<std::time::SystemTime>,

    pub space: Space<Window>,
    pub popups: PopupManager,
    pub wm: Wm,
    pub layouts: Layouts,
    pub keys: KeyState,
    pub ipc: Ipc,
    pub procs: Procs,

    pub cursor_status: CursorImageStatus,
    pub idle_inhibitors: HashSet<WlSurface>,
    pub pending_actions: Vec<crate::input::keybinds::Action>,
    /// Last user input; drives DPMS on the native backend.
    pub last_activity: std::time::Instant,
    /// Set by the ext-session-lock handler while a lock client holds the lock.
    pub session_locked: bool,
    /// A Ctrl+Alt+Fn press asked for this VT; carried out after the key event is handled.
    pub vt_switch: Option<i32>,
    pub output_management: OutputManagementState,
    /// The lock client's `ext_session_lock_v1` object while the session is locked.
    pub lock_client: Option<smithay::reexports::wayland_protocols::ext::session_lock::v1::server::ext_session_lock_v1::ExtSessionLockV1>,
    pub lock_surfaces: Vec<(Output, LockSurface)>,
    /// Layer surface that was given keyboard focus (exclusive, or clicked while on-demand).
    pub layer_keyboard_focus: Option<WlSurface>,
    /// `layer_keyboard_focus` came from a click on an on-demand surface, not from exclusivity.
    pub layer_focus_by_click: bool,
    pub wlr_toplevels: WlrForeignToplevelState,
    pub ext_toplevel_list: ForeignToplevelListState,
    pub ext_handles: HashMap<WindowId, ForeignToplevelHandle>,
    pub toplevel_export: ToplevelExportState,
    pub capture_sessions: Vec<Session>,
    /// Compiled window-effect shaders (built on first frame) and whether that failed.
    pub fx: Option<crate::render::Fx>,
    pub fx_failed: bool,
    pub layer_fx: HashMap<WlSurface, crate::render::LayerFx>,

    pub compositor_state: CompositorState,
    pub xdg_shell_state: XdgShellState,
    pub xdg_decoration_state: XdgDecorationState,
    pub layer_shell_state: WlrLayerShellState,
    pub session_lock_state: SessionLockManagerState,
    pub image_capture_source_state: ImageCaptureSourceState,
    pub output_capture_source_state: OutputCaptureSourceState,
    pub image_copy_capture_state: ImageCopyCaptureState,
    pub shm_state: ShmState,
    pub output_manager_state: OutputManagerState,
    pub seat_state: SeatState<LunariaState>,
    pub data_device_state: DataDeviceState,
    pub primary_selection_state: PrimarySelectionState,
    pub wlr_data_control_state: wlr_data_control::DataControlState,
    pub ext_data_control_state: ext_data_control::DataControlState,
    pub viewporter_state: ViewporterState,
    pub fractional_scale_state: FractionalScaleManagerState,
    pub presentation_state: PresentationState,
    pub cursor_shape_state: CursorShapeManagerState,
    pub relative_pointer_state: RelativePointerManagerState,
    pub pointer_constraints_state: PointerConstraintsState,
    pub xdg_activation_state: XdgActivationState,
    pub idle_notifier_state: IdleNotifierState<LunariaState>,
    pub idle_inhibit_state: IdleInhibitManagerState,
    pub single_pixel_buffer_state: SinglePixelBufferState,
    pub text_input_state: TextInputManagerState,
    pub input_method_state: InputMethodManagerState,
    pub virtual_keyboard_state: Option<VirtualKeyboardManagerState>,
    pub virtual_pointer_state: Option<VirtualPointerManagerState>,

    pub seat: Seat<Self>,
}

impl LunariaState {
    pub fn new(
        loop_handle: LoopHandle<'static, Self>,
        loop_signal: LoopSignal,
        display: Display<Self>,
        config: Config,
        nested: bool,
    ) -> anyhow::Result<Self> {
        let dh = display.handle();
        let clock = Clock::<Monotonic>::new();

        let compositor_state = CompositorState::new::<Self>(&dh);
        let xdg_shell_state = XdgShellState::new::<Self>(&dh);
        let xdg_decoration_state = XdgDecorationState::new::<Self>(&dh);
        let shm_state = ShmState::new::<Self>(&dh, vec![]);
        let output_manager_state = OutputManagerState::new_with_xdg_output::<Self>(&dh);
        let data_device_state = DataDeviceState::new::<Self>(&dh);
        let primary_selection_state = PrimarySelectionState::new::<Self>(&dh);
        let wlr_data_control_state =
            wlr_data_control::DataControlState::new::<Self, _>(&dh, Some(&primary_selection_state), |_| true);
        let ext_data_control_state =
            ext_data_control::DataControlState::new::<Self, _>(&dh, Some(&primary_selection_state), |_| true);
        let viewporter_state = ViewporterState::new::<Self>(&dh);
        let fractional_scale_state = FractionalScaleManagerState::new::<Self>(&dh);
        let presentation_state = PresentationState::new::<Self>(&dh, clock.id() as u32);
        let cursor_shape_state = CursorShapeManagerState::new::<Self>(&dh);
        let relative_pointer_state = RelativePointerManagerState::new::<Self>(&dh);
        let pointer_constraints_state = PointerConstraintsState::new::<Self>(&dh);
        let xdg_activation_state = XdgActivationState::new::<Self>(&dh);
        let idle_notifier_state = IdleNotifierState::new(&dh, loop_handle.clone());
        let idle_inhibit_state = IdleInhibitManagerState::new::<Self>(&dh);
        let single_pixel_buffer_state = SinglePixelBufferState::new::<Self>(&dh);
        let text_input_state = TextInputManagerState::new::<Self>(&dh);
        let input_method_state = InputMethodManagerState::new::<Self, _>(&dh, |_| true);

        // Synthetic input is only offered where it is needed for testing, never to the live session
        // unless explicitly requested.
        let allow_virtual = nested || std::env::var_os("LUNARIA_ALLOW_VIRTUAL_INPUT").is_some();
        let virtual_keyboard_state =
            allow_virtual.then(|| VirtualKeyboardManagerState::new::<Self, _>(&dh, |_| true));
        let virtual_pointer_state =
            allow_virtual.then(|| VirtualPointerManagerState::new::<Self, _>(&dh, |_| true));

        let mut seat_state = SeatState::new();
        let mut seat = seat_state.new_wl_seat(&dh, "seat0");
        seat.add_pointer();
        let xkb = XkbConfig {
            layout: &config.input.keyboard.layout,
            options: Some(config.input.keyboard.options.clone()),
            ..Default::default()
        };
        seat.add_keyboard(xkb, 200, 25)
            .map_err(|e| anyhow::anyhow!("keyboard init failed: {e:?}"))?;

        let output_management = OutputManagementState::new(&dh);
        let layer_shell_state = WlrLayerShellState::new::<Self>(&dh);
        let session_lock_state = SessionLockManagerState::new::<Self, _>(&dh, |_| true);
        let image_capture_source_state = ImageCaptureSourceState::new();
        let output_capture_source_state = OutputCaptureSourceState::new::<Self>(&dh);
        let image_copy_capture_state = ImageCopyCaptureState::new::<Self>(&dh);
        let wlr_toplevels = WlrForeignToplevelState::new(&dh);
        let ext_toplevel_list = ForeignToplevelListState::new::<Self>(&dh);
        let toplevel_export = ToplevelExportState::new(&dh);
        let socket_name = Self::init_wayland_listener(display, &loop_handle)?;
        let binds = BindTable::from_config(&config.bind);
        let layouts = Layouts::from_config(&config);

        Ok(Self {
            clock,
            socket_name,
            nested,
            display_handle: dh,
            loop_handle,
            loop_signal,
            backend: None,
            binds,
            config_mtime: std::fs::metadata(Config::path()).and_then(|m| m.modified()).ok(),
            config,
            space: Space::default(),
            popups: PopupManager::default(),
            wm: Wm::default(),
            layouts,
            keys: KeyState::default(),
            ipc: Ipc::default(),
            procs: Procs::default(),
            cursor_status: CursorImageStatus::default_named(),
            idle_inhibitors: HashSet::new(),
            pending_actions: Vec::new(),
            last_activity: std::time::Instant::now(),
            session_locked: false,
            vt_switch: None,
            output_management,
            lock_client: None,
            lock_surfaces: Vec::new(),
            layer_keyboard_focus: None,
            layer_focus_by_click: false,
            wlr_toplevels,
            ext_toplevel_list,
            ext_handles: HashMap::new(),
            toplevel_export,
            capture_sessions: Vec::new(),
            fx: None,
            fx_failed: false,
            layer_fx: HashMap::new(),
            layer_shell_state,
            session_lock_state,
            image_capture_source_state,
            output_capture_source_state,
            image_copy_capture_state,
            compositor_state,
            xdg_shell_state,
            xdg_decoration_state,
            shm_state,
            output_manager_state,
            seat_state,
            data_device_state,
            primary_selection_state,
            wlr_data_control_state,
            ext_data_control_state,
            viewporter_state,
            fractional_scale_state,
            presentation_state,
            cursor_shape_state,
            relative_pointer_state,
            pointer_constraints_state,
            xdg_activation_state,
            idle_notifier_state,
            idle_inhibit_state,
            single_pixel_buffer_state,
            text_input_state,
            input_method_state,
            virtual_keyboard_state,
            virtual_pointer_state,
            seat,
        })
    }

    fn init_wayland_listener(
        display: Display<Self>,
        handle: &LoopHandle<'static, Self>,
    ) -> anyhow::Result<String> {
        use smithay::reexports::calloop::{Interest, Mode, PostAction, generic::Generic};

        let source = ListeningSocketSource::new_auto()?;
        let name = source.socket_name().to_string_lossy().into_owned();
        handle
            .insert_source(source, |stream, _, state| {
                if let Err(err) = state
                    .display_handle
                    .insert_client(stream, Arc::new(ClientState::default()))
                {
                    tracing::warn!(%err, "failed to add wayland client");
                }
            })
            .map_err(|e| anyhow::anyhow!("wayland socket source: {e}"))?;
        handle
            .insert_source(Generic::new(display, Interest::READ, Mode::Level), |_, display, state| {
                // Safety: the display is never dropped while the source is alive.
                if let Err(err) = unsafe { display.get_mut().dispatch_clients(state) } {
                    tracing::error!(%err, "dispatch_clients failed");
                    state.loop_signal.stop();
                }
                Ok(PostAction::Continue)
            })
            .map_err(|e| anyhow::anyhow!("display source: {e}"))?;
        Ok(name)
    }

    /// Re-announces outputs to `wlr-output-management` clients.
    pub fn refresh_output_management(&mut self) {
        let outputs: Vec<Output> = self.space.outputs().cloned().collect();
        let dh = self.display_handle.clone();
        self.output_management.refresh(&dh, &outputs);
    }

    pub fn output(&self) -> Option<&Output> {
        self.space.outputs().next()
    }

    /// Output rectangle minus layer-shell exclusive zones: where windows may live.
    pub fn usable_area(&self) -> smithay::utils::Rectangle<i32, Logical> {
        match self.output() {
            Some(o) => {
                let loc = self.space.output_geometry(o).map(|g| g.loc).unwrap_or_default();
                let mut zone = layer_map_for_output(o).non_exclusive_zone();
                zone.loc += loc;
                zone
            }
            None => smithay::utils::Rectangle::from_size((1920, 1080).into()),
        }
    }

    pub fn output_rect(&self) -> smithay::utils::Rectangle<i32, Logical> {
        self.output()
            .and_then(|o| self.space.output_geometry(o))
            .unwrap_or_else(|| smithay::utils::Rectangle::from_size((1920, 1080).into()))
    }

    /// The surface (and its origin in global coordinates) under a global point.
    pub fn surface_under(&self, pos: Point<f64, Logical>) -> Option<(WlSurface, Point<f64, Logical>)> {
        if self.session_locked {
            // Only the lock surface can be reached while locked.
            return self.lock_surfaces.iter().find_map(|(output, surface)| {
                let geo = self.space.output_geometry(output)?;
                (surface.alive() && geo.to_f64().contains(pos)).then(|| (surface.wl_surface().clone(), geo.loc.to_f64()))
            });
        }
        let output = self
            .space
            .outputs()
            .find(|o| self.space.output_geometry(o).is_some_and(|g| g.contains(pos.to_i32_round())))?;
        let out_loc = self.space.output_geometry(output)?.loc.to_f64();
        let rel = pos - out_loc;
        let layers = layer_map_for_output(output);

        let from_layer = |kinds: [Layer; 2]| {
            let layer = layers
                .layer_under(kinds[0], rel)
                .or_else(|| layers.layer_under(kinds[1], rel))?;
            let geo = layers.layer_geometry(layer)?;
            layer
                .surface_under(rel - geo.loc.to_f64(), WindowSurfaceType::ALL)
                .map(|(s, p)| (s, (p + geo.loc).to_f64() + out_loc))
        };

        if let Some(hit) = from_layer([Layer::Overlay, Layer::Top]) {
            return Some(hit);
        }
        // Server-side titlebars and resize edges belong to the compositor, not to a surface.
        if self.ssd_hit(pos).is_some() {
            return None;
        }
        None.or_else(|| {
                self.space.element_under(pos).and_then(|(window, loc)| {
                    window
                        .surface_under(pos - loc.to_f64(), WindowSurfaceType::ALL)
                        .map(|(s, p)| (s, (p + loc).to_f64()))
                })
            })
            .or_else(|| from_layer([Layer::Bottom, Layer::Background]))
    }

    pub fn window_for_surface(&self, surface: &WlSurface) -> Option<&Window> {
        self.wm.find_by_surface(surface).map(|m| &m.window)
    }

    pub fn app_id_of(surface: &WlSurface) -> Option<String> {
        use smithay::wayland::{compositor::with_states, shell::xdg::XdgToplevelSurfaceData};
        with_states(surface, |states| {
            states
                .data_map
                .get::<XdgToplevelSurfaceData>()
                .and_then(|d| d.lock().ok().and_then(|d| d.app_id.clone()))
        })
    }

    pub fn title_of(surface: &WlSurface) -> Option<String> {
        use smithay::wayland::{compositor::with_states, shell::xdg::XdgToplevelSurfaceData};
        with_states(surface, |states| {
            states
                .data_map
                .get::<XdgToplevelSurfaceData>()
                .and_then(|d| d.lock().ok().and_then(|d| d.title.clone()))
        })
    }
}
