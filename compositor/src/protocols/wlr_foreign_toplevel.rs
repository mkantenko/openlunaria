//! Toplevel announcement for the shell: `zwlr_foreign_toplevel_management_v1` (version 3, what
//! Quickshell's `ToplevelManager` binds) and `ext-foreign-toplevel-list-v1`.
//!
//! The window table in [`crate::wm::Wm`] stays the single source of truth. After every turn of the
//! event loop [`LunariaState::refresh_foreign_toplevels`] snapshots it, diffs the snapshot against
//! what clients were last told and sends only the changes.

use smithay::{
    desktop::{WindowSurfaceType, layer_map_for_output},
    output::Output,
    reexports::{
        wayland_protocols_wlr::foreign_toplevel::v1::server::{
            zwlr_foreign_toplevel_handle_v1::{self, ZwlrForeignToplevelHandleV1},
            zwlr_foreign_toplevel_manager_v1::{self, ZwlrForeignToplevelManagerV1},
        },
        wayland_server::{
            Client, DataInit, DisplayHandle, New, Resource, backend::{ClientId, GlobalId},
            protocol::wl_surface::WlSurface,
        },
    },
    utils::{Logical, Point, Rectangle},
    wayland::{
        Dispatch2, GlobalDispatch2,
        foreign_toplevel_list::{ForeignToplevelListHandler, ForeignToplevelListState},
    },
};

use crate::{state::LunariaState, wm::WindowId};

const VERSION: u32 = 3;

/// What clients are told about one window.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Snapshot {
    pub id: WindowId,
    pub title: String,
    pub app_id: String,
    pub activated: bool,
    pub minimized: bool,
    pub maximized: bool,
    pub fullscreen: bool,
    pub parent: Option<WindowId>,
}

struct Entry {
    handles: Vec<ZwlrForeignToplevelHandleV1>,
    last: Snapshot,
}

pub struct WlrForeignToplevelState {
    _global: GlobalId,
    managers: Vec<ZwlrForeignToplevelManagerV1>,
    entries: Vec<Entry>,
}

pub struct ManagerGlobal;
pub struct ManagerData;
pub struct HandleData {
    pub id: WindowId,
}

impl WlrForeignToplevelState {
    pub fn new(display: &DisplayHandle) -> Self {
        Self {
            _global: display.create_global::<LunariaState, ZwlrForeignToplevelManagerV1, _>(VERSION, ManagerGlobal),
            managers: Vec::new(),
            entries: Vec::new(),
        }
    }

    /// Brings every bound manager in line with `snaps` (all windows currently announced).
    fn sync(&mut self, dh: &DisplayHandle, snaps: &[Snapshot], outputs: &[Output]) {
        self.managers.retain(|m| m.is_alive());

        self.entries.retain(|e| {
            let keep = snaps.iter().any(|s| s.id == e.last.id);
            if !keep {
                for h in &e.handles {
                    if h.is_alive() {
                        h.closed();
                    }
                }
            }
            keep
        });

        // New windows first, so that parents exist before any `parent` event refers to them.
        for snap in snaps {
            if self.entries.iter().any(|e| e.last.id == snap.id) {
                continue;
            }
            let mut handles = Vec::new();
            for manager in &self.managers {
                if let Some(h) = new_handle(dh, manager, snap.id) {
                    send_full(&h, snap, outputs, &[]);
                    handles.push(h);
                }
            }
            self.entries.push(Entry { handles, last: Snapshot { parent: None, ..snap.clone() } });
        }

        let parent_handles: Vec<(WindowId, Vec<ZwlrForeignToplevelHandleV1>)> =
            self.entries.iter().map(|e| (e.last.id, e.handles.clone())).collect();
        for snap in snaps {
            let Some(entry) = self.entries.iter_mut().find(|e| e.last.id == snap.id) else { continue };
            entry.handles.retain(|h| h.is_alive());
            if entry.last == *snap {
                continue;
            }
            let last = entry.last.clone();
            for h in &entry.handles {
                if last.title != snap.title {
                    h.title(snap.title.clone());
                }
                if last.app_id != snap.app_id {
                    h.app_id(snap.app_id.clone());
                }
                if state_changed(&last, snap) {
                    h.state(state_bytes(snap));
                }
                if last.parent != snap.parent && h.version() >= 3 {
                    send_parent(h, snap.parent, &parent_handles);
                }
                h.done();
            }
            entry.last = snap.clone();
        }
    }
}

fn new_handle(dh: &DisplayHandle, manager: &ZwlrForeignToplevelManagerV1, id: WindowId) -> Option<ZwlrForeignToplevelHandleV1> {
    let client = dh.get_client(manager.id()).ok()?;
    let handle = client
        .create_resource::<ZwlrForeignToplevelHandleV1, _, LunariaState>(dh, manager.version(), HandleData { id })
        .ok()?;
    manager.toplevel(&handle);
    Some(handle)
}

/// Sends the complete state of a window to a freshly created handle.
fn send_full(
    handle: &ZwlrForeignToplevelHandleV1,
    snap: &Snapshot,
    outputs: &[Output],
    parents: &[(WindowId, Vec<ZwlrForeignToplevelHandleV1>)],
) {
    handle.title(snap.title.clone());
    handle.app_id(snap.app_id.clone());
    if let Ok(client) = handle.client().ok_or(()) {
        for output in outputs {
            for wl_output in output.client_outputs(&client) {
                handle.output_enter(&wl_output);
            }
        }
    }
    handle.state(state_bytes(snap));
    if handle.version() >= 3 && snap.parent.is_some() {
        send_parent(handle, snap.parent, parents);
    }
    handle.done();
}

fn send_parent(
    handle: &ZwlrForeignToplevelHandleV1,
    parent: Option<WindowId>,
    parents: &[(WindowId, Vec<ZwlrForeignToplevelHandleV1>)],
) {
    let parent_handle = parent.and_then(|p| {
        parents
            .iter()
            .find(|(id, _)| *id == p)
            .and_then(|(_, hs)| hs.iter().find(|h| h.id().same_client_as(&handle.id())))
    });
    handle.parent(parent_handle);
}

fn state_changed(a: &Snapshot, b: &Snapshot) -> bool {
    (a.activated, a.minimized, a.maximized, a.fullscreen) != (b.activated, b.minimized, b.maximized, b.fullscreen)
}

fn state_bytes(snap: &Snapshot) -> Vec<u8> {
    use zwlr_foreign_toplevel_handle_v1::State;
    [
        (snap.maximized, State::Maximized),
        (snap.minimized, State::Minimized),
        (snap.activated, State::Activated),
        (snap.fullscreen, State::Fullscreen),
    ]
    .into_iter()
    .filter(|(on, _)| *on)
    .flat_map(|(_, s)| (s as u32).to_ne_bytes())
    .collect()
}

impl GlobalDispatch2<ZwlrForeignToplevelManagerV1, LunariaState> for ManagerGlobal {
    fn bind(
        &self,
        state: &mut LunariaState,
        dh: &DisplayHandle,
        _client: &Client,
        resource: New<ZwlrForeignToplevelManagerV1>,
        data_init: &mut DataInit<'_, LunariaState>,
    ) {
        let manager = data_init.init(resource, ManagerData);
        let outputs: Vec<Output> = state.space.outputs().cloned().collect();
        let ft = &mut state.wlr_toplevels;
        for entry in &mut ft.entries {
            if let Some(h) = new_handle(dh, &manager, entry.last.id) {
                entry.handles.push(h);
            }
        }
        // Handles exist for every window now, so parents can be resolved.
        let parents: Vec<(WindowId, Vec<ZwlrForeignToplevelHandleV1>)> =
            ft.entries.iter().map(|e| (e.last.id, e.handles.clone())).collect();
        for entry in &ft.entries {
            if let Some(h) = entry.handles.iter().find(|h| h.id().same_client_as(&manager.id())) {
                send_full(h, &entry.last, &outputs, &parents);
            }
        }
        ft.managers.push(manager);
    }
}

impl Dispatch2<ZwlrForeignToplevelManagerV1, LunariaState> for ManagerData {
    fn request(
        &self,
        state: &mut LunariaState,
        _client: &Client,
        manager: &ZwlrForeignToplevelManagerV1,
        request: zwlr_foreign_toplevel_manager_v1::Request,
        _dh: &DisplayHandle,
        _data_init: &mut DataInit<'_, LunariaState>,
    ) {
        if let zwlr_foreign_toplevel_manager_v1::Request::Stop = request {
            state.wlr_toplevels.managers.retain(|m| m != manager);
            manager.finished();
        }
    }

    fn destroyed(&self, state: &mut LunariaState, _client: ClientId, manager: &ZwlrForeignToplevelManagerV1) {
        state.wlr_toplevels.managers.retain(|m| m != manager);
    }
}

impl Dispatch2<ZwlrForeignToplevelHandleV1, LunariaState> for HandleData {
    fn request(
        &self,
        state: &mut LunariaState,
        _client: &Client,
        handle: &ZwlrForeignToplevelHandleV1,
        request: zwlr_foreign_toplevel_handle_v1::Request,
        _dh: &DisplayHandle,
        _data_init: &mut DataInit<'_, LunariaState>,
    ) {
        use zwlr_foreign_toplevel_handle_v1::Request as R;
        let id = self.id;
        match request {
            R::SetMaximized => state.set_maximized(id, true),
            R::UnsetMaximized => state.set_maximized(id, false),
            R::SetMinimized => state.minimize_window(id),
            R::UnsetMinimized => state.restore_window(id),
            R::Activate { .. } => state.activate_window(id),
            R::Close => state.close_window(id),
            R::SetFullscreen { .. } => state.set_fullscreen(id, true),
            R::UnsetFullscreen => state.set_fullscreen(id, false),
            R::SetRectangle { surface, x, y, width, height } => {
                if width < 0 || height < 0 {
                    handle.post_error(
                        zwlr_foreign_toplevel_handle_v1::Error::InvalidRectangle,
                        "rectangle size must not be negative",
                    );
                    return;
                }
                // Stored in global coordinates: the minimize animation targets it directly.
                let origin = state.surface_origin(&surface);
                if let (Some(origin), Some(m)) = (origin, state.wm.get_mut(id)) {
                    m.minimize_rect = Some(Rectangle::new(origin + Point::from((x, y)), (width, height).into()));
                }
            }
            R::Destroy => {}
            _ => {}
        }
    }

    fn destroyed(&self, state: &mut LunariaState, _client: ClientId, handle: &ZwlrForeignToplevelHandleV1) {
        for e in &mut state.wlr_toplevels.entries {
            e.handles.retain(|h| h != handle);
        }
    }
}

impl ForeignToplevelListHandler for LunariaState {
    fn foreign_toplevel_list_state(&mut self) -> &mut ForeignToplevelListState {
        &mut self.ext_toplevel_list
    }
}

impl LunariaState {
    /// Origin, in global coordinates, of a layer surface or toplevel (the base of `set_rectangle`).
    fn surface_origin(&self, surface: &WlSurface) -> Option<Point<i32, Logical>> {
        for output in self.space.outputs() {
            let map = layer_map_for_output(output);
            if let Some(layer) = map.layer_for_surface(surface, WindowSurfaceType::TOPLEVEL) {
                let out_loc = self.space.output_geometry(output)?.loc;
                return Some(map.layer_geometry(layer)?.loc + out_loc);
            }
        }
        let window = self.window_for_surface(surface)?;
        self.space.element_location(window)
    }

    /// Announces new windows, forwards title / state changes and retires closed windows to both
    /// foreign-toplevel protocols. Cheap enough to run on every loop turn.
    pub fn refresh_foreign_toplevels(&mut self) {
        let snaps: Vec<Snapshot> = self
            .wm
            .windows
            .iter()
            .filter(|m| m.placed)
            .filter_map(|m| {
                let surface = m.window.toplevel()?.wl_surface().clone();
                let parent = m
                    .window
                    .toplevel()
                    .and_then(|t| t.parent())
                    .and_then(|p| self.wm.find_by_surface(&p))
                    .map(|p| p.id);
                Some(Snapshot {
                    id: m.id,
                    title: Self::title_of(&surface).unwrap_or_default(),
                    app_id: Self::app_id_of(&surface).unwrap_or_default(),
                    activated: self.wm.focused == Some(m.id) && !m.minimized,
                    minimized: m.minimized,
                    maximized: m.maximized,
                    fullscreen: m.fullscreen,
                    parent,
                })
            })
            .collect();

        // ext-foreign-toplevel-list
        self.ext_handles.retain(|id, handle| {
            let keep = snaps.iter().any(|s| s.id == *id);
            if !keep {
                self.ext_toplevel_list.remove_toplevel(handle);
            }
            keep
        });
        for snap in &snaps {
            match self.ext_handles.get(&snap.id) {
                Some(handle) => {
                    let mut changed = false;
                    if handle.title() != snap.title {
                        handle.send_title(&snap.title);
                        changed = true;
                    }
                    if handle.app_id() != snap.app_id {
                        handle.send_app_id(&snap.app_id);
                        changed = true;
                    }
                    if changed {
                        handle.send_done();
                    }
                }
                None => {
                    let handle = self
                        .ext_toplevel_list
                        .new_toplevel::<LunariaState>(snap.title.clone(), snap.app_id.clone());
                    self.ext_handles.insert(snap.id, handle);
                }
            }
        }
        self.ext_toplevel_list.cleanup_closed_handles();

        let outputs: Vec<Output> = self.space.outputs().cloned().collect();
        let dh = self.display_handle.clone();
        self.wlr_toplevels.sync(&dh, &snaps, &outputs);
    }
}
