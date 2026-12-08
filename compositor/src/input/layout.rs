//! Keyboard layout bookkeeping: names, short labels and the per-application memory.

use std::collections::HashMap;

/// Remembers which layout index each application (by app_id) last used.
#[derive(Debug, Default)]
pub struct PerAppLayouts {
    by_app: HashMap<String, usize>,
}

impl PerAppLayouts {
    pub fn remember(&mut self, app_id: &str, index: usize) {
        self.by_app.insert(app_id.to_owned(), index);
    }

    /// Layout to activate when `app_id` gains focus (the first layout for apps not seen yet).
    pub fn index_for(&self, app_id: &str) -> usize {
        self.by_app.get(app_id).copied().unwrap_or(0)
    }
}

pub fn short_label(layout: &str) -> String {
    let code = layout.split('(').next().unwrap_or(layout).trim();
    match code {
        "us" | "gb" | "au" | "ca" => "EN".into(),
        "ua" => "UK".into(),
        other => other.to_uppercase(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn restores_index_per_app() {
        let mut l = PerAppLayouts::default();
        l.remember("firefox", 1);
        l.remember("konsole", 0);
        assert_eq!(l.index_for("firefox"), 1);
        assert_eq!(l.index_for("konsole"), 0);
        assert_eq!(l.index_for("never-seen"), 0);
        assert_eq!(short_label("ua"), "UK");
    }
}
