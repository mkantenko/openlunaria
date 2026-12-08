//! Wayland protocol handler implementations for [`LunariaState`].

mod compositor;
mod layer_shell;
mod screencopy;
mod session_lock;
mod xdg_shell;

use smithay::{
    backend::allocator::dmabuf::Dmabuf,
    delegate_dispatch2,
    desktop::{PopupKind, PopupManager},
    input::{
        Seat, SeatHandler, SeatState,
        dnd::{DnDGrab, DndGrabHandler, GrabType, Source},
        pointer::{CursorImageStatus, Focus, PointerHandle},
    },
    reexports::wayland_server::{Resource, protocol::wl_surface::WlSurface},
    utils::{Logical, Point, Rectangle, Serial},
    wayland::{
        dmabuf::{DmabufGlobal, DmabufHandler, DmabufState, ImportNotifier},
        fractional_scale::{FractionalScaleHandler, with_fractional_scale},
        idle_inhibit::IdleInhibitHandler,
        idle_notify::{IdleNotifierHandler, IdleNotifierState},
        input_method::{InputMethodHandler, PopupSurface},
        output::OutputHandler,
        pointer_constraints::{
            ConstraintRemove, PointerConstraint, PointerConstraintsHandler, with_pointer_constraint,
        },
        seat::WaylandFocus,
        selection::{
            SelectionHandler,
            data_device::{DataDeviceHandler, DataDeviceState, WaylandDndGrabHandler, set_data_device_focus},
            ext_data_control, primary_selection::{PrimarySelectionHandler, PrimarySelectionState, set_primary_focus},
            wlr_data_control,
        },
        text_input::TextInputActivation,
    },
};

use crate::state::LunariaState;

impl SeatHandler for LunariaState {
    type KeyboardFocus = WlSurface;
    type PointerFocus = WlSurface;
    type TouchFocus = WlSurface;

    fn seat_state(&mut self) -> &mut SeatState<Self> {
        &mut self.seat_state
    }

    fn cursor_image(&mut self, _seat: &Seat<Self>, image: CursorImageStatus) {
        self.cursor_status = image;
    }

    fn focus_changed(&mut self, seat: &Seat<Self>, focused: Option<&WlSurface>) {
        let dh = &self.display_handle;
        let client = focused.and_then(|s| dh.get_client(s.id()).ok());
        set_data_device_focus(dh, seat, client.clone());
        set_primary_focus(dh, seat, client);
    }
}

impl SelectionHandler for LunariaState {
    type SelectionUserData = ();
}

impl DataDeviceHandler for LunariaState {
    fn data_device_state(&mut self) -> &mut DataDeviceState {
        &mut self.data_device_state
    }
}

impl WaylandDndGrabHandler for LunariaState {
    fn dnd_requested<S: Source>(
        &mut self,
        source: S,
        _icon: Option<WlSurface>,
        seat: Seat<Self>,
        serial: Serial,
        type_: GrabType,
    ) {
        match type_ {
            GrabType::Pointer => {
                let Some(ptr) = seat.get_pointer() else { return };
                let Some(start_data) = ptr.grab_start_data() else { return };
                let grab = DnDGrab::new_pointer(&self.display_handle, start_data, source, seat);
                ptr.set_grab(self, grab, serial, Focus::Keep);
            }
            GrabType::Touch => source.cancel(),
        }
    }
}

impl DndGrabHandler for LunariaState {}

impl PrimarySelectionHandler for LunariaState {
    fn primary_selection_state(&mut self) -> &mut PrimarySelectionState {
        &mut self.primary_selection_state
    }
}

impl wlr_data_control::DataControlHandler for LunariaState {
    fn data_control_state(&mut self) -> &mut wlr_data_control::DataControlState {
        &mut self.wlr_data_control_state
    }
}

impl ext_data_control::DataControlHandler for LunariaState {
    fn data_control_state(&mut self) -> &mut ext_data_control::DataControlState {
        &mut self.ext_data_control_state
    }
}

impl OutputHandler for LunariaState {}

impl FractionalScaleHandler for LunariaState {
    fn new_fractional_scale(&mut self, surface: WlSurface) {
        let scale = self
            .output()
            .map(|o| o.current_scale().fractional_scale())
            .unwrap_or(1.0);
        smithay::wayland::compositor::with_states(&surface, |states| {
            with_fractional_scale(states, |fs| fs.set_preferred_scale(scale));
        });
    }
}

impl IdleNotifierHandler for LunariaState {
    fn idle_notifier_state(&mut self) -> &mut IdleNotifierState<Self> {
        &mut self.idle_notifier_state
    }
}

impl IdleInhibitHandler for LunariaState {
    fn inhibit(&mut self, surface: WlSurface) {
        self.idle_inhibitors.insert(surface);
        self.idle_notifier_state.set_is_inhibited(true);
    }

    fn uninhibit(&mut self, surface: WlSurface) {
        self.idle_inhibitors.remove(&surface);
        self.idle_notifier_state
            .set_is_inhibited(!self.idle_inhibitors.is_empty());
    }
}

impl PointerConstraintsHandler for LunariaState {
    fn new_constraint(&mut self, surface: &WlSurface, pointer: &PointerHandle<Self>) {
        let Some(focus) = pointer.current_focus() else { return };
        if focus.wl_surface().as_deref() == Some(surface) {
            with_pointer_constraint(surface, pointer, |constraint| {
                if let Some(c) = constraint {
                    c.activate();
                }
            });
        }
    }

    fn remove_constraint(
        &mut self,
        _surface: &WlSurface,
        _pointer: &PointerHandle<Self>,
        _constraint_remove: ConstraintRemove,
    ) {
    }

    fn cursor_position_hint(
        &mut self,
        _surface: &WlSurface,
        _pointer: &PointerHandle<Self>,
        _location: Point<f64, Logical>,
    ) {
    }
}

/// True while the focused surface holds an active pointer lock.
pub fn pointer_locked(surface: &WlSurface, pointer: &PointerHandle<LunariaState>) -> bool {
    with_pointer_constraint(surface, pointer, |c| {
        matches!(c.as_deref(), Some(c @ PointerConstraint::Locked(_)) if c.is_active())
    })
}

impl smithay::wayland::virtual_pointer::VirtualPointerHandler for LunariaState {
    fn process_virtual_pointer_event(
        &mut self,
        event: smithay::backend::input::InputEvent<smithay::wayland::virtual_pointer::VirtualPointerBackend>,
    ) {
        self.process_input_event(event);
    }
}

impl smithay::wayland::virtual_keyboard::VirtualKeyboardHandler for LunariaState {
    fn process_virtual_keyboard_event(
        &mut self,
        event: smithay::backend::input::InputEvent<smithay::wayland::virtual_keyboard::VirtualKeyboardBackend>,
    ) {
        use smithay::{backend::input::InputEvent, wayland::virtual_keyboard::VirtualKeyboardSpecialEvent};
        match event {
            // The device's keycodes only mean something under its own keymap.
            InputEvent::DeviceAdded { device }
            | InputEvent::Special(VirtualKeyboardSpecialEvent::KeymapChanged { device }) => {
                if let (Some(keymap), Some(kb)) = (device.keymap(), self.seat.get_keyboard())
                    && let Err(err) = kb.set_keymap_from_keymap_file(self, keymap)
                {
                    tracing::warn!(?err, "virtual keyboard keymap rejected");
                }
            }
            InputEvent::Special(VirtualKeyboardSpecialEvent::Modifiers {
                mods_depressed,
                mods_latched,
                mods_locked,
                group,
                ..
            }) => {
                if let Some(kb) = self.seat.get_keyboard() {
                    kb.with_xkb_state(self, |mut ctx| {
                        ctx.set_modifier_mask(mods_depressed, mods_latched, mods_locked, group)
                    });
                }
            }
            other => self.process_input_event(other),
        }
    }
}

impl smithay::input::tablet::TabletSeatHandler for LunariaState {
    type ToolFocus = WlSurface;
}

impl TextInputActivation for LunariaState {}

impl InputMethodHandler for LunariaState {
    fn new_popup(&mut self, surface: PopupSurface) {
        if let Err(err) = self.popups.track_popup(PopupKind::from(surface)) {
            tracing::warn!(%err, "failed to track input method popup");
        }
    }

    fn popup_repositioned(&mut self, _surface: PopupSurface) {}

    fn dismiss_popup(&mut self, surface: PopupSurface) {
        if let Some(parent) = surface.get_parent().map(|p| p.surface.clone()) {
            let _ = PopupManager::dismiss_popup(&parent, &PopupKind::from(surface));
        }
    }

    fn parent_geometry(&self, parent: &WlSurface) -> Rectangle<i32, Logical> {
        self.window_for_surface(parent)
            .map(|w| w.geometry())
            .unwrap_or_default()
    }
}

impl DmabufHandler for LunariaState {
    fn dmabuf_state(&mut self) -> &mut DmabufState {
        self.backend
            .as_mut()
            .expect("dmabuf global exists only with a backend")
            .dmabuf_state()
    }

    fn dmabuf_imported(&mut self, _global: &DmabufGlobal, dmabuf: Dmabuf, notifier: ImportNotifier) {
        let ok = self
            .backend
            .as_mut()
            .is_some_and(|b| b.import_dmabuf(&dmabuf));
        if ok {
            let _ = notifier.successful::<LunariaState>();
        } else {
            notifier.failed();
        }
    }
}

delegate_dispatch2!(LunariaState);
