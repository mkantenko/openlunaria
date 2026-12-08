//! Keybind parsing (`"Alt+Shift+Tab"`) and the action vocabulary of `[[bind]]` entries.

use std::fmt;

use smithay::input::keyboard::{Keysym, keysyms, xkb};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct Mods {
    pub ctrl: bool,
    pub alt: bool,
    pub shift: bool,
    pub logo: bool,
}

impl Mods {
    pub fn from_state(m: &smithay::input::keyboard::ModifiersState) -> Self {
        Self {
            ctrl: m.ctrl,
            alt: m.alt,
            shift: m.shift,
            logo: m.logo,
        }
    }
}

/// `key == None` means "a lone tap of the modifier in `mods`" (e.g. plain `Super`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Keybind {
    pub mods: Mods,
    pub key: Option<Keysym>,
}

pub fn parse(spec: &str) -> Result<Keybind, String> {
    let mut mods = Mods::default();
    let mut key: Option<Keysym> = None;
    for part in spec.split('+').map(str::trim) {
        match part.to_ascii_lowercase().as_str() {
            "ctrl" | "control" => mods.ctrl = true,
            "alt" => mods.alt = true,
            "shift" => mods.shift = true,
            "super" | "logo" | "meta" => mods.logo = true,
            _ => {
                if key.is_some() {
                    return Err(format!("more than one key in {spec:?}"));
                }
                let sym = xkb::keysym_from_name(part, xkb::KEYSYM_CASE_INSENSITIVE);
                if sym.raw() == keysyms::KEY_NoSymbol {
                    return Err(format!("unknown key {part:?} in {spec:?}"));
                }
                key = Some(sym);
            }
        }
    }
    if key.is_none() && [mods.ctrl, mods.alt, mods.shift, mods.logo].iter().filter(|m| **m).count() != 1 {
        return Err(format!("{spec:?} needs a key or exactly one lone modifier"));
    }
    Ok(Keybind { mods, key })
}

impl fmt::Display for Keybind {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        let mut parts: Vec<String> = Vec::new();
        if self.mods.ctrl {
            parts.push("Ctrl".into());
        }
        if self.mods.alt {
            parts.push("Alt".into());
        }
        if self.mods.shift {
            parts.push("Shift".into());
        }
        if self.mods.logo {
            parts.push("Super".into());
        }
        if let Some(key) = self.key {
            let name = xkb::keysym_get_name(key);
            parts.push(if name.chars().count() == 1 { name.to_uppercase() } else { name });
        }
        f.write_str(&parts.join("+"))
    }
}

/// The modifier a keysym represents when pressed on its own.
pub fn modifier_of(sym: Keysym) -> Option<Mods> {
    let mut m = Mods::default();
    match sym.raw() {
        keysyms::KEY_Super_L | keysyms::KEY_Super_R | keysyms::KEY_Meta_L | keysyms::KEY_Meta_R => m.logo = true,
        keysyms::KEY_Alt_L | keysyms::KEY_Alt_R => m.alt = true,
        keysyms::KEY_Control_L | keysyms::KEY_Control_R => m.ctrl = true,
        keysyms::KEY_Shift_L | keysyms::KEY_Shift_R => m.shift = true,
        _ => return None,
    }
    Some(m)
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Builtin {
    Close,
    Maximize,
    Minimize,
    LayoutNext,
    LayoutLast,
    Quit,
    ReloadConfig,
    VolumeUp,
    VolumeDown,
    VolumeMute,
    BrightnessUp,
    BrightnessDown,
    MediaPlayPause,
    MediaNext,
    MediaPrev,
}

impl Builtin {
    pub fn from_name(name: &str) -> Option<Self> {
        Some(match name {
            "close" => Self::Close,
            "maximize" => Self::Maximize,
            "minimize" => Self::Minimize,
            "layout_next" => Self::LayoutNext,
            "layout_last" => Self::LayoutLast,
            "quit" => Self::Quit,
            "reload_config" => Self::ReloadConfig,
            "volume_up" => Self::VolumeUp,
            "volume_down" => Self::VolumeDown,
            "volume_mute" => Self::VolumeMute,
            "brightness_up" => Self::BrightnessUp,
            "brightness_down" => Self::BrightnessDown,
            "media_play_pause" => Self::MediaPlayPause,
            "media_next" => Self::MediaNext,
            "media_prev" => Self::MediaPrev,
            _ => return None,
        })
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Action {
    Shell(String),
    Spawn(String),
    Builtin(Builtin),
}

impl Action {
    pub fn parse(value: &str) -> Result<Self, String> {
        if let Some(name) = value.strip_prefix("shell:") {
            Ok(Self::Shell(name.to_owned()))
        } else if let Some(cmd) = value.strip_prefix("spawn:") {
            Ok(Self::Spawn(cmd.to_owned()))
        } else {
            Builtin::from_name(value)
                .map(Self::Builtin)
                .ok_or_else(|| format!("unknown action {value:?}"))
        }
    }
}

#[derive(Debug, Default)]
pub struct BindTable {
    binds: Vec<(Keybind, Action)>,
}

impl BindTable {
    pub fn from_config(binds: &[crate::config::Bind]) -> Self {
        let mut table = Self::default();
        for b in binds {
            match (parse(&b.keys), Action::parse(&b.action)) {
                (Ok(k), Ok(a)) => table.binds.push((k, a)),
                (k, a) => tracing::warn!(keys = %b.keys, action = %b.action, ?k, ?a, "ignoring bad bind"),
            }
        }
        table
    }

    pub fn lookup(&self, mods: Mods, key: Keysym) -> Option<&Action> {
        self.binds
            .iter()
            .find(|(k, _)| k.key == Some(key) && k.mods == mods)
            .map(|(_, a)| a)
    }

    pub fn lookup_tap(&self, modifier: Mods) -> Option<&Action> {
        self.binds
            .iter()
            .find(|(k, _)| k.key.is_none() && k.mods == modifier)
            .map(|(_, a)| a)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parse_round_trip() {
        let kb = parse("Alt+Shift+Tab").unwrap();
        assert!(kb.mods.alt && kb.mods.shift && !kb.mods.ctrl && !kb.mods.logo);
        assert_eq!(kb.to_string(), "Alt+Shift+Tab");
        assert_eq!(parse(&kb.to_string()).unwrap(), kb);
        assert_eq!(parse("Super").unwrap().key, None);
    }
}
