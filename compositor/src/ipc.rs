//! JSON-lines IPC between the compositor and the shell (and `lunaria-comp msg`).
//!
//! Every request line `{"cmd":...}` gets exactly one reply line; `subscribe` additionally turns the
//! connection into an event stream.

use std::{
    collections::HashMap,
    io::{Read, Write},
    os::unix::net::{UnixListener, UnixStream},
    path::{Path, PathBuf},
};

use serde_json::{Value, json};
use smithay::reexports::calloop::{
    Interest, LoopHandle, Mode, PostAction,
    generic::Generic,
};

use crate::{input::keybinds::Builtin, input::layout::short_label, state::LunariaState};

const MAX_OUTBOX: usize = 1 << 20;

struct Conn {
    out: UnixStream,
    outbox: Vec<u8>,
    subscribed: bool,
}

#[derive(Default)]
pub struct Ipc {
    pub path: PathBuf,
    conns: HashMap<u64, Conn>,
    next_id: u64,
}

pub fn socket_path(wayland_display: &str) -> PathBuf {
    let dir = std::env::var_os("XDG_RUNTIME_DIR")
        .map(PathBuf::from)
        .unwrap_or_else(|| PathBuf::from("/tmp"));
    dir.join(format!("lunaria-{wayland_display}.sock"))
}

impl Ipc {
    /// Queues a line for a connection and tries to flush it; returns false when the connection died.
    fn send(&mut self, id: u64, line: &Value) -> bool {
        let Some(conn) = self.conns.get_mut(&id) else { return false };
        conn.outbox.extend_from_slice(line.to_string().as_bytes());
        conn.outbox.push(b'\n');
        loop {
            if conn.outbox.is_empty() {
                return true;
            }
            match conn.out.write(&conn.outbox) {
                Ok(0) => return false,
                Ok(n) => {
                    conn.outbox.drain(..n);
                }
                Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => {
                    return conn.outbox.len() < MAX_OUTBOX;
                }
                Err(e) if e.kind() == std::io::ErrorKind::Interrupted => {}
                Err(_) => return false,
            }
        }
    }
}

/// Binds the socket and registers it with the event loop.
pub fn start(handle: &LoopHandle<'static, LunariaState>, path: &Path) -> anyhow::Result<()> {
    let _ = std::fs::remove_file(path);
    let listener = UnixListener::bind(path)?;
    listener.set_nonblocking(true)?;
    let handle2 = handle.clone();
    handle
        .insert_source(Generic::new(listener, Interest::READ, Mode::Level), move |_, listener, state| {
            loop {
                match listener.accept() {
                    Ok((stream, _)) => {
                        if let Err(err) = add_connection(&handle2, state, stream) {
                            tracing::warn!(%err, "ipc accept failed");
                        }
                    }
                    Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => break,
                    Err(err) => {
                        tracing::warn!(%err, "ipc accept error");
                        break;
                    }
                }
            }
            Ok(PostAction::Continue)
        })
        .map_err(|e| anyhow::anyhow!("ipc source: {e}"))?;
    Ok(())
}

fn add_connection(
    handle: &LoopHandle<'static, LunariaState>,
    state: &mut LunariaState,
    stream: UnixStream,
) -> anyhow::Result<()> {
    stream.set_nonblocking(true)?;
    let out = stream.try_clone()?;
    state.ipc.next_id += 1;
    let id = state.ipc.next_id;
    state.ipc.conns.insert(
        id,
        Conn {
            out,
            outbox: Vec::new(),
            subscribed: false,
        },
    );
    let mut buf: Vec<u8> = Vec::new();
    handle
        .insert_source(
            Generic::new(stream, Interest::READ, Mode::Level),
            move |_, stream, state| {
                let mut chunk = [0u8; 4096];
                loop {
                    // Safety: the stream is neither moved nor dropped here.
                    let s = unsafe { stream.get_mut() };
                    match (&*s).read(&mut chunk) {
                        Ok(0) => {
                            state.ipc.conns.remove(&id);
                            return Ok(PostAction::Remove);
                        }
                        Ok(n) => buf.extend_from_slice(&chunk[..n]),
                        Err(e) if e.kind() == std::io::ErrorKind::WouldBlock => break,
                        Err(e) if e.kind() == std::io::ErrorKind::Interrupted => {}
                        Err(_) => {
                            state.ipc.conns.remove(&id);
                            return Ok(PostAction::Remove);
                        }
                    }
                }
                while let Some(pos) = buf.iter().position(|b| *b == b'\n') {
                    let line: Vec<u8> = buf.drain(..=pos).collect();
                    let line = String::from_utf8_lossy(&line);
                    if !line.trim().is_empty() {
                        state.handle_ipc_line(id, line.trim());
                    }
                }
                if !state.ipc.conns.contains_key(&id) {
                    return Ok(PostAction::Remove);
                }
                Ok(PostAction::Continue)
            },
        )
        .map_err(|e| anyhow::anyhow!("ipc connection source: {e}"))?;
    Ok(())
}

impl LunariaState {
    /// Broadcasts an event line to every subscribed connection.
    pub fn emit_event(&mut self, event: Value) {
        let ids: Vec<u64> = self
            .ipc
            .conns
            .iter()
            .filter(|(_, c)| c.subscribed)
            .map(|(id, _)| *id)
            .collect();
        for id in ids {
            if !self.ipc.send(id, &event) {
                self.ipc.conns.remove(&id);
            }
        }
    }

    fn handle_ipc_line(&mut self, conn: u64, line: &str) {
        let reply = match serde_json::from_str::<Value>(line) {
            Ok(req) => self.ipc_request(conn, &req),
            Err(err) => err_reply(format!("invalid json: {err}")),
        };
        if !self.ipc.send(conn, &reply) {
            self.ipc.conns.remove(&conn);
        }
    }

    fn layout_reply(&self) -> Value {
        json!({
            "ok": true,
            "index": self.layouts.current,
            "names": self.layouts.names,
            "short": self.layouts.names.iter().map(|n| short_label(n)).collect::<Vec<_>>(),
        })
    }

    fn ipc_request(&mut self, conn: u64, req: &Value) -> Value {
        let Some(cmd) = req.get("cmd").and_then(Value::as_str) else {
            return err_reply("missing \"cmd\"");
        };
        match cmd {
            "subscribe" => {
                if let Some(c) = self.ipc.conns.get_mut(&conn) {
                    c.subscribed = true;
                }
                json!({"ok": true})
            }
            "screenshot" => match req.get("path").and_then(Value::as_str) {
                Some(path) if Path::new(path).is_absolute() => match self.screenshot(Path::new(path)) {
                    Ok(()) => json!({"ok": true, "path": path}),
                    Err(err) => err_reply(format!("{err:#}")),
                },
                _ => err_reply("\"path\" must be an absolute file path"),
            },
            "layout_get" => self.layout_reply(),
            "layout_set" => match req.get("index").and_then(Value::as_u64) {
                Some(i) if (i as usize) < self.layouts.names.len() => {
                    self.set_layout(i as usize);
                    json!({"ok": true})
                }
                _ => err_reply("\"index\" out of range"),
            },
            "layout_next" => {
                let n = self.layouts.names.len().max(1);
                self.set_layout((self.layouts.current + 1) % n);
                json!({"ok": true})
            }
            "action" => match req.get("name").and_then(Value::as_str).and_then(Builtin::from_name) {
                Some(b) => {
                    self.run_builtin(b);
                    json!({"ok": true})
                }
                None => err_reply("unknown action"),
            },
            "windows" => {
                let windows: Vec<Value> = self
                    .wm
                    .windows
                    .iter()
                    .map(|m| {
                        let surface = m.window.toplevel().map(|t| t.wl_surface().clone());
                        json!({
                            "id": m.id,
                            "app_id": surface.as_ref().and_then(Self::app_id_of).unwrap_or_default(),
                            "title": surface.as_ref().and_then(Self::title_of).unwrap_or_default(),
                            "focused": self.wm.focused == Some(m.id),
                            "minimized": m.minimized,
                        })
                    })
                    .collect();
                json!({"ok": true, "windows": windows})
            }
            other => err_reply(format!("unknown cmd {other:?}")),
        }
    }
}

fn err_reply(msg: impl Into<String>) -> Value {
    json!({"ok": false, "error": msg.into()})
}

/// `lunaria-comp msg '<json>'`: sends one request, prints the reply (and streams for subscribe).
pub fn client(socket: Option<String>, request: &str) -> anyhow::Result<()> {
    use std::io::{BufRead, BufReader};

    let socket = socket
        .or_else(|| std::env::var("LUNARIA_SOCKET").ok())
        .ok_or_else(|| anyhow::anyhow!("LUNARIA_SOCKET is not set (use --socket <path>)"))?;
    let mut stream = UnixStream::connect(&socket)?;
    let subscribe = serde_json::from_str::<Value>(request)
        .ok()
        .is_some_and(|v| v.get("cmd").and_then(Value::as_str) == Some("subscribe"));
    stream.write_all(request.trim().as_bytes())?;
    stream.write_all(b"\n")?;
    let reader = BufReader::new(stream);
    for line in reader.lines() {
        println!("{}", line?);
        if !subscribe {
            break;
        }
    }
    Ok(())
}
