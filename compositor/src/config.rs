//! Compositor configuration (`~/.config/lunaria/compositor.toml`).

use std::path::PathBuf;

use serde::Deserialize;

pub const DEFAULT_TOML: &str = include_str!("../../config/compositor.toml");

#[derive(Debug, Clone, Deserialize, Default)]
#[serde(default)]
pub struct Config {
    pub input: Input,
    pub bind: Vec<Bind>,
    pub animations: Animations,
    pub blur: Blur,
    pub border: Border,
    pub decoration: Decoration,
    pub layer_rule: Vec<LayerRule>,
    pub window_rule: Vec<WindowRule>,
    pub idle: Idle,
    pub spawn: Vec<Spawn>,
}

#[derive(Debug, Clone, Deserialize, Default)]
#[serde(default)]
pub struct Input {
    pub keyboard: Keyboard,
    pub touchpad: Touchpad,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Keyboard {
    pub layout: String,
    pub options: String,
}

impl Default for Keyboard {
    fn default() -> Self {
        Self {
            layout: "us,ua".into(),
            options: "compose:rctrl".into(),
        }
    }
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Touchpad {
    pub natural_scroll: bool,
    pub tap: bool,
    pub click_method: String,
}

impl Default for Touchpad {
    fn default() -> Self {
        Self {
            natural_scroll: true,
            tap: true,
            click_method: "clickfinger".into(),
        }
    }
}

#[derive(Debug, Clone, Deserialize)]
pub struct Bind {
    pub keys: String,
    pub action: String,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Animations {
    pub enabled: bool,
    pub speed: f64,
}

impl Default for Animations {
    fn default() -> Self {
        Self {
            enabled: true,
            speed: 1.0,
        }
    }
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Blur {
    pub enabled: bool,
    pub passes: u32,
}

impl Default for Blur {
    fn default() -> Self {
        Self {
            enabled: true,
            passes: 3,
        }
    }
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Border {
    pub enabled: bool,
    pub width: u32,
    /// `#RRGGBB` or `#AARRGGBB`.
    pub color: String,
}

impl Default for Border {
    fn default() -> Self {
        Self {
            enabled: false,
            width: 2,
            color: "#007FFF".into(),
        }
    }
}

/// Window frame look: corner radius, translucent body, soft drop shadows (Figma node 248:305).
#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Decoration {
    /// Corner radius of window frames, in logical pixels. Maximized and fullscreen windows are square.
    pub radius: u32,
    pub shadow_radius: f32,
    pub shadow_spread: f32,
    pub shadow_offset_y: f32,
    pub shadow_color: String,
    /// A second, wider-spread shadow drawn together with the first (the Figma group shadow).
    pub outer_shadow_radius: f32,
    pub outer_shadow_spread: f32,
    pub outer_shadow_color: String,
    /// Fill of server-side titlebars (the app window body colour).
    pub titlebar_color: String,
    /// Titlebar title colour and window-control glyph colour.
    pub titlebar_text_color: String,
    /// Animations: window open/close/minimize/maximize and layer fade-in.
    pub open_ms: u32,
    pub close_ms: u32,
    pub minimize_ms: u32,
    pub maximize_ms: u32,
    pub layer_fade_ms: u32,
}

impl Default for Decoration {
    fn default() -> Self {
        Self {
            radius: 29,
            shadow_radius: 68.0,
            shadow_spread: 2.0,
            shadow_offset_y: 0.0,
            shadow_color: "#21000000".into(),
            outer_shadow_radius: 45.0,
            outer_shadow_spread: 1.0,
            outer_shadow_color: "#21000000".into(),
            titlebar_color: "#CCF6FBFF".into(),
            titlebar_text_color: "#1C1C1C".into(),
            open_ms: 180,
            close_ms: 140,
            minimize_ms: 220,
            maximize_ms: 200,
            layer_fade_ms: 150,
        }
    }
}

/// Parses `#RRGGBB` / `#AARRGGBB` into straight-alpha RGBA in 0..1.
pub fn parse_color(text: &str) -> [f32; 4] {
    let hex = text.trim().trim_start_matches('#');
    let Ok(v) = u32::from_str_radix(hex, 16) else {
        return [0.0, 0.0, 0.0, 1.0];
    };
    let (a, v) = if hex.len() > 6 { ((v >> 24) & 0xff, v) } else { (0xff, v) };
    let f = |shift: u32| ((v >> shift) & 0xff) as f32 / 255.0;
    [f(16), f(8), f(0), a as f32 / 255.0]
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct LayerRule {
    pub namespace: String,
    pub radius: u32,
    pub blur: bool,
    pub shadow: bool,
    pub shadow_radius: f32,
    pub shadow_spread: f32,
    pub shadow_offset_y: f32,
    pub shadow_color: String,
}

impl Default for LayerRule {
    fn default() -> Self {
        Self {
            namespace: String::new(),
            radius: 16,
            blur: false,
            shadow: false,
            shadow_radius: 32.0,
            shadow_spread: 0.0,
            shadow_offset_y: 8.0,
            shadow_color: "#40000000".into(),
        }
    }
}

#[derive(Debug, Clone, Deserialize, Default)]
#[serde(default)]
pub struct WindowRule {
    pub app_id: String,
    pub blur: bool,
    pub opacity: Option<f64>,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(default)]
pub struct Idle {
    pub dpms_timeout: u32,
}

impl Default for Idle {
    fn default() -> Self {
        Self { dpms_timeout: 600 }
    }
}

#[derive(Debug, Clone, Deserialize)]
pub struct Spawn {
    pub command: String,
}

impl Config {
    /// The shipped default configuration.
    pub fn builtin() -> Self {
        toml::from_str(DEFAULT_TOML).expect("shipped config/compositor.toml must parse")
    }

    pub fn path() -> PathBuf {
        let base = std::env::var_os("XDG_CONFIG_HOME")
            .map(PathBuf::from)
            .or_else(|| std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".config")))
            .unwrap_or_else(|| PathBuf::from("."));
        base.join("lunaria").join("compositor.toml")
    }

    /// Writes the shipped default to the user config path if nothing is there yet.
    pub fn install_default_if_missing() {
        let path = Self::path();
        if path.exists() {
            return;
        }
        if let Some(dir) = path.parent()
            && let Err(err) = std::fs::create_dir_all(dir)
        {
            tracing::warn!(%err, "cannot create config dir");
            return;
        }
        if let Err(err) = std::fs::write(&path, DEFAULT_TOML) {
            tracing::warn!(%err, "cannot install default config");
        }
    }

    /// Loads the user config; a missing or broken file falls back to the shipped default.
    pub fn load() -> Self {
        let path = Self::path();
        match std::fs::read_to_string(&path) {
            Ok(text) => match toml::from_str(&text) {
                Ok(cfg) => cfg,
                Err(err) => {
                    tracing::error!(%err, path = %path.display(), "invalid config, using defaults");
                    Self::builtin()
                }
            },
            Err(_) => Self::builtin(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_file_parses() {
        let cfg = Config::builtin();
        assert_eq!(cfg.input.keyboard.layout, "us,ua");
        assert!(cfg.bind.iter().any(|b| b.keys == "Alt+Tab"));
        assert_eq!(cfg.spawn.len(), 2);
        assert_eq!(cfg.decoration.radius, 29);
        let bar = cfg.layer_rule.iter().find(|r| r.namespace == "lunaria-taskbar").unwrap();
        assert_eq!((bar.radius, bar.shadow_radius), (23, 9.0));
        assert_eq!(parse_color("#21000000"), [0.0, 0.0, 0.0, 33.0 / 255.0]);
    }
}
