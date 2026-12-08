//! Child processes: the shell and xwayland-satellite (supervised), autostart entries, user commands.

use std::{
    collections::VecDeque,
    path::{Path, PathBuf},
    process::{Child, Command, Stdio},
    time::{Duration, Instant},
};

use std::os::unix::process::CommandExt;

use crate::state::LunariaState;

const MAX_RESTARTS: usize = 5;
const RESTART_WINDOW: Duration = Duration::from_secs(60);
const RESTART_DELAY: Duration = Duration::from_millis(500);

/// Environment every child of the compositor gets.
#[derive(Default, Clone)]
pub struct ChildEnv {
    pub wayland_display: String,
    pub ipc_socket: PathBuf,
    pub x_display: Option<String>,
}

impl ChildEnv {
    pub fn apply(&self, cmd: &mut Command) {
        cmd.env("WAYLAND_DISPLAY", &self.wayland_display)
            .env("LUNARIA_SOCKET", &self.ipc_socket)
            .env("XDG_CURRENT_DESKTOP", "Lunaria")
            .env("XDG_SESSION_TYPE", "wayland")
            .env_remove("WAYLAND_SOCKET");
        match &self.x_display {
            Some(d) => cmd.env("DISPLAY", d),
            None => cmd.env_remove("DISPLAY"),
        };
    }
}

enum Launch {
    /// `sh -c <command>`
    Shell(String),
    Satellite(String),
}

/// A child that is restarted when it exits, at most [`MAX_RESTARTS`] times per [`RESTART_WINDOW`].
pub struct Supervised {
    name: &'static str,
    launch: Launch,
    child: Option<Child>,
    starts: VecDeque<Instant>,
    retry_at: Option<Instant>,
}

impl Supervised {
    fn new(name: &'static str, launch: Launch) -> Self {
        Self {
            name,
            launch,
            child: None,
            starts: VecDeque::new(),
            retry_at: Some(Instant::now()),
        }
    }

    fn tick(&mut self, env: &ChildEnv) {
        if let Some(child) = &mut self.child
            && let Ok(Some(status)) = child.try_wait()
        {
            tracing::warn!(name = self.name, %status, "child exited");
            self.child = None;
            self.retry_at = Some(Instant::now() + RESTART_DELAY);
        }
        let Some(at) = self.retry_at else { return };
        let now = Instant::now();
        if now < at {
            return;
        }
        while self.starts.front().is_some_and(|t| now.duration_since(*t) > RESTART_WINDOW) {
            self.starts.pop_front();
        }
        // The first start plus MAX_RESTARTS restarts per window; then wait for the window to slide.
        if self.starts.len() > MAX_RESTARTS {
            if let Some(oldest) = self.starts.front() {
                self.retry_at = Some(*oldest + RESTART_WINDOW);
            }
            tracing::error!(name = self.name, "restart limit reached, backing off");
            return;
        }
        self.retry_at = None;
        self.starts.push_back(now);
        let mut cmd = match &self.launch {
            Launch::Shell(line) => {
                let mut c = Command::new("sh");
                c.arg("-c").arg(line);
                c
            }
            Launch::Satellite(display) => {
                let mut c = Command::new("xwayland-satellite");
                c.arg(display);
                c
            }
        };
        env.apply(&mut cmd);
        cmd.process_group(0);
        match cmd.spawn() {
            Ok(child) => {
                tracing::info!(name = self.name, pid = child.id(), "started");
                self.child = Some(child);
            }
            Err(err) => {
                tracing::error!(name = self.name, %err, "failed to start");
                self.retry_at = Some(Instant::now() + Duration::from_secs(5));
            }
        }
    }
}

impl Drop for Supervised {
    fn drop(&mut self) {
        if let Some(child) = &mut self.child {
            let _ = child.kill();
            let _ = child.wait();
        }
    }
}

#[derive(Default)]
pub struct Procs {
    pub env: ChildEnv,
    pub shell: Option<Supervised>,
    pub xwayland: Option<Supervised>,
}

/// Picks an X display number nobody uses. Nested instances start high to stay clear of the host.
fn free_x_display(nested: bool) -> u32 {
    let start = if nested { 20 + std::process::id() % 60 } else { 0 };
    (start..start + 200)
        .find(|n| {
            !Path::new(&format!("/tmp/.X11-unix/X{n}")).exists() && !Path::new(&format!("/tmp/.X{n}-lock")).exists()
        })
        .unwrap_or(start)
}

impl LunariaState {
    /// Starts the shell, xwayland-satellite and (outside nested mode) the autostart entries.
    pub fn start_session_processes(&mut self, ipc_socket: PathBuf) {
        let display = format!(":{}", free_x_display(self.nested));
        self.procs.env = ChildEnv {
            wayland_display: self.socket_name.clone(),
            ipc_socket,
            x_display: Some(display.clone()),
        };
        self.procs.xwayland = Some(Supervised::new("xwayland-satellite", Launch::Satellite(display)));
        let shell_cmd = std::env::var("LUNARIA_SHELL_CMD").unwrap_or_else(|_| "qs -c lunaria".into());
        self.procs.shell = Some(Supervised::new("shell", Launch::Shell(shell_cmd)));

        if !self.nested {
            for entry in self.config.spawn.clone() {
                self.spawn_user_command(&entry.command);
            }
        }
    }

    /// Supervision tick (called from a timer).
    pub fn tick_processes(&mut self) {
        let env = self.procs.env.clone();
        for p in [&mut self.procs.xwayland, &mut self.procs.shell].into_iter().flatten() {
            p.tick(&env);
        }
    }

    /// Runs `sh -c <command>` detached, with the session environment. Zombies are reaped by a thread.
    pub fn spawn_user_command(&mut self, command: &str) {
        let mut cmd = Command::new("sh");
        cmd.arg("-c")
            .arg(command)
            .stdin(Stdio::null())
            .stdout(Stdio::null())
            .stderr(Stdio::null());
        self.procs.env.apply(&mut cmd);
        cmd.process_group(0);
        match cmd.spawn() {
            Ok(mut child) => {
                std::thread::spawn(move || {
                    let _ = child.wait();
                });
            }
            Err(err) => tracing::warn!(%err, command, "failed to spawn"),
        }
    }
}
