//! `hyprland_toplevel_export_v1`: the only way Quickshell 0.2.1 can capture a single window.
//!
//! Only `capture_toplevel_with_wlr_toplevel_handle` is served; the raw-address variant refers to
//! Hyprland's own window addresses and always fails. A copy that does not ask to ignore damage
//! waits until the window has committed again, so live previews do not spin the renderer.

use std::{
    collections::HashMap,
    sync::{Arc, Mutex},
    time::Duration,
};

use smithay::{
    backend::allocator::Fourcc,
    reexports::{
        wayland_server::{
            Client, DataInit, DisplayHandle, New, Resource,
            backend::{ClientId, GlobalId},
            protocol::{wl_buffer::WlBuffer, wl_shm},
        },
    },
    utils::{Physical, Size},
    wayland::{Dispatch2, GlobalDispatch2},
};

use self::generated::server::{
    hyprland_toplevel_export_frame_v1::{self, HyprlandToplevelExportFrameV1},
    hyprland_toplevel_export_manager_v1::{self, HyprlandToplevelExportManagerV1},
};
use super::wlr_foreign_toplevel::HandleData;
use crate::{state::LunariaState, wm::WindowId};

#[allow(
    dead_code,
    non_camel_case_types,
    unused_unsafe,
    unused_variables,
    non_upper_case_globals,
    non_snake_case,
    unused_imports,
    clippy::all
)]
mod generated {
    pub mod server {
        use smithay::reexports::wayland_protocols_wlr::foreign_toplevel::v1::server::*;
        use wayland_server;
        use wayland_server::backend as wayland_backend;
        use wayland_server::protocol::*;

        pub mod __interfaces {
            use smithay::reexports::wayland_protocols_wlr::foreign_toplevel::v1::server::__interfaces::*;
            use wayland_server::backend as wayland_backend;
            use wayland_server::protocol::__interfaces::*;
            wayland_scanner::generate_interfaces!("protocols/hyprland-toplevel-export-v1.xml");
        }
        use self::__interfaces::*;

        wayland_scanner::generate_server_code!("protocols/hyprland-toplevel-export-v1.xml");
    }
}

const VERSION: u32 = 2;
const SHM_FORMAT: wl_shm::Format = wl_shm::Format::Argb8888;

/// Commit counter of each window as of its last delivered copy, shared by one manager's frames.
type Delivered = Arc<Mutex<HashMap<WindowId, u64>>>;

pub struct ToplevelExportState {
    _global: GlobalId,
    pending: Vec<PendingCopy>,
}

struct PendingCopy {
    frame: HyprlandToplevelExportFrameV1,
    window: WindowId,
    buffer: WlBuffer,
    size: Size<i32, Physical>,
    delivered: Delivered,
}

pub struct ManagerGlobal;
pub struct ManagerData {
    delivered: Delivered,
}
pub struct FrameData {
    window: Option<WindowId>,
    /// Buffer size announced in the frame's `buffer` events.
    size: Mutex<Size<i32, Physical>>,
    delivered: Delivered,
    used: Mutex<bool>,
}

impl ToplevelExportState {
    pub fn new(display: &DisplayHandle) -> Self {
        Self {
            _global: display.create_global::<LunariaState, HyprlandToplevelExportManagerV1, _>(VERSION, ManagerGlobal),
            pending: Vec::new(),
        }
    }
}

impl GlobalDispatch2<HyprlandToplevelExportManagerV1, LunariaState> for ManagerGlobal {
    fn bind(
        &self,
        _state: &mut LunariaState,
        _dh: &DisplayHandle,
        _client: &Client,
        resource: New<HyprlandToplevelExportManagerV1>,
        data_init: &mut DataInit<'_, LunariaState>,
    ) {
        data_init.init(resource, ManagerData { delivered: Delivered::default() });
    }
}

impl Dispatch2<HyprlandToplevelExportManagerV1, LunariaState> for ManagerData {
    fn request(
        &self,
        state: &mut LunariaState,
        _client: &Client,
        _manager: &HyprlandToplevelExportManagerV1,
        request: hyprland_toplevel_export_manager_v1::Request,
        _dh: &DisplayHandle,
        data_init: &mut DataInit<'_, LunariaState>,
    ) {
        use hyprland_toplevel_export_manager_v1::Request;
        let (frame, window) = match request {
            Request::CaptureToplevel { frame, .. } => (frame, None),
            Request::CaptureToplevelWithWlrToplevelHandle { frame, handle, .. } => {
                (frame, handle.data::<HandleData>().map(|d| d.id))
            }
            _ => return,
        };
        let frame = data_init.init(
            frame,
            FrameData {
                window,
                size: Mutex::new(Size::default()),
                delivered: self.delivered.clone(),
                used: Mutex::new(false),
            },
        );
        let size = window
            .and_then(|id| state.wm.get(id))
            .filter(|m| m.placed)
            .map(|m| m.window.geometry().size)
            .filter(|s| s.w > 0 && s.h > 0);
        let Some(size) = size else {
            frame.failed();
            return;
        };
        if let Some(data) = frame.data::<FrameData>() {
            *data.size.lock().unwrap() = (size.w, size.h).into();
        }
        frame.buffer(SHM_FORMAT, size.w as u32, size.h as u32, size.w as u32 * 4);
        if frame.version() >= 2 {
            frame.linux_dmabuf(Fourcc::Argb8888 as u32, size.w as u32, size.h as u32);
            frame.buffer_done();
        }
    }
}

impl Dispatch2<HyprlandToplevelExportFrameV1, LunariaState> for FrameData {
    fn request(
        &self,
        state: &mut LunariaState,
        _client: &Client,
        frame: &HyprlandToplevelExportFrameV1,
        request: hyprland_toplevel_export_frame_v1::Request,
        _dh: &DisplayHandle,
        _data_init: &mut DataInit<'_, LunariaState>,
    ) {
        let hyprland_toplevel_export_frame_v1::Request::Copy { buffer, ignore_damage } = request else {
            return;
        };
        {
            let mut used = self.used.lock().unwrap();
            if *used {
                frame.post_error(hyprland_toplevel_export_frame_v1::Error::AlreadyUsed, "frame already copied");
                return;
            }
            *used = true;
        }
        let Some(window) = self.window else {
            frame.failed();
            return;
        };
        let pending = PendingCopy {
            frame: frame.clone(),
            window,
            buffer,
            size: *self.size.lock().unwrap(),
            delivered: self.delivered.clone(),
        };
        let fresh = state
            .wm
            .get(window)
            .map(|m| m.commit_seq)
            .is_some_and(|seq| ignore_damage != 0 || seq > pending.delivered.lock().unwrap().get(&window).copied().unwrap_or(0));
        if fresh {
            state.complete_copy(pending);
        } else {
            state.toplevel_export.pending.push(pending);
        }
    }

    fn destroyed(&self, state: &mut LunariaState, _client: ClientId, frame: &HyprlandToplevelExportFrameV1) {
        state.toplevel_export.pending.retain(|p| &p.frame != frame);
    }
}

impl LunariaState {
    /// Delivers copies that were waiting for new content and fails those whose window is gone.
    pub fn process_toplevel_copies(&mut self) {
        if self.toplevel_export.pending.is_empty() {
            return;
        }
        for pending in std::mem::take(&mut self.toplevel_export.pending) {
            if !pending.frame.is_alive() {
                continue;
            }
            let Some(seq) = self.wm.get(pending.window).map(|m| m.commit_seq) else {
                pending.frame.failed();
                continue;
            };
            let delivered = pending.delivered.lock().unwrap().get(&pending.window).copied().unwrap_or(0);
            if seq > delivered {
                self.complete_copy(pending);
            } else {
                self.toplevel_export.pending.push(pending);
            }
        }
    }

    fn complete_copy(&mut self, pending: PendingCopy) {
        let PendingCopy { frame, window, buffer, size, delivered } = pending;
        let Some((win, seq)) = self.wm.get(window).map(|m| (m.window.clone(), m.commit_seq)) else {
            frame.failed();
            return;
        };
        let Some(backend) = self.backend.as_mut() else {
            frame.failed();
            return;
        };
        match super::super::backend::capture::window_to_buffer(backend.renderer(), &win, size, &buffer) {
            Ok(()) => {
                delivered.lock().unwrap().insert(window, seq);
                frame.flags(hyprland_toplevel_export_frame_v1::Flags::empty());
                frame.damage(0, 0, size.w as u32, size.h as u32);
                let now: Duration = self.clock.now().into();
                frame.ready((now.as_secs() >> 32) as u32, now.as_secs() as u32, now.subsec_nanos());
            }
            Err(err) => {
                tracing::debug!(%err, "toplevel export copy failed");
                frame.failed();
            }
        }
    }
}


