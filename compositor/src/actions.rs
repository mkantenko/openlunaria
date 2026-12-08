//! What a keybind or an IPC `action` request actually does.

use crate::{
    config::Config,
    input::{
        keybinds::{Action, BindTable, Builtin},
        layout::PerAppLayouts,
    },
    state::{Layouts, LunariaState},
};

impl LunariaState {
    pub fn run_action(&mut self, action: Action) {
        match action {
            Action::Shell(name) => self.emit_event(serde_json::json!({"event": "shell", "name": name})),
            Action::Spawn(cmd) => self.spawn_user_command(&cmd),
            Action::Builtin(b) => self.run_builtin(b),
        }
    }

    pub fn run_builtin(&mut self, builtin: Builtin) {
        match builtin {
            Builtin::Close => {
                if let Some(id) = self.focused_toplevel() {
                    self.close_window(id);
                }
            }
            Builtin::Maximize => {
                if let Some(id) = self.focused_toplevel() {
                    self.toggle_maximize(id);
                }
            }
            Builtin::Minimize => {
                if let Some(id) = self.focused_toplevel() {
                    self.minimize_window(id);
                }
            }
            Builtin::LayoutNext => {
                let n = self.layouts.names.len().max(1);
                self.set_layout((self.layouts.current + 1) % n);
            }
            Builtin::LayoutLast => self.set_layout(self.layouts.last),
            Builtin::Quit => self.loop_signal.stop(),
            Builtin::ReloadConfig => self.reload_config(),
            Builtin::VolumeUp => self.spawn_user_command("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"),
            Builtin::VolumeDown => self.spawn_user_command("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
            Builtin::VolumeMute => self.spawn_user_command("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
            Builtin::MediaPlayPause => self.spawn_user_command("playerctl play-pause"),
            Builtin::MediaNext => self.spawn_user_command("playerctl next"),
            Builtin::MediaPrev => self.spawn_user_command("playerctl previous"),
            Builtin::BrightnessUp => step_brightness(5),
            Builtin::BrightnessDown => step_brightness(-5),
        }
    }

    /// Re-reads `compositor.toml`: keybinds, keyboard layouts and rules take effect immediately.
    pub fn reload_config(&mut self) {
        let config = Config::load();
        self.binds = BindTable::from_config(&config.bind);
        let kb = &config.input.keyboard;
        let changed = kb.layout != self.config.input.keyboard.layout
            || kb.options != self.config.input.keyboard.options;
        if changed && let Some(keyboard) = self.seat.get_keyboard() {
            let xkb = smithay::input::keyboard::XkbConfig {
                layout: &kb.layout,
                options: Some(kb.options.clone()),
                ..Default::default()
            };
            match keyboard.set_xkb_config(self, xkb) {
                Ok(()) => {
                    self.layouts = Layouts {
                        per_app: PerAppLayouts::default(),
                        ..Layouts::from_config(&config)
                    };
                    self.emit_event(serde_json::json!({"event": "layout", "index": 0}));
                }
                Err(err) => tracing::error!(?err, "keyboard layout reload failed"),
            }
        }
        self.config_mtime = std::fs::metadata(Config::path()).and_then(|m| m.modified()).ok();
        self.config = config;
        self.apply_input_config();
        tracing::info!("configuration reloaded");
    }

    /// Reloads the config when the file changed on disk (polled; cheap).
    pub fn reload_config_if_changed(&mut self) {
        let mtime = std::fs::metadata(Config::path()).and_then(|m| m.modified()).ok();
        if mtime.is_some() && mtime != self.config_mtime {
            self.reload_config();
        }
    }
}

/// Backlight via logind (`Session.SetBrightness`), so no root and no brightnessctl are needed.
fn step_brightness(percent: i64) {
    let Ok(mut dirs) = std::fs::read_dir("/sys/class/backlight") else { return };
    let Some(dir) = dirs.find_map(Result::ok) else { return };
    let read = |name: &str| -> Option<i64> {
        std::fs::read_to_string(dir.path().join(name)).ok()?.trim().parse().ok()
    };
    let (Some(cur), Some(max)) = (read("brightness"), read("max_brightness")) else {
        return;
    };
    let step = (max * percent.abs() / 100).max(1) * percent.signum();
    let new = (cur + step).clamp(1.max(max / 100), max);
    let device = dir.file_name().to_string_lossy().into_owned();
    let _ = std::process::Command::new("busctl")
        .args([
            "--system",
            "call",
            "org.freedesktop.login1",
            "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session",
            "SetBrightness",
            "ssu",
            "backlight",
            &device,
            &new.to_string(),
        ])
        .stdout(std::process::Stdio::null())
        .stderr(std::process::Stdio::null())
        .spawn();
}
