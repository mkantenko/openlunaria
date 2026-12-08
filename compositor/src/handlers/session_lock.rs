//! `ext-session-lock-v1`.
//!
//! While locked only lock surfaces are drawn and receive input; with no lock surface the output
//! shows the solid clear colour (#0b1220). If the lock client dies the session stays locked until
//! another lock client locks it again; only an explicit `unlock_and_destroy` unlocks.

use smithay::{
    backend::input::InputTime,
    output::Output,
    reexports::wayland_server::{Resource, protocol::wl_output::WlOutput},
    utils::SERIAL_COUNTER,
    wayland::session_lock::{LockSurface, SessionLockHandler, SessionLockManagerState, SessionLocker},
};

use crate::state::LunariaState;

impl SessionLockHandler for LunariaState {
    fn lock_state(&mut self) -> &mut SessionLockManagerState {
        &mut self.session_lock_state
    }

    fn lock(&mut self, confirmation: SessionLocker) {
        // A live lock client owns the lock; dropping `confirmation` answers the newcomer `finished`.
        if self.session_locked && self.lock_client.as_ref().is_some_and(|l| l.is_alive()) {
            return;
        }
        if let Some(ptr) = self.seat.get_pointer() {
            ptr.unset_grab(self, SERIAL_COUNTER.next_serial(), InputTime::now());
        }
        self.lock_client = Some(confirmation.ext_session_lock().clone());
        self.lock_surfaces.clear();
        self.session_locked = true;
        self.enforce_lock_focus();
        confirmation.lock();
    }

    fn unlock(&mut self) {
        self.session_locked = false;
        self.lock_client = None;
        self.lock_surfaces.clear();
        self.restore_window_focus();
    }

    fn new_surface(&mut self, surface: LockSurface, wl_output: WlOutput) {
        let Some(output) = Output::from_resource(&wl_output) else { return };
        configure_lock_surface(&output, &surface);
        self.lock_surfaces.push((output, surface));
        self.enforce_lock_focus();
    }
}

fn configure_lock_surface(output: &Output, surface: &LockSurface) {
    if let Some(mode) = output.current_mode() {
        let size = mode.size.to_logical(1);
        surface.with_pending_state(|s| s.size = Some((size.w as u32, size.h as u32).into()));
    }
}

impl LunariaState {
    /// Sizes the lock surfaces to their outputs again (the output changed mode).
    pub fn reconfigure_lock_surfaces(&mut self) {
        for (output, surface) in &self.lock_surfaces {
            configure_lock_surface(output, surface);
            surface.send_configure();
        }
    }

    /// The lock surface that gets input while locked: the first one still alive.
    pub fn active_lock_surface(&self) -> Option<&LockSurface> {
        self.lock_surfaces.iter().map(|(_, s)| s).find(|s| s.alive() && s.wl_surface().is_alive())
    }

    /// While locked, keyboard focus belongs to the lock surface (or nobody) and nothing else.
    pub fn enforce_lock_focus(&mut self) {
        if !self.session_locked {
            return;
        }
        let wanted = self.active_lock_surface().map(|s| s.wl_surface().clone());
        if let Some(keyboard) = self.seat.get_keyboard()
            && keyboard.current_focus() != wanted
        {
            keyboard.set_focus(self, wanted, SERIAL_COUNTER.next_serial());
        }
    }
}
