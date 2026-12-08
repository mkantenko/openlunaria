//! logind integration: a sleep delay inhibitor so the session can be locked before suspend.
//!
//! A helper thread holds the inhibitor and listens for `PrepareForSleep`. When the system is
//! about to sleep it asks the main loop to emit `shell:lock`; the main loop then releases the
//! inhibitor as soon as a session lock is active, or after two seconds at most.

use std::{
    sync::mpsc,
    time::{Duration, Instant},
};

use smithay::reexports::calloop::{
    LoopHandle,
    channel::{self, Event},
    timer::{TimeoutAction, Timer},
};
use zbus::{blocking::Proxy, zvariant::OwnedFd};

use crate::{input::keybinds::Action, state::LunariaState};

const LOCK_WAIT: Duration = Duration::from_secs(2);

pub fn start(handle: &LoopHandle<'static, LunariaState>) -> anyhow::Result<()> {
    let (to_loop, from_thread) = channel::channel::<bool>();
    let (release_tx, release_rx) = mpsc::channel::<()>();

    // Fail here (not in the thread) when the system bus is unreachable.
    let conn = zbus::blocking::Connection::system()?;
    let proxy = Proxy::new(
        &conn,
        "org.freedesktop.login1",
        "/org/freedesktop/login1",
        "org.freedesktop.login1.Manager",
    )?;
    let inhibitor = take_inhibitor(&proxy)?;

    let loop_handle = handle.clone();
    handle
        .insert_source(from_thread, move |event, _, state| {
            let Event::Msg(going_to_sleep) = event else { return };
            if !going_to_sleep {
                return;
            }
            state.run_action(Action::Shell("lock".into()));
            let release = release_tx.clone();
            let started = Instant::now();
            let _ = loop_handle.insert_source(Timer::immediate(), move |_, _, state| {
                if state.session_locked || started.elapsed() >= LOCK_WAIT {
                    let _ = release.send(());
                    TimeoutAction::Drop
                } else {
                    TimeoutAction::ToDuration(Duration::from_millis(50))
                }
            });
        })
        .map_err(|e| anyhow::anyhow!("logind channel: {e}"))?;

    std::thread::Builder::new()
        .name("logind".into())
        .spawn(move || {
            if let Err(err) = run(proxy, inhibitor, to_loop, release_rx) {
                tracing::warn!(%err, "logind listener stopped");
            }
        })?;
    Ok(())
}

fn take_inhibitor(proxy: &Proxy<'_>) -> zbus::Result<OwnedFd> {
    proxy.call(
        "Inhibit",
        &("sleep", "Lunaria", "Lock the session before suspend", "delay"),
    )
}

fn run(
    proxy: Proxy<'_>,
    inhibitor: OwnedFd,
    to_loop: channel::Sender<bool>,
    release: mpsc::Receiver<()>,
) -> anyhow::Result<()> {
    let mut inhibitor = Some(inhibitor);
    for message in proxy.receive_signal("PrepareForSleep")? {
        let going_to_sleep: bool = message.body().deserialize()?;
        if going_to_sleep {
            while release.try_recv().is_ok() {}
            if to_loop.send(true).is_err() {
                break;
            }
            // Holding the inhibitor until released (or for longer than any sane lock) delays sleep.
            let _ = release.recv_timeout(LOCK_WAIT + Duration::from_secs(1));
            inhibitor = None;
        } else {
            if to_loop.send(false).is_err() {
                break;
            }
            inhibitor = take_inhibitor(&proxy).ok();
        }
    }
    drop(inhibitor);
    Ok(())
}
