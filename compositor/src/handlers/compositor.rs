use smithay::{
    backend::renderer::utils::on_commit_buffer_handler,
    desktop::PopupKind,
    reexports::wayland_server::{
        Client,
        protocol::{wl_buffer, wl_surface::WlSurface},
    },
    wayland::{
        buffer::BufferHandler,
        compositor::{CompositorClientState, CompositorHandler, CompositorState, is_sync_subsurface},
        shm::{ShmHandler, ShmState},
    },
};

use crate::{
    state::{ClientState, LunariaState},
    wm::root_surface,
};

impl CompositorHandler for LunariaState {
    fn compositor_state(&mut self) -> &mut CompositorState {
        &mut self.compositor_state
    }

    fn client_compositor_state<'a>(&self, client: &'a Client) -> &'a CompositorClientState {
        &client
            .get_data::<ClientState>()
            .expect("every client carries ClientState")
            .compositor_state
    }

    fn commit(&mut self, surface: &WlSurface) {
        on_commit_buffer_handler::<Self>(surface);

        if !is_sync_subsurface(surface) {
            let root = root_surface(surface);
            if let Some(m) = self.wm.find_by_surface(&root) {
                let (id, window) = (m.id, m.window.clone());
                if let Some(m) = self.wm.get_mut(id) {
                    m.commit_seq += 1;
                }
                window.on_commit();
                if &root == surface {
                    if let Some(t) = window.toplevel()
                        && !t.is_initial_configure_sent()
                    {
                        t.send_configure();
                    }
                    self.place_if_ready(id);
                }
            }
        }

        self.layer_commit(surface);
        self.popups.commit(surface);
        if let Some(PopupKind::Xdg(xdg)) = self.popups.find_popup(surface)
            && !xdg.is_initial_configure_sent()
        {
            // The initial configure is always allowed.
            let _ = xdg.send_configure();
        }
        self.resize_grab_commit(surface);
    }
}

impl BufferHandler for LunariaState {
    fn buffer_destroyed(&mut self, _buffer: &wl_buffer::WlBuffer) {}
}

impl ShmHandler for LunariaState {
    fn shm_state(&self) -> &ShmState {
        &self.shm_state
    }
}
