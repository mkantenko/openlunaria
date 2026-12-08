//! Interactive move / resize pointer grabs.
//!
//! Both grabs bail out (and release themselves) if the grabbed client disappears mid-drag.

use std::cell::RefCell;

use smithay::{
    desktop::Window,
    input::pointer::{
        AxisFrame, ButtonEvent, GestureHoldBeginEvent, GestureHoldEndEvent, GesturePinchBeginEvent,
        GesturePinchEndEvent, GesturePinchUpdateEvent, GestureSwipeBeginEvent, GestureSwipeEndEvent,
        GestureSwipeUpdateEvent, GrabStartData as PointerGrabStartData, MotionEvent, PointerGrab,
        PointerInnerHandle, RelativeMotionEvent,
    },
    reexports::{
        wayland_protocols::xdg::shell::server::xdg_toplevel,
        wayland_server::protocol::wl_surface::WlSurface,
    },
    utils::{IsAlive, Logical, Point, Rectangle, Serial, Size},
    wayland::{compositor, shell::xdg::SurfaceCachedState},
};

use super::WindowId;
use crate::state::LunariaState;

const BTN_LEFT: u32 = 0x110;
const BTN_RIGHT: u32 = 0x111;

bitflags::bitflags! {
    #[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
    pub struct ResizeEdge: u32 {
        const TOP    = 0b0001;
        const BOTTOM = 0b0010;
        const LEFT   = 0b0100;
        const RIGHT  = 0b1000;
        const TOP_LEFT = Self::TOP.bits() | Self::LEFT.bits();
    }
}

impl From<xdg_toplevel::ResizeEdge> for ResizeEdge {
    fn from(x: xdg_toplevel::ResizeEdge) -> Self {
        Self::from_bits_truncate(x as u32)
    }
}

/// Forwards every `PointerGrab` method the grabs do not customise.
macro_rules! forward_pointer_grab {
    () => {
        fn relative_motion(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            focus: Option<(WlSurface, Point<f64, Logical>)>,
            event: &RelativeMotionEvent,
        ) {
            handle.relative_motion(data, focus, event);
        }
        fn axis(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            details: AxisFrame,
        ) {
            handle.axis(data, details)
        }
        fn frame(&mut self, data: &mut LunariaState, handle: &mut PointerInnerHandle<'_, LunariaState>) {
            handle.frame(data);
        }
        fn gesture_swipe_begin(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GestureSwipeBeginEvent,
        ) {
            handle.gesture_swipe_begin(data, event)
        }
        fn gesture_swipe_update(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GestureSwipeUpdateEvent,
        ) {
            handle.gesture_swipe_update(data, event)
        }
        fn gesture_swipe_end(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GestureSwipeEndEvent,
        ) {
            handle.gesture_swipe_end(data, event)
        }
        fn gesture_pinch_begin(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GesturePinchBeginEvent,
        ) {
            handle.gesture_pinch_begin(data, event)
        }
        fn gesture_pinch_update(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GesturePinchUpdateEvent,
        ) {
            handle.gesture_pinch_update(data, event)
        }
        fn gesture_pinch_end(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GesturePinchEndEvent,
        ) {
            handle.gesture_pinch_end(data, event)
        }
        fn gesture_hold_begin(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GestureHoldBeginEvent,
        ) {
            handle.gesture_hold_begin(data, event)
        }
        fn gesture_hold_end(
            &mut self,
            data: &mut LunariaState,
            handle: &mut PointerInnerHandle<'_, LunariaState>,
            event: &GestureHoldEndEvent,
        ) {
            handle.gesture_hold_end(data, event)
        }
        fn start_data(&self) -> &PointerGrabStartData<LunariaState> {
            &self.start_data
        }
    };
}

pub struct MoveSurfaceGrab {
    pub start_data: PointerGrabStartData<LunariaState>,
    pub window: Window,
    pub initial_window_location: Point<i32, Logical>,
    /// The button that started the grab; releasing it ends the grab.
    pub button: u32,
}

impl PointerGrab<LunariaState> for MoveSurfaceGrab {
    fn motion(
        &mut self,
        data: &mut LunariaState,
        handle: &mut PointerInnerHandle<'_, LunariaState>,
        _focus: Option<(WlSurface, Point<f64, Logical>)>,
        event: &MotionEvent,
    ) {
        handle.motion(data, None, event);
        if !self.window.alive() {
            handle.unset_grab(self, data, event.serial, event.time, true);
            return;
        }
        let delta = event.location - self.start_data.location;
        let new_location = self.initial_window_location.to_f64() + delta;
        data.space
            .map_element(self.window.clone(), new_location.to_i32_round(), true);
    }

    fn button(
        &mut self,
        data: &mut LunariaState,
        handle: &mut PointerInnerHandle<'_, LunariaState>,
        event: &ButtonEvent,
    ) {
        handle.button(data, event);
        if !handle.current_pressed().contains(&self.button) || !self.window.alive() {
            handle.unset_grab(self, data, event.serial, event.time, true);
        }
    }

    fn unset(&mut self, data: &mut LunariaState) {
        data.wm.grab_window = None;
    }

    forward_pointer_grab!();
}

pub struct ResizeSurfaceGrab {
    start_data: PointerGrabStartData<LunariaState>,
    window: Window,
    edges: ResizeEdge,
    button: u32,
    initial_rect: Rectangle<i32, Logical>,
    last_window_size: Size<i32, Logical>,
}

impl ResizeSurfaceGrab {
    pub fn start(
        start_data: PointerGrabStartData<LunariaState>,
        window: Window,
        edges: ResizeEdge,
        initial_window_rect: Rectangle<i32, Logical>,
        button: u32,
    ) -> Self {
        if let Some(t) = window.toplevel() {
            ResizeSurfaceState::with(t.wl_surface(), |state| {
                *state = ResizeSurfaceState::Resizing {
                    edges,
                    initial_rect: initial_window_rect,
                };
            });
        }
        Self {
            start_data,
            window,
            edges,
            button,
            initial_rect: initial_window_rect,
            last_window_size: initial_window_rect.size,
        }
    }

    fn finish(&mut self, data: &mut LunariaState, handle: &mut PointerInnerHandle<'_, LunariaState>, event: &ButtonEvent) {
        handle.unset_grab(self, data, event.serial, event.time, true);
        let Some(xdg) = self.window.toplevel() else { return };
        xdg.with_pending_state(|state| {
            state.states.unset(xdg_toplevel::State::Resizing);
            state.size = Some(self.last_window_size);
        });
        xdg.send_pending_configure();
        ResizeSurfaceState::with(xdg.wl_surface(), |state| {
            *state = ResizeSurfaceState::WaitingForLastCommit {
                edges: self.edges,
                initial_rect: self.initial_rect,
            };
        });
    }
}

impl PointerGrab<LunariaState> for ResizeSurfaceGrab {
    fn motion(
        &mut self,
        data: &mut LunariaState,
        handle: &mut PointerInnerHandle<'_, LunariaState>,
        _focus: Option<(WlSurface, Point<f64, Logical>)>,
        event: &MotionEvent,
    ) {
        handle.motion(data, None, event);
        let Some(xdg) = self.window.toplevel().filter(|_| self.window.alive()) else {
            handle.unset_grab(self, data, event.serial, event.time, true);
            return;
        };

        let mut delta = event.location - self.start_data.location;
        let mut new_w = self.initial_rect.size.w;
        let mut new_h = self.initial_rect.size.h;
        if self.edges.intersects(ResizeEdge::LEFT | ResizeEdge::RIGHT) {
            if self.edges.intersects(ResizeEdge::LEFT) {
                delta.x = -delta.x;
            }
            new_w = (self.initial_rect.size.w as f64 + delta.x) as i32;
        }
        if self.edges.intersects(ResizeEdge::TOP | ResizeEdge::BOTTOM) {
            if self.edges.intersects(ResizeEdge::TOP) {
                delta.y = -delta.y;
            }
            new_h = (self.initial_rect.size.h as f64 + delta.y) as i32;
        }

        let (min_size, max_size) = compositor::with_states(xdg.wl_surface(), |states| {
            let mut guard = states.cached_state.get::<SurfaceCachedState>();
            let d = guard.current();
            (d.min_size, d.max_size)
        });
        let max_w = if max_size.w == 0 { i32::MAX } else { max_size.w };
        let max_h = if max_size.h == 0 { i32::MAX } else { max_size.h };
        self.last_window_size = Size::from((
            new_w.max(min_size.w.max(1)).min(max_w),
            new_h.max(min_size.h.max(1)).min(max_h),
        ));
        xdg.with_pending_state(|state| {
            state.states.set(xdg_toplevel::State::Resizing);
            state.size = Some(self.last_window_size);
        });
        xdg.send_pending_configure();
    }

    fn button(
        &mut self,
        data: &mut LunariaState,
        handle: &mut PointerInnerHandle<'_, LunariaState>,
        event: &ButtonEvent,
    ) {
        handle.button(data, event);
        if !handle.current_pressed().contains(&self.button) || !self.window.alive() {
            self.finish(data, handle, event);
        }
    }

    fn unset(&mut self, data: &mut LunariaState) {
        data.wm.grab_window = None;
    }

    forward_pointer_grab!();
}

#[derive(Debug, Clone, Copy, Eq, PartialEq, Default)]
enum ResizeSurfaceState {
    #[default]
    Idle,
    Resizing {
        edges: ResizeEdge,
        initial_rect: Rectangle<i32, Logical>,
    },
    WaitingForLastCommit {
        edges: ResizeEdge,
        initial_rect: Rectangle<i32, Logical>,
    },
}

impl ResizeSurfaceState {
    fn with<F, T>(surface: &WlSurface, cb: F) -> T
    where
        F: FnOnce(&mut Self) -> T,
    {
        compositor::with_states(surface, |states| {
            states.data_map.insert_if_missing(RefCell::<Self>::default);
            let state = states.data_map.get::<RefCell<Self>>().unwrap();
            cb(&mut state.borrow_mut())
        })
    }

    fn commit(&mut self) -> Option<(ResizeEdge, Rectangle<i32, Logical>)> {
        match *self {
            Self::Resizing { edges, initial_rect } => Some((edges, initial_rect)),
            Self::WaitingForLastCommit { edges, initial_rect } => {
                *self = Self::Idle;
                Some((edges, initial_rect))
            }
            Self::Idle => None,
        }
    }
}

impl LunariaState {
    /// Keeps a top/left-edge resize anchored at the opposite corner. Call on surface commit.
    pub fn resize_grab_commit(&mut self, surface: &WlSurface) {
        let Some(window) = self.wm.find_by_surface(surface).map(|m| m.window.clone()) else {
            return;
        };
        let Some(t) = window.toplevel() else { return };
        if t.wl_surface() != surface {
            return;
        }
        let Some(mut window_loc) = self.space.element_location(&window) else {
            return;
        };
        let geometry = window.geometry();
        let new_loc: Point<Option<i32>, Logical> = ResizeSurfaceState::with(surface, |state| {
            state
                .commit()
                .and_then(|(edges, initial_rect)| {
                    edges.intersects(ResizeEdge::TOP_LEFT).then(|| {
                        let x = edges
                            .intersects(ResizeEdge::LEFT)
                            .then_some(initial_rect.loc.x + (initial_rect.size.w - geometry.size.w));
                        let y = edges
                            .intersects(ResizeEdge::TOP)
                            .then_some(initial_rect.loc.y + (initial_rect.size.h - geometry.size.h));
                        (x, y).into()
                    })
                })
                .unwrap_or_default()
        });
        if let Some(x) = new_loc.x {
            window_loc.x = x;
        }
        if let Some(y) = new_loc.y {
            window_loc.y = y;
        }
        if new_loc.x.is_some() || new_loc.y.is_some() {
            self.space.map_element(window, window_loc, false);
        }
    }

    /// Starts an interactive move. `button` is the button that is held down.
    pub fn start_move(
        &mut self,
        id: WindowId,
        start_data: PointerGrabStartData<LunariaState>,
        serial: Serial,
        button: u32,
    ) {
        let Some(m) = self.wm.get(id) else { return };
        if !m.placed || m.maximized || m.fullscreen {
            return;
        }
        let window = m.window.clone();
        let Some(initial_window_location) = self.space.element_location(&window) else {
            return;
        };
        let Some(pointer) = self.seat.get_pointer() else { return };
        self.focus_window(&window);
        self.wm.grab_window = Some(id);
        pointer.set_grab(
            self,
            MoveSurfaceGrab {
                start_data,
                window,
                initial_window_location,
                button,
            },
            serial,
            smithay::input::pointer::Focus::Clear,
        );
    }

    pub fn start_resize(
        &mut self,
        id: WindowId,
        start_data: PointerGrabStartData<LunariaState>,
        serial: Serial,
        edges: ResizeEdge,
        button: u32,
    ) {
        let Some(m) = self.wm.get(id) else { return };
        if !m.placed || m.maximized || m.fullscreen || edges.is_empty() {
            return;
        }
        let window = m.window.clone();
        let Some(loc) = self.space.element_location(&window) else {
            return;
        };
        let Some(pointer) = self.seat.get_pointer() else { return };
        let Some(toplevel) = window.toplevel() else { return };
        toplevel.with_pending_state(|s| {
            s.states.set(xdg_toplevel::State::Resizing);
        });
        toplevel.send_pending_configure();
        let rect = Rectangle::new(loc, window.geometry().size);
        self.focus_window(&window);
        self.wm.grab_window = Some(id);
        pointer.set_grab(
            self,
            ResizeSurfaceGrab::start(start_data, window, edges, rect, button),
            serial,
            smithay::input::pointer::Focus::Clear,
        );
    }
}

/// Which edges a resize started at `pos` inside `rect` should move (quadrant based).
pub fn edges_for_point(rect: Rectangle<i32, Logical>, pos: Point<f64, Logical>) -> ResizeEdge {
    let mut edges = ResizeEdge::empty();
    let cx = rect.loc.x as f64 + rect.size.w as f64 / 2.0;
    let cy = rect.loc.y as f64 + rect.size.h as f64 / 2.0;
    edges |= if pos.x < cx { ResizeEdge::LEFT } else { ResizeEdge::RIGHT };
    edges |= if pos.y < cy { ResizeEdge::TOP } else { ResizeEdge::BOTTOM };
    edges
}

pub fn is_drag_button(button: u32) -> bool {
    button == BTN_LEFT || button == BTN_RIGHT
}

pub const BUTTON_LEFT: u32 = BTN_LEFT;

