//! `wlr-layer-shell`: the shell's panels, launcher and overlays.

use smithay::{
    desktop::{LayerSurface, PopupKind, WindowSurfaceType, layer_map_for_output},
    output::Output,
    reexports::wayland_server::protocol::{wl_output::WlOutput, wl_surface::WlSurface},
    utils::{IsAlive, SERIAL_COUNTER},
    wayland::{
        compositor::with_states,
        shell::{
            wlr_layer::{
                KeyboardInteractivity, Layer, LayerSurface as WlrLayerSurface, LayerSurfaceData, WlrLayerShellHandler,
                WlrLayerShellState,
            },
            xdg::PopupSurface,
        },
    },
};

use crate::state::LunariaState;

impl WlrLayerShellHandler for LunariaState {
    fn shell_state(&mut self) -> &mut WlrLayerShellState {
        &mut self.layer_shell_state
    }

    fn new_layer_surface(
        &mut self,
        surface: WlrLayerSurface,
        wl_output: Option<WlOutput>,
        _layer: Layer,
        namespace: String,
    ) {
        let output = wl_output.as_ref().and_then(Output::from_resource).or_else(|| self.output().cloned());
        let Some(output) = output else {
            surface.send_close();
            return;
        };
        let mut map = layer_map_for_output(&output);
        if map.map_layer(&LayerSurface::new(surface.clone(), namespace)).is_err() {
            surface.send_close();
        }
    }

    fn new_popup(&mut self, _parent: WlrLayerSurface, popup: PopupSurface) {
        if let Err(err) = self.popups.track_popup(PopupKind::Xdg(popup)) {
            tracing::warn!(%err, "failed to track layer popup");
        }
    }

    fn layer_destroyed(&mut self, surface: WlrLayerSurface) {
        let found = self.space.outputs().find_map(|o| {
            let map = layer_map_for_output(o);
            let layer = map.layers().find(|l| l.layer_surface() == &surface).cloned()?;
            Some((o.clone(), layer))
        });
        if let Some((output, layer)) = found {
            let mut map = layer_map_for_output(&output);
            let before = map.non_exclusive_zone();
            map.unmap_layer(&layer);
            let after = map.non_exclusive_zone();
            drop(map);
            if before != after {
                self.output_changed();
            }
        }
        self.update_layer_keyboard_focus();
    }
}

impl LunariaState {
    /// Arranges the layer surface that just committed, sends its first configure and reacts to a
    /// changed exclusive zone or keyboard interactivity.
    pub fn layer_commit(&mut self, surface: &WlSurface) {
        let Some(output) = self
            .space
            .outputs()
            .find(|o| layer_map_for_output(o).layer_for_surface(surface, WindowSurfaceType::TOPLEVEL).is_some())
            .cloned()
        else {
            return;
        };
        let initial_sent = with_states(surface, |states| {
            states
                .data_map
                .get::<LayerSurfaceData>()
                .is_some_and(|d| d.lock().unwrap().initial_configure_sent)
        });
        let mut map = layer_map_for_output(&output);
        let before = map.non_exclusive_zone();
        map.arrange();
        if !initial_sent
            && let Some(layer) = map.layer_for_surface(surface, WindowSurfaceType::TOPLEVEL)
        {
            layer.layer_surface().send_configure();
        }
        let after = map.non_exclusive_zone();
        drop(map);
        if before != after {
            self.output_changed();
        }
        self.update_layer_keyboard_focus();
    }

    /// Re-arranges every layer map (the output changed size) and reports zone changes.
    pub fn rearrange_layers(&mut self) {
        let outputs: Vec<Output> = self.space.outputs().cloned().collect();
        for output in outputs {
            layer_map_for_output(&output).arrange();
        }
        self.output_changed();
    }

    /// The topmost layer surface that holds exclusive keyboard focus (Overlay before Top).
    pub fn exclusive_layer_surface(&self) -> Option<WlSurface> {
        for layer in [Layer::Overlay, Layer::Top] {
            for output in self.space.outputs() {
                let map = layer_map_for_output(output);
                let found = map.layers_on(layer).rev().find(|l| {
                    l.alive() && l.cached_state().keyboard_interactivity == KeyboardInteractivity::Exclusive
                });
                if let Some(l) = found {
                    return Some(l.wl_surface().clone());
                }
            }
        }
        None
    }

    /// Gives keyboard focus to an exclusive layer surface, and hands it back to the focused window
    /// once the layer surface stops being exclusive or goes away.
    pub fn update_layer_keyboard_focus(&mut self) {
        if self.session_locked {
            return;
        }
        let Some(keyboard) = self.seat.get_keyboard() else { return };
        match self.exclusive_layer_surface() {
            Some(surface) => {
                if keyboard.current_focus().as_ref() != Some(&surface) {
                    keyboard.set_focus(self, Some(surface.clone()), SERIAL_COUNTER.next_serial());
                }
                self.layer_keyboard_focus = Some(surface);
                self.layer_focus_by_click = false;
            }
            None => {
                let Some(prev) = self.layer_keyboard_focus.clone() else { return };
                // A surface focused by a click keeps focus while it can take it; taking it away on
                // its next commit would deactivate it in the middle of a drag.
                if self.layer_focus_by_click && prev.alive() && self.layer_accepts_keyboard(&prev) {
                    return;
                }
                self.layer_keyboard_focus = None;
                self.layer_focus_by_click = false;
                if !prev.alive() || keyboard.current_focus().as_ref() == Some(&prev) {
                    self.restore_window_focus();
                }
            }
        }
    }

    /// A click on a layer surface that accepts keyboard input focuses it.
    pub fn focus_layer_on_click(&mut self, surface: &WlSurface) {
        if !self.layer_accepts_keyboard(surface) {
            return;
        }
        if let Some(keyboard) = self.seat.get_keyboard() {
            keyboard.set_focus(self, Some(surface.clone()), SERIAL_COUNTER.next_serial());
            self.layer_keyboard_focus = Some(surface.clone());
            self.layer_focus_by_click = self.exclusive_layer_surface().is_none();
        }
    }

    /// Whether `surface` is a mapped layer surface that accepts keyboard focus.
    fn layer_accepts_keyboard(&self, surface: &WlSurface) -> bool {
        self.space.outputs().any(|o| {
            layer_map_for_output(o)
                .layer_for_surface(surface, WindowSurfaceType::TOPLEVEL)
                .is_some_and(|l| l.can_receive_keyboard_focus())
        })
    }
}
