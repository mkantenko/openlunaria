//! `zwlr_output_management_v1`: lets tools such as `wlr-randr` list and reconfigure outputs.
//!
//! Heads mirror the outputs mapped in the space. Applying a configuration is delegated to
//! [`OutputManagementHandler::apply_output_config`]; the handler decides what is supported.

use std::sync::{Arc, Mutex};

use smithay::{
    output::{Mode, Output},
    reexports::{
        wayland_protocols_wlr::output_management::v1::server::{
            zwlr_output_configuration_head_v1::{self, ZwlrOutputConfigurationHeadV1},
            zwlr_output_configuration_v1::{self, ZwlrOutputConfigurationV1},
            zwlr_output_head_v1::ZwlrOutputHeadV1,
            zwlr_output_manager_v1::{self, ZwlrOutputManagerV1},
            zwlr_output_mode_v1::ZwlrOutputModeV1,
        },
        wayland_server::{
            Client, DataInit, DisplayHandle, New, Resource, WEnum, backend::GlobalId,
            protocol::wl_output::Transform as WlTransform,
        },
    },
    utils::{Logical, Point, Transform},
    wayland::{Dispatch2, GlobalDispatch2},
};

use crate::state::LunariaState;

const VERSION: u32 = 3;

/// What a client asked for one output.
#[derive(Debug, Clone)]
pub struct OutputChange {
    pub output: Output,
    pub enabled: bool,
    /// `Err` when a custom mode matched none of the output's modes.
    pub mode: Option<Result<Mode, ()>>,
    pub position: Option<Point<i32, Logical>>,
    pub transform: Option<Transform>,
    pub scale: Option<f64>,
}

pub trait OutputManagementHandler {
    /// Applies (or, with `test_only`, only validates) a full configuration; true on success.
    fn apply_output_config(&mut self, changes: Vec<OutputChange>, test_only: bool) -> bool;
}

struct HeadRes {
    output: Output,
    head: ZwlrOutputHeadV1,
    modes: Vec<(Mode, ZwlrOutputModeV1)>,
}

struct ManagerRes {
    manager: ZwlrOutputManagerV1,
    heads: Vec<HeadRes>,
}

pub struct OutputManagementState {
    _global: GlobalId,
    serial: u32,
    managers: Vec<ManagerRes>,
}

pub struct ManagerGlobal;
pub struct ManagerData;
pub struct HeadData {
    output: Output,
}
pub struct ModeData(Mode);

#[derive(Default)]
struct ConfigInner {
    serial: u32,
    used: bool,
    heads: Vec<(Output, Option<Arc<Mutex<HeadChanges>>>)>,
}
pub struct ConfigData(Mutex<ConfigInner>);

#[derive(Default)]
struct HeadChanges {
    mode: Option<Mode>,
    custom_mode: Option<(i32, i32, i32)>,
    position: Option<Point<i32, Logical>>,
    transform: Option<Transform>,
    scale: Option<f64>,
}
pub struct ConfigHeadData(Arc<Mutex<HeadChanges>>);

impl OutputManagementState {
    pub fn new(display: &DisplayHandle) -> Self {
        Self {
            _global: display.create_global::<LunariaState, ZwlrOutputManagerV1, _>(VERSION, ManagerGlobal),
            serial: 0,
            managers: Vec::new(),
        }
    }

    /// Re-announces the current state of `outputs` to every bound manager (call after any change).
    pub fn refresh(&mut self, dh: &DisplayHandle, outputs: &[Output]) {
        self.serial = self.serial.wrapping_add(1);
        self.managers.retain(|m| m.manager.is_alive());
        for m in &mut self.managers {
            let Ok(client) = dh.get_client(m.manager.id()) else { continue };
            m.heads.retain(|h| {
                let keep = outputs.contains(&h.output);
                if !keep {
                    for (_, mode) in &h.modes {
                        mode.finished();
                    }
                    h.head.finished();
                }
                keep
            });
            for output in outputs {
                match m.heads.iter().find(|h| &h.output == output) {
                    Some(h) => send_head_state(&h.head, &h.modes, output),
                    None => {
                        if let Some(h) = create_head(dh, &client, &m.manager, output) {
                            m.heads.push(h);
                        }
                    }
                }
            }
            m.manager.done(self.serial);
        }
    }
}

fn create_head(dh: &DisplayHandle, client: &Client, manager: &ZwlrOutputManagerV1, output: &Output) -> Option<HeadRes> {
    let head = client
        .create_resource::<ZwlrOutputHeadV1, _, LunariaState>(
            dh,
            manager.version(),
            HeadData { output: output.clone() },
        )
        .ok()?;
    manager.head(&head);
    head.name(output.name());
    let props = output.physical_properties();
    head.description(format!("{} {} ({})", props.make, props.model, output.name()));
    if props.size.w > 0 && props.size.h > 0 {
        head.physical_size(props.size.w, props.size.h);
    }
    if head.version() >= 2 {
        head.make(props.make.clone());
        head.model(props.model.clone());
        head.serial_number(props.serial_number.clone());
    }
    let mut modes = Vec::new();
    for mode in output.modes() {
        let Ok(res) = client.create_resource::<ZwlrOutputModeV1, _, LunariaState>(dh, head.version(), ModeData(mode))
        else {
            continue;
        };
        head.mode(&res);
        res.size(mode.size.w, mode.size.h);
        res.refresh(mode.refresh);
        if output.preferred_mode() == Some(mode) {
            res.preferred();
        }
        modes.push((mode, res));
    }
    send_head_state(&head, &modes, output);
    Some(HeadRes { output: output.clone(), head, modes })
}

fn send_head_state(head: &ZwlrOutputHeadV1, modes: &[(Mode, ZwlrOutputModeV1)], output: &Output) {
    head.enabled(1);
    if let Some(current) = output.current_mode()
        && let Some((_, res)) = modes.iter().find(|(m, _)| *m == current)
    {
        head.current_mode(res);
    }
    let pos = output.current_location();
    head.position(pos.x, pos.y);
    head.transform(WlTransform::from(output.current_transform()));
    head.scale(output.current_scale().fractional_scale());
}

impl GlobalDispatch2<ZwlrOutputManagerV1, LunariaState> for ManagerGlobal {
    fn bind(
        &self,
        state: &mut LunariaState,
        dh: &DisplayHandle,
        client: &Client,
        resource: New<ZwlrOutputManagerV1>,
        data_init: &mut DataInit<'_, LunariaState>,
    ) {
        let manager = data_init.init(resource, ManagerData);
        let outputs: Vec<Output> = state.space.outputs().cloned().collect();
        let heads: Vec<HeadRes> = outputs
            .iter()
            .filter_map(|o| create_head(dh, client, &manager, o))
            .collect();
        let serial = state.output_management.serial;
        manager.done(serial);
        state.output_management.managers.push(ManagerRes { manager, heads });
    }
}

impl Dispatch2<ZwlrOutputManagerV1, LunariaState> for ManagerData {
    fn request(
        &self,
        state: &mut LunariaState,
        _client: &Client,
        manager: &ZwlrOutputManagerV1,
        request: zwlr_output_manager_v1::Request,
        _dh: &DisplayHandle,
        data_init: &mut DataInit<'_, LunariaState>,
    ) {
        match request {
            zwlr_output_manager_v1::Request::CreateConfiguration { id, serial } => {
                data_init.init(
                    id,
                    ConfigData(Mutex::new(ConfigInner { serial, ..Default::default() })),
                );
            }
            zwlr_output_manager_v1::Request::Stop => {
                manager.finished();
                state.output_management.managers.retain(|m| &m.manager != manager);
            }
            _ => {}
        }
    }
}

impl Dispatch2<ZwlrOutputHeadV1, LunariaState> for HeadData {
    fn request(
        &self,
        _state: &mut LunariaState,
        _client: &Client,
        _resource: &ZwlrOutputHeadV1,
        _request: <ZwlrOutputHeadV1 as Resource>::Request,
        _dh: &DisplayHandle,
        _data_init: &mut DataInit<'_, LunariaState>,
    ) {
    }
}

impl Dispatch2<ZwlrOutputModeV1, LunariaState> for ModeData {
    fn request(
        &self,
        _state: &mut LunariaState,
        _client: &Client,
        _resource: &ZwlrOutputModeV1,
        _request: <ZwlrOutputModeV1 as Resource>::Request,
        _dh: &DisplayHandle,
        _data_init: &mut DataInit<'_, LunariaState>,
    ) {
    }
}

impl Dispatch2<ZwlrOutputConfigurationV1, LunariaState> for ConfigData {
    fn request(
        &self,
        state: &mut LunariaState,
        _client: &Client,
        config: &ZwlrOutputConfigurationV1,
        request: zwlr_output_configuration_v1::Request,
        _dh: &DisplayHandle,
        data_init: &mut DataInit<'_, LunariaState>,
    ) {
        use zwlr_output_configuration_v1::{Error, Request};
        let mut inner = self.0.lock().unwrap();
        match request {
            Request::EnableHead { id, head } => {
                let Some(output) = head.data::<HeadData>().map(|d| d.output.clone()) else { return };
                let changes = Arc::new(Mutex::new(HeadChanges::default()));
                data_init.init(id, ConfigHeadData(changes.clone()));
                if inner.heads.iter().any(|(o, _)| *o == output) {
                    config.post_error(Error::AlreadyConfiguredHead, "head configured twice");
                    return;
                }
                inner.heads.push((output, Some(changes)));
            }
            Request::DisableHead { head } => {
                let Some(output) = head.data::<HeadData>().map(|d| d.output.clone()) else { return };
                if inner.heads.iter().any(|(o, _)| *o == output) {
                    config.post_error(Error::AlreadyConfiguredHead, "head configured twice");
                    return;
                }
                inner.heads.push((output, None));
            }
            Request::Apply | Request::Test => {
                let test_only = matches!(request, Request::Test);
                if inner.used {
                    config.post_error(Error::AlreadyUsed, "configuration already applied or tested");
                    return;
                }
                inner.used = true;
                if inner.serial != state.output_management.serial {
                    config.cancelled();
                    return;
                }
                let outputs: Vec<Output> = state.space.outputs().cloned().collect();
                if outputs.iter().any(|o| !inner.heads.iter().any(|(h, _)| h == o)) {
                    config.post_error(Error::UnconfiguredHead, "every head must be enabled or disabled");
                    return;
                }
                let changes: Vec<OutputChange> = inner
                    .heads
                    .iter()
                    .map(|(output, changes)| {
                        let c = changes.as_ref().map(|c| c.lock().unwrap());
                        OutputChange {
                            output: output.clone(),
                            enabled: c.is_some(),
                            mode: c.as_ref().and_then(|c| match c.custom_mode {
                                Some((w, h, r)) => Some(
                                    output
                                        .modes()
                                        .into_iter()
                                        .find(|m| m.size.w == w && m.size.h == h && (r == 0 || (m.refresh - r).abs() <= 500))
                                        .ok_or(()),
                                ),
                                None => c.mode.map(Ok),
                            }),
                            position: c.as_ref().and_then(|c| c.position),
                            transform: c.as_ref().and_then(|c| c.transform),
                            scale: c.as_ref().and_then(|c| c.scale),
                        }
                    })
                    .collect();
                drop(inner);
                if state.apply_output_config(changes, test_only) {
                    config.succeeded();
                    if !test_only {
                        state.refresh_output_management();
                    }
                } else {
                    config.failed();
                }
            }
            Request::Destroy => {}
            _ => {}
        }
    }
}

impl Dispatch2<ZwlrOutputConfigurationHeadV1, LunariaState> for ConfigHeadData {
    fn request(
        &self,
        _state: &mut LunariaState,
        _client: &Client,
        _resource: &ZwlrOutputConfigurationHeadV1,
        request: zwlr_output_configuration_head_v1::Request,
        _dh: &DisplayHandle,
        _data_init: &mut DataInit<'_, LunariaState>,
    ) {
        use zwlr_output_configuration_head_v1::Request;
        let mut c = self.0.lock().unwrap();
        match request {
            Request::SetMode { mode } => {
                c.mode = mode.data::<ModeData>().map(|d| d.0);
                c.custom_mode = None;
            }
            Request::SetCustomMode { width, height, refresh } => {
                // Resolved against the output's mode list when the configuration is applied.
                c.mode = None;
                c.custom_mode = Some((width, height, refresh));
            }
            Request::SetPosition { x, y } => c.position = Some((x, y).into()),
            Request::SetTransform { transform } => {
                c.transform = match transform {
                    WEnum::Value(t) => Some(Transform::from(t)),
                    WEnum::Unknown(_) => None,
                };
            }
            Request::SetScale { scale } => c.scale = Some(scale),
            _ => {}
        }
    }
}
