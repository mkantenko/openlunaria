//! `lunaria-comp`: the LunariaOS Wayland compositor.

mod actions;
mod backend;
mod config;
mod handlers;
mod input;
mod ipc;
mod logind;
mod protocols;
mod render;
mod spawn;
mod state;
mod wm;

use std::time::Duration;

use anyhow::{Context, bail};
use calloop::signals::{Signal, Signals};
use smithay::reexports::{
    calloop::{
        EventLoop,
        timer::{TimeoutAction, Timer},
    },
    wayland_server::Display,
};

use crate::state::LunariaState;

const USAGE: &str = "usage: lunaria-comp [--nested]\n       lunaria-comp msg [--socket <path>] '<json request>'";

fn main() -> anyhow::Result<()> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match args.first().map(String::as_str) {
        Some("msg") => return run_msg(&args[1..]),
        Some("--help" | "-h") => {
            println!("{USAGE}");
            return Ok(());
        }
        _ => {}
    }
    let nested = args.iter().any(|a| a == "--nested");
    if let Some(bad) = args.iter().find(|a| *a != "--nested") {
        bail!("unknown argument {bad:?}\n{USAGE}");
    }
    run(nested)
}

fn run_msg(args: &[String]) -> anyhow::Result<()> {
    let mut socket = None;
    let mut request = None;
    let mut it = args.iter();
    while let Some(arg) = it.next() {
        if arg == "--socket" {
            socket = Some(it.next().context("--socket needs a path")?.clone());
        } else {
            request = Some(arg.clone());
        }
    }
    let request = request.context(USAGE)?;
    ipc::client(socket, &request)
}

fn run(nested: bool) -> anyhow::Result<()> {
    tracing_subscriber::fmt()
        .with_env_filter(
            tracing_subscriber::EnvFilter::try_from_default_env()
                .unwrap_or_else(|_| tracing_subscriber::EnvFilter::new("info,smithay=warn")),
        )
        .init();

    // Take the seat before anything else so a missing seat fails cleanly, without sockets left behind.
    let native_session = if nested { None } else { Some(backend::udev::open_session()?) };

    config::Config::install_default_if_missing();
    let config = config::Config::load();

    let mut event_loop: EventLoop<LunariaState> = EventLoop::try_new()?;
    let display: Display<LunariaState> = Display::new()?;
    let mut state = LunariaState::new(event_loop.handle(), event_loop.get_signal(), display, config, nested)?;

    match native_session {
        None => backend::winit::init(&mut state)?,
        Some((session, notifier)) => backend::udev::init(&mut state, session, notifier)?,
    }

    let socket_path = ipc::socket_path(&state.socket_name);
    ipc::start(&event_loop.handle(), &socket_path)?;
    state.ipc.path = socket_path.clone();
    println!("WAYLAND_DISPLAY={}", state.socket_name);
    println!("LUNARIA_SOCKET={}", socket_path.display());

    state.start_session_processes(socket_path.clone());

    let handle = event_loop.handle();
    handle
        .insert_source(Timer::from_duration(Duration::from_millis(250)), |_, _, state| {
            state.tick_processes();
            TimeoutAction::ToDuration(Duration::from_millis(250))
        })
        .map_err(|e| anyhow::anyhow!("timer: {e}"))?;
    handle
        .insert_source(Timer::from_duration(Duration::from_secs(2)), |_, _, state| {
            state.reload_config_if_changed();
            TimeoutAction::ToDuration(Duration::from_secs(2))
        })
        .map_err(|e| anyhow::anyhow!("timer: {e}"))?;
    handle
        .insert_source(Signals::new(&[Signal::SIGINT, Signal::SIGTERM])?, |_, _, state| {
            tracing::info!("signal received, shutting down");
            state.loop_signal.stop();
        })
        .map_err(|e| anyhow::anyhow!("signals: {e}"))?;

    event_loop.run(None, &mut state, |state| {
        state.space.refresh();
        state.popups.cleanup();
        state.refresh_foreign_toplevels();
        state.process_toplevel_copies();
        let _ = state.display_handle.flush_clients();
    })?;

    let _ = std::fs::remove_file(&socket_path);
    Ok(())
}
