//! Floating window management: window table, focus, maximize / fullscreen / minimize.

pub mod animations;
pub mod grabs;
pub mod placement;

use smithay::{
    backend::input::InputTime,
    desktop::Window,
    reexports::{
        wayland_protocols::xdg::shell::server::xdg_toplevel,
        wayland_server::protocol::wl_surface::WlSurface,
    },
    utils::{Logical, Point, Rectangle, SERIAL_COUNTER},
    wayland::{compositor::get_parent, shell::xdg::ToplevelSurface},
};

use crate::state::LunariaState;

pub type WindowId = u64;

pub struct Managed {
    pub id: WindowId,
    pub window: Window,
    /// Mapped into the space at least once (first buffer committed).
    pub placed: bool,
    pub minimized: bool,
    pub maximized: bool,
    pub fullscreen: bool,
    /// Geometry (global coordinates) to return to on unmaximize / unfullscreen.
    pub restore: Option<Rectangle<i32, Logical>>,
    /// Position to come back to when un-minimizing.
    pub minimized_loc: Option<Point<i32, Logical>>,
    /// Where the shell's taskbar icon for this window is (global coordinates), from
    /// `zwlr_foreign_toplevel_handle_v1.set_rectangle`; the minimize animation aims at it.
    pub minimize_rect: Option<Rectangle<i32, Logical>>,
    /// Counts commits of the window's surface tree; window capture uses it to wait for new content.
    pub commit_seq: u64,
    /// Running open / restore / maximize animation.
    pub anim: Option<animations::WinAnim>,
    pub deco: crate::render::Deco,
}

#[derive(Default)]
pub struct Wm {
    pub windows: Vec<Managed>,
    next_id: WindowId,
    /// Most recently focused first.
    pub mru: Vec<WindowId>,
    pub focused: Option<WindowId>,
    /// Window currently being moved / resized by a pointer grab.
    pub grab_window: Option<WindowId>,
    /// Pictures of closed / minimized windows fading away.
    pub ghosts: Vec<animations::Ghost>,
    /// Titlebar button under the pointer.
    pub ssd_hover: Option<(WindowId, crate::render::ssd::Button)>,
    /// Last titlebar click, for double-click maximize.
    pub last_title_click: Option<(WindowId, std::time::Instant)>,
}

impl Wm {
    pub fn add(&mut self, window: Window) -> WindowId {
        self.next_id += 1;
        let id = self.next_id;
        self.windows.push(Managed {
            id,
            window,
            placed: false,
            minimized: false,
            maximized: false,
            fullscreen: false,
            restore: None,
            minimized_loc: None,
            minimize_rect: None,
            commit_seq: 0,
            anim: None,
            deco: Default::default(),
        });
        id
    }

    pub fn get(&self, id: WindowId) -> Option<&Managed> {
        self.windows.iter().find(|m| m.id == id)
    }

    pub fn get_mut(&mut self, id: WindowId) -> Option<&mut Managed> {
        self.windows.iter_mut().find(|m| m.id == id)
    }

    pub fn find_by_surface(&self, surface: &WlSurface) -> Option<&Managed> {
        let root = root_surface(surface);
        self.windows
            .iter()
            .find(|m| m.window.toplevel().is_some_and(|t| t.wl_surface() == &root))
    }

    pub fn id_of(&self, window: &Window) -> Option<WindowId> {
        self.windows.iter().find(|m| &m.window == window).map(|m| m.id)
    }

    pub fn placed_count(&self) -> usize {
        self.windows.iter().filter(|m| m.placed && !m.minimized).count()
    }
}

pub fn root_surface(surface: &WlSurface) -> WlSurface {
    let mut root = surface.clone();
    while let Some(parent) = get_parent(&root) {
        root = parent;
    }
    root
}

impl LunariaState {
    fn toplevel_of(&self, id: WindowId) -> Option<ToplevelSurface> {
        self.wm.get(id)?.window.toplevel().cloned()
    }

    /// First placed, visible window in focus-history order (excluding `except`).
    fn next_focus_candidate(&self, except: Option<WindowId>) -> Option<WindowId> {
        self.wm
            .mru
            .iter()
            .copied()
            .filter(|id| Some(*id) != except)
            .find(|id| self.wm.get(*id).is_some_and(|m| m.placed && !m.minimized))
    }

    /// Called on every commit of a toplevel's root surface: places it once it has content.
    pub fn place_if_ready(&mut self, id: WindowId) {
        let Some(m) = self.wm.get(id) else { return };
        if m.placed || m.minimized {
            return;
        }
        let window = m.window.clone();
        let size = window.geometry().size;
        if size.w <= 0 || size.h <= 0 {
            return;
        }
        let (maximized, fullscreen) = (m.maximized, m.fullscreen);
        let usable = self.content_area(id);
        let loc = if fullscreen {
            self.output_rect().loc
        } else if maximized {
            usable.loc
        } else {
            let parent_geo = window
                .toplevel()
                .and_then(|t| t.parent())
                .and_then(|p| self.window_for_surface(&p).cloned())
                .and_then(|w| self.space.element_geometry(&w));
            match parent_geo {
                Some(pg) => placement::place_new_window(pg, size, 0),
                None => placement::place_new_window(usable, size, self.wm.placed_count()),
            }
        };
        let loc = if maximized || fullscreen { loc } else { clamp_into(loc, size, usable) };
        self.space.map_element(window.clone(), loc, false);
        if let Some(m) = self.wm.get_mut(id) {
            m.placed = true;
        }
        self.start_window_anim(id, animations::Kind::Open, self.config.decoration.open_ms);
        self.focus_window(&window);
    }

    /// Where a window's content may live: the usable area minus the titlebar a server-side
    /// frame needs above it.
    pub fn content_area(&self, id: WindowId) -> Rectangle<i32, Logical> {
        let usable = self.usable_area();
        let top = self.deco_top(id);
        Rectangle::new(
            (usable.loc.x, usable.loc.y + top).into(),
            (usable.size.w, (usable.size.h - top).max(1)).into(),
        )
    }

    /// Raises and focuses `window` (it must be mapped).
    pub fn focus_window(&mut self, window: &Window) {
        let Some(id) = self.wm.id_of(window) else { return };
        let Some(surface) = window.toplevel().map(|t| t.wl_surface().clone()) else {
            return;
        };
        self.space.raise_element(window, true);
        // Transient children stay above their parent.
        let children: Vec<Window> = self
            .wm
            .windows
            .iter()
            .filter(|m| m.placed && !m.minimized)
            .filter(|m| m.window.toplevel().and_then(|t| t.parent()).as_ref() == Some(&surface))
            .map(|m| m.window.clone())
            .collect();
        for child in &children {
            self.space.raise_element(child, false);
        }
        self.wm.mru.retain(|i| *i != id);
        self.wm.mru.insert(0, id);
        self.wm.focused = Some(id);

        for m in &self.wm.windows {
            if m.window.set_activated(m.id == id)
                && let Some(t) = m.window.toplevel()
            {
                t.send_pending_configure();
            }
        }
        let serial = SERIAL_COUNTER.next_serial();
        if !self.keyboard_taken()
            && let Some(kb) = self.seat.get_keyboard()
        {
            kb.set_focus(self, Some(surface.clone()), serial);
        }
        if let Some(app) = Self::app_id_of(&surface) {
            let idx = self.layouts.per_app.index_for(&app);
            self.apply_layout(idx);
        }
    }

    pub fn clear_focus(&mut self) {
        self.wm.focused = None;
        for m in &self.wm.windows {
            if m.window.set_activated(false)
                && let Some(t) = m.window.toplevel()
            {
                t.send_pending_configure();
            }
        }
        let serial = SERIAL_COUNTER.next_serial();
        if !self.keyboard_taken()
            && let Some(kb) = self.seat.get_keyboard()
        {
            kb.set_focus(self, Option::<WlSurface>::None, serial);
        }
    }

    /// True while the session lock or an exclusive layer surface owns keyboard focus.
    fn keyboard_taken(&self) -> bool {
        self.session_locked || self.exclusive_layer_surface().is_some()
    }

    /// Gives keyboard focus back to the focused window after a layer surface or the lock let go.
    pub fn restore_window_focus(&mut self) {
        let window = self
            .wm
            .focused
            .and_then(|id| self.wm.get(id))
            .filter(|m| m.placed && !m.minimized)
            .map(|m| m.window.clone());
        match window {
            Some(w) => self.focus_window(&w),
            None => self.clear_focus(),
        }
    }

    /// Focus the window with `id`, restoring it first if minimized.
    pub fn activate_window(&mut self, id: WindowId) {
        let Some(m) = self.wm.get(id) else { return };
        if m.minimized {
            self.restore_window(id);
            return;
        }
        let window = m.window.clone();
        if m.placed {
            self.focus_window(&window);
        }
    }

    pub fn focus_next_after_removal(&mut self, removed: WindowId) {
        match self.next_focus_candidate(Some(removed)) {
            Some(next) => {
                if let Some(w) = self.wm.get(next).map(|m| m.window.clone()) {
                    self.focus_window(&w);
                }
            }
            None => self.clear_focus(),
        }
    }

    pub fn window_destroyed(&mut self, surface: &WlSurface) {
        let Some(id) = self.wm.find_by_surface(surface).map(|m| m.id) else {
            return;
        };
        if self.wm.grab_window == Some(id)
            && let Some(ptr) = self.seat.get_pointer()
        {
            ptr.unset_grab(self, SERIAL_COUNTER.next_serial(), InputTime::now());
        }
        let was_focused = self.wm.focused == Some(id);
        if self.wm.get(id).is_some_and(|m| m.placed && !m.minimized)
            && smithay::utils::IsAlive::alive(surface)
        {
            if let Some(from) = self.frame_f64(id) {
                let c = (from.loc.x + from.size.w / 2.0, from.loc.y + from.size.h / 2.0);
                let to = Rectangle::new(
                    (c.0 - from.size.w * 0.45, c.1 - from.size.h * 0.45).into(),
                    (from.size.w * 0.9, from.size.h * 0.9).into(),
                );
                self.add_ghost(id, to, 0.0, self.config.decoration.close_ms);
            }
        }
        if let Some(m) = self.wm.get(id) {
            let window = m.window.clone();
            self.space.unmap_elem(&window);
        }
        self.wm.windows.retain(|m| m.id != id);
        self.wm.mru.retain(|i| *i != id);
        if was_focused {
            self.wm.focused = None;
            self.focus_next_after_removal(id);
        }
    }

    pub fn close_window(&mut self, id: WindowId) {
        if let Some(t) = self.toplevel_of(id) {
            t.send_close();
        }
    }

    pub fn minimize_window(&mut self, id: WindowId) {
        let Some(m) = self.wm.get(id) else { return };
        if m.minimized {
            return;
        }
        let window = m.window.clone();
        let loc = self.space.element_location(&window);
        if m.placed {
            let target = self.minimize_target(id);
            self.add_ghost(id, target, 0.0, self.config.decoration.minimize_ms);
        }
        if let Some(m) = self.wm.get_mut(id) {
            m.minimized = true;
            m.minimized_loc = loc;
            m.anim = None;
        }
        self.space.unmap_elem(&window);
        if self.wm.focused == Some(id) {
            self.wm.focused = None;
            self.focus_next_after_removal(id);
        }
    }

    pub fn restore_window(&mut self, id: WindowId) {
        let Some(m) = self.wm.get(id) else { return };
        if !m.minimized {
            return;
        }
        let window = m.window.clone();
        let loc = m.minimized_loc.unwrap_or_else(|| self.usable_area().loc);
        if let Some(m) = self.wm.get_mut(id) {
            m.minimized = false;
        }
        self.space.map_element(window.clone(), loc, false);
        let from = self.minimize_target(id);
        self.start_window_anim(id, animations::Kind::Restore { from }, self.config.decoration.minimize_ms);
        self.focus_window(&window);
    }

    pub fn toggle_maximize(&mut self, id: WindowId) {
        let maximized = self.wm.get(id).is_some_and(|m| m.maximized);
        if maximized {
            self.set_maximized(id, false);
        } else {
            self.set_maximized(id, true);
        }
    }

    pub fn set_maximized(&mut self, id: WindowId, on: bool) {
        let Some(m) = self.wm.get(id) else { return };
        if m.maximized == on || m.fullscreen {
            if let Some(t) = self.toplevel_of(id) {
                // Always answer the request with a configure.
                t.send_pending_configure();
            }
            return;
        }
        let window = m.window.clone();
        let placed = m.placed;
        let Some(toplevel) = self.toplevel_of(id) else { return };
        let usable = self.content_area(id);
        let from = placed.then(|| self.frame_f64(id)).flatten();
        if on {
            let current = placed
                .then(|| self.space.element_geometry(&window))
                .flatten();
            if let Some(m) = self.wm.get_mut(id) {
                m.maximized = true;
                m.restore = current.or(m.restore);
            }
            toplevel.with_pending_state(|s| {
                s.states.set(xdg_toplevel::State::Maximized);
                s.size = Some(usable.size);
            });
            if placed {
                self.space.map_element(window, usable.loc, false);
            }
        } else {
            let restore = self.wm.get_mut(id).and_then(|m| {
                m.maximized = false;
                m.restore.take()
            });
            toplevel.with_pending_state(|s| {
                s.states.unset(xdg_toplevel::State::Maximized);
                s.size = restore.map(|r| r.size);
            });
            if let (true, Some(r)) = (placed, restore) {
                self.space.map_element(window, r.loc, false);
            }
        }
        if toplevel.is_initial_configure_sent() {
            toplevel.send_pending_configure();
        }
        if let Some(from) = from {
            self.start_window_anim(id, animations::Kind::Tween { from }, self.config.decoration.maximize_ms);
        }
    }

    pub fn set_fullscreen(&mut self, id: WindowId, on: bool) {
        let Some(m) = self.wm.get(id) else { return };
        if m.fullscreen == on {
            if let Some(t) = self.toplevel_of(id) {
                t.send_pending_configure();
            }
            return;
        }
        let window = m.window.clone();
        let placed = m.placed;
        let was_maximized = m.maximized;
        let Some(toplevel) = self.toplevel_of(id) else { return };
        let out = self.output_rect();
        let from = placed.then(|| self.frame_f64(id)).flatten();
        if on {
            let current = placed
                .then(|| self.space.element_geometry(&window))
                .flatten();
            if let Some(m) = self.wm.get_mut(id) {
                m.fullscreen = true;
                if !was_maximized {
                    m.restore = current.or(m.restore);
                }
            }
            toplevel.with_pending_state(|s| {
                s.states.set(xdg_toplevel::State::Fullscreen);
                s.size = Some(out.size);
            });
            if placed {
                self.space.map_element(window.clone(), out.loc, true);
                self.focus_window(&window);
            }
        } else {
            if let Some(m) = self.wm.get_mut(id) {
                m.fullscreen = false;
            }
            let usable = self.content_area(id);
            let restore = self.wm.get_mut(id).and_then(|m| {
                m.fullscreen = false;
                if m.maximized { None } else { m.restore.take() }
            });
            toplevel.with_pending_state(|s| {
                s.states.unset(xdg_toplevel::State::Fullscreen);
                s.size = if was_maximized { Some(usable.size) } else { restore.map(|r| r.size) };
            });
            if placed {
                let loc = if was_maximized { Some(usable.loc) } else { restore.map(|r| r.loc) };
                if let Some(loc) = loc {
                    self.space.map_element(window, loc, false);
                }
            }
        }
        if toplevel.is_initial_configure_sent() {
            toplevel.send_pending_configure();
        }
        if let Some(from) = from {
            self.start_window_anim(id, animations::Kind::Tween { from }, self.config.decoration.maximize_ms);
        }
    }

    /// Re-applies maximized / fullscreen geometry and pulls stray windows back on screen.
    /// Called when the output size or the layer-shell exclusive zones change.
    pub fn output_changed(&mut self) {
        let out = self.output_rect();
        let ids: Vec<WindowId> = self.wm.windows.iter().map(|m| m.id).collect();
        for id in ids {
            let usable = self.content_area(id);
            let Some(m) = self.wm.get(id) else { continue };
            let (window, maximized, fullscreen, placed) =
                (m.window.clone(), m.maximized, m.fullscreen, m.placed);
            let Some(toplevel) = window.toplevel().cloned() else { continue };
            if fullscreen || maximized {
                let rect = if fullscreen { out } else { usable };
                toplevel.with_pending_state(|s| s.size = Some(rect.size));
                if placed {
                    self.space.map_element(window, rect.loc, false);
                }
                if toplevel.is_initial_configure_sent() {
                    toplevel.send_pending_configure();
                }
            } else if placed
                && let Some(geo) = self.space.element_geometry(&window)
            {
                let loc = clamp_into(geo.loc, geo.size, out);
                if loc != geo.loc {
                    self.space.map_element(window, loc, false);
                }
            }
        }
        self.rearranged_lock_and_outputs();
    }

    fn rearranged_lock_and_outputs(&mut self) {
        self.reconfigure_lock_surfaces();
        self.refresh_output_management();
    }

    pub fn focused_toplevel(&self) -> Option<WindowId> {
        // A layer surface or the lock screen holding the keyboard means the window behind it
        // must not receive Alt+F4 and friends.
        if self.keyboard_taken() {
            return None;
        }
        self.wm.focused.filter(|id| self.wm.get(*id).is_some())
    }
}

/// Keeps a window inside `area`; a window larger than the area keeps its top-left corner there.
pub fn clamp_into(
    loc: Point<i32, Logical>,
    size: smithay::utils::Size<i32, Logical>,
    area: Rectangle<i32, Logical>,
) -> Point<i32, Logical> {
    let max_x = area.loc.x + area.size.w - size.w;
    let max_y = area.loc.y + area.size.h - size.h;
    (loc.x.min(max_x).max(area.loc.x), loc.y.min(max_y).max(area.loc.y)).into()
}
