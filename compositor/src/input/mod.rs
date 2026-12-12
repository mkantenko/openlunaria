//! Input: keyboard shortcuts, pointer routing, click-to-focus and Super+drag.

pub mod keybinds;
pub mod layout;

use smithay::{
    backend::input::{
        AbsolutePositionEvent, Axis, InputTime, AxisSource, ButtonState, Event, InputBackend, InputEvent, KeyState,
        KeyboardKeyEvent, PointerAxisEvent, PointerButtonEvent, PointerMotionEvent,
    },
    desktop::find_popup_root_surface,
    input::{
        keyboard::{FilterResult, Layout, ModifiersState},
        pointer::{AxisFrame, ButtonEvent, GrabStartData, MotionEvent, RelativeMotionEvent},
    },
    reexports::wayland_server::protocol::wl_surface::WlSurface,
    utils::{Logical, Point, SERIAL_COUNTER},
};

use self::keybinds::{Action, Mods, modifier_of};
use crate::{
    state::LunariaState,
    wm::{
        WindowId,
        grabs::{BUTTON_LEFT, edges_for_point, is_drag_button},
    },
};

impl LunariaState {
    pub fn process_input_event<I: InputBackend>(&mut self, event: InputEvent<I>) {
        self.idle_notifier_state.notify_activity(&self.seat);
        self.note_activity();
        self.enforce_lock_focus();
        match event {
            InputEvent::Keyboard { event } => self.on_keyboard::<I>(event),
            InputEvent::PointerMotion { event } => {
                let delta = event.delta();
                let pos = self.clamp_to_output(self.pointer_location() + delta);
                self.pointer_moved(pos, event.time(), Some((delta, event.delta_unaccel())));
            }
            InputEvent::PointerMotionAbsolute { event } => {
                let geo = self.output_rect();
                let pos = event.position_transformed(geo.size) + geo.loc.to_f64();
                self.pointer_moved(pos, event.time(), None);
            }
            InputEvent::PointerButton { event } => self.on_pointer_button::<I>(event),
            InputEvent::PointerAxis { event } => self.on_pointer_axis::<I>(event),
            _ => {}
        }
        self.run_pending_actions();
        if let Some(vt) = self.vt_switch.take() {
            self.change_vt(vt);
        }
    }

    pub(crate) fn pointer_location(&self) -> Point<f64, Logical> {
        self.seat
            .get_pointer()
            .map(|p| p.current_location())
            .unwrap_or_default()
    }

    fn clamp_to_output(&self, pos: Point<f64, Logical>) -> Point<f64, Logical> {
        let r = self.output_rect();
        (
            pos.x.clamp(r.loc.x as f64, (r.loc.x + r.size.w - 1) as f64),
            pos.y.clamp(r.loc.y as f64, (r.loc.y + r.size.h - 1) as f64),
        )
            .into()
    }

    fn pointer_moved(
        &mut self,
        pos: Point<f64, Logical>,
        time: InputTime,
        relative: Option<(Point<f64, Logical>, Point<f64, Logical>)>,
    ) {
        let Some(pointer) = self.seat.get_pointer() else { return };
        let serial = SERIAL_COUNTER.next_serial();
        let locked = pointer
            .current_focus()
            .is_some_and(|f| crate::handlers::pointer_locked(&f, &pointer));
        let pos = if locked { pointer.current_location() } else { self.clamp_to_output(pos) };
        let under = self.surface_under(pos);
        self.update_ssd_hover(pos);
        pointer.motion(self, under.clone(), &MotionEvent { location: pos, serial, time });
        if let Some((delta, delta_unaccel)) = relative {
            pointer.relative_motion(
                self,
                under,
                &RelativeMotionEvent {
                    delta,
                    delta_unaccel,
                    time,
                },
            );
        }
        pointer.frame(self);
    }

    fn on_keyboard<I: InputBackend>(&mut self, event: I::KeyboardKeyEvent) {
        let Some(keyboard) = self.seat.get_keyboard() else { return };
        let serial = SERIAL_COUNTER.next_serial();
        let state = event.state();
        let code = event.key_code();
        keyboard.input::<(), _>(self, code, state, serial, event.time(), |st, mods, handle| {
            // Ctrl+Alt+Fn arrives as XF86Switch_VT_n once xkb has modified the key.
            let vt = (0x1008fe01..=0x1008fe0c).contains(&handle.modified_sym().raw());
            if vt && state == KeyState::Pressed {
                st.vt_switch = Some((handle.modified_sym().raw() - 0x1008fe01 + 1) as i32);
                st.keys.swallowed.insert(code.raw());
                return FilterResult::Intercept(());
            }
            if st.session_locked {
                // No shortcuts (not even the Super tap) reach past the lock screen.
                st.keys.tap_candidate = None;
                return FilterResult::Forward;
            }
            st.key_filter(mods, handle.raw_latin_sym_or_raw_current_sym(), state == KeyState::Pressed, code.raw())
        });
    }

    /// Decides whether a key event is a shortcut (intercepted) or goes to the focused client.
    fn key_filter(
        &mut self,
        mods: &ModifiersState,
        sym: Option<smithay::input::keyboard::Keysym>,
        pressed: bool,
        code: u32,
    ) -> FilterResult<()> {
        let held = Mods::from_state(mods);
        let modifier = sym.and_then(modifier_of);

        if pressed {
            if let Some(m) = modifier {
                // A modifier pressed while nothing else is held may turn out to be a tap.
                self.keys.tap_candidate = (held == m).then_some(m);
                return FilterResult::Forward;
            }
            self.keys.tap_candidate = None;
            let Some(sym) = sym else { return FilterResult::Forward };

            if self.keys.switcher_active && sym.raw() == smithay::input::keyboard::keysyms::KEY_Escape {
                self.keys.switcher_active = false;
                self.keys.swallowed.insert(code);
                self.pending_actions.push(Action::Shell("switcher.cancel".into()));
                return FilterResult::Intercept(());
            }
            if let Some(action) = self.binds.lookup(held, sym).cloned() {
                if matches!(&action, Action::Shell(n) if n == "switcher.next" || n == "switcher.prev") {
                    self.keys.switcher_active = true;
                }
                self.keys.swallowed.insert(code);
                self.pending_actions.push(action);
                return FilterResult::Intercept(());
            }
            return FilterResult::Forward;
        }

        if self.keys.swallowed.remove(&code) {
            return FilterResult::Intercept(());
        }
        if let Some(m) = modifier {
            if self.keys.tap_candidate == Some(m) {
                self.keys.tap_candidate = None;
                if let Some(action) = self.binds.lookup_tap(m).cloned() {
                    self.pending_actions.push(action);
                }
            }
            if m.alt && !held.alt && self.keys.switcher_active {
                self.keys.switcher_active = false;
                self.pending_actions.push(Action::Shell("switcher.commit".into()));
            }
        }
        FilterResult::Forward
    }

    fn run_pending_actions(&mut self) {
        for action in std::mem::take(&mut self.pending_actions) {
            self.run_action(action);
        }
    }

    /// Window id of the toplevel that owns `surface` (as subsurface or popup).
    pub fn window_id_for_surface(&self, surface: &WlSurface) -> Option<WindowId> {
        if let Some(m) = self.wm.find_by_surface(surface) {
            return Some(m.id);
        }
        let popup = self.popups.find_popup(surface)?;
        let root = find_popup_root_surface(&popup).ok()?;
        self.wm.find_by_surface(&root).map(|m| m.id)
    }

    fn on_pointer_button<I: InputBackend>(&mut self, event: I::PointerButtonEvent) {
        let (Some(pointer), Some(keyboard)) = (self.seat.get_pointer(), self.seat.get_keyboard()) else {
            return;
        };
        let serial = SERIAL_COUNTER.next_serial();
        let button = event.button_code();
        let state = event.state();

        tracing::debug!(button, ?state, logo = keyboard.modifier_state().logo, loc = ?pointer.current_location(), "pointer button");
        if state == ButtonState::Pressed && !self.session_locked {
            self.keys.tap_candidate = None;
            let loc = pointer.current_location();
            let under = self.surface_under(loc);
            let target = under.as_ref().and_then(|(s, _)| self.window_id_for_surface(s));

            if !pointer.is_grabbed() {
                // Super+drag moves (left) or resizes (right) the window under the pointer.
                if keyboard.modifier_state().logo
                    && is_drag_button(button)
                    && let Some(id) = target
                    && let Some(geo) = self
                        .wm
                        .get(id)
                        .and_then(|m| self.space.element_geometry(&m.window))
                {
                    let start_data = GrabStartData {
                        focus: None,
                        button,
                        location: loc,
                    };
                    if button == BUTTON_LEFT {
                        self.start_move(id, start_data, serial, button);
                    } else {
                        self.start_resize(id, start_data, serial, edges_for_point(geo, loc), button);
                    }
                    if pointer.is_grabbed() {
                        return;
                    }
                }
                if let Some((id, hit)) = self.ssd_hit(loc) {
                    self.on_ssd_press(id, hit, button, loc, serial);
                    return;
                }
                match target {
                    Some(id) => {
                        if let Some(w) = self.wm.get(id).map(|m| m.window.clone()) {
                            self.focus_window(&w);
                        }
                    }
                    None if under.is_none() => self.clear_focus(),
                    None => {
                        if let Some((surface, _)) = &under {
                            self.focus_layer_on_click(surface);
                        }
                    }
                }
            }
        }

        pointer.button(self, &ButtonEvent { button, state, serial, time: event.time() });
        pointer.frame(self);
    }

    /// Remembers which titlebar button the pointer is over so it is drawn highlighted.
    fn update_ssd_hover(&mut self, pos: Point<f64, Logical>) {
        let hover = match self.ssd_hit(pos) {
            Some((id, crate::render::ssd::Hit::Button(b))) if !self.session_locked => Some((id, b)),
            _ => None,
        };
        self.wm.ssd_hover = hover;
    }

    /// A press on a server-side titlebar, button or edge.
    fn on_ssd_press(&mut self, id: WindowId, hit: crate::render::ssd::Hit, button: u32, loc: Point<f64, Logical>, serial: smithay::utils::Serial) {
        use crate::render::ssd::{Button, Hit};
        if let Some(w) = self.wm.get(id).map(|m| m.window.clone()) {
            self.focus_window(&w);
        }
        if button != BUTTON_LEFT {
            return;
        }
        let start_data = GrabStartData { focus: None, button, location: loc };
        match hit {
            Hit::Button(Button::Close) => self.close_window(id),
            Hit::Button(Button::Minimize) => self.minimize_window(id),
            Hit::Button(Button::Maximize) => self.toggle_maximize(id),
            Hit::Edge(edges) => self.start_resize(id, start_data, serial, edges, button),
            Hit::Titlebar => {
                let now = std::time::Instant::now();
                let double = self
                    .wm
                    .last_title_click
                    .is_some_and(|(last, at)| last == id && now.duration_since(at) < std::time::Duration::from_millis(400));
                if double {
                    self.wm.last_title_click = None;
                    self.toggle_maximize(id);
                } else {
                    self.wm.last_title_click = Some((id, now));
                    self.start_move(id, start_data, serial, button);
                }
            }
        }
    }

    fn on_pointer_axis<I: InputBackend>(&mut self, event: I::PointerAxisEvent) {
        let source = event.source();
        let amount = |axis| {
            event
                .amount(axis)
                .unwrap_or_else(|| event.amount_v120(axis).unwrap_or(0.0) * 15.0 / 120.)
        };
        let (h, v) = (amount(Axis::Horizontal), amount(Axis::Vertical));
        let mut frame = AxisFrame::new(event.time()).source(source);
        for (axis, value) in [(Axis::Horizontal, h), (Axis::Vertical, v)] {
            if value != 0.0 {
                frame = frame.value(axis, value);
                if let Some(discrete) = event.amount_v120(axis) {
                    frame = frame.v120(axis, discrete as i32);
                }
            } else if source == AxisSource::Finger {
                frame = frame.stop(axis);
            }
        }
        if let Some(pointer) = self.seat.get_pointer() {
            pointer.axis(self, frame);
            pointer.frame(self);
        }
    }

    /// Switches the active keyboard layout and records it for the focused application.
    pub fn set_layout(&mut self, index: usize) {
        if index >= self.layouts.names.len() {
            return;
        }
        self.apply_layout(index);
        let app = self
            .wm
            .focused
            .and_then(|id| self.wm.get(id))
            .and_then(|m| m.window.toplevel().map(|t| t.wl_surface().clone()))
            .and_then(|s| Self::app_id_of(&s));
        if let Some(app) = app {
            self.layouts.per_app.remember(&app, index);
        }
    }

    /// Makes `index` the active xkb layout without touching the per-app memory.
    pub fn apply_layout(&mut self, index: usize) {
        if index >= self.layouts.names.len() || index == self.layouts.current {
            return;
        }
        if let Some(kb) = self.seat.get_keyboard() {
            kb.with_xkb_state(self, |mut ctx| ctx.set_layout(Layout(index as u32)));
        }
        self.layouts.last = self.layouts.current;
        self.layouts.current = index;
        self.emit_event(serde_json::json!({"event": "layout", "index": index}));
    }
}
