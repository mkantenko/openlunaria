//! Window and layer animations: open, minimize / restore, maximize tween, close ghost.

use std::time::{Duration, Instant};

use smithay::{
    backend::renderer::{element::Id, gles::GlesTexture},
    utils::{Logical, Point, Rectangle, Size},
};

use crate::state::LunariaState;

pub fn ease_out(t: f64) -> f64 {
    let u = 1.0 - t.clamp(0.0, 1.0);
    1.0 - u * u * u
}

fn lerp(a: f64, b: f64, t: f64) -> f64 {
    a + (b - a) * t
}

fn center(r: Rectangle<f64, Logical>) -> Point<f64, Logical> {
    (r.loc.x + r.size.w / 2.0, r.loc.y + r.size.h / 2.0).into()
}

#[derive(Debug, Clone, Copy)]
pub enum Kind {
    /// Scale 0.9 to 1 with a fade in.
    Open,
    /// Grow from `from` (the taskbar icon) back to the window's frame.
    Restore { from: Rectangle<f64, Logical> },
    /// Morph from the frame the window had (`from`) to the frame it has now.
    Tween { from: Rectangle<f64, Logical> },
}

#[derive(Debug, Clone, Copy)]
pub struct WinAnim {
    pub kind: Kind,
    pub start: Instant,
    pub dur: Duration,
}

impl WinAnim {
    pub fn new(kind: Kind, dur: Duration) -> Self {
        Self { kind, start: Instant::now(), dur }
    }

    fn t(&self, now: Instant) -> f64 {
        if self.dur.is_zero() {
            return 1.0;
        }
        now.saturating_duration_since(self.start).as_secs_f64() / self.dur.as_secs_f64()
    }

    pub fn done(&self, now: Instant) -> bool {
        self.t(now) >= 1.0
    }

    /// How the window's frame (global coordinates, as laid out now) is drawn at `now`.
    pub fn xform(&self, frame: Rectangle<f64, Logical>, now: Instant) -> Xform {
        let p = ease_out(self.t(now));
        let c = center(frame);
        match self.kind {
            Kind::Open => {
                let s = lerp(0.9, 1.0, p);
                Xform { scale: (s, s), from_center: c, to_center: c, alpha: p as f32 }
            }
            Kind::Restore { from } | Kind::Tween { from } => {
                let fc = center(from);
                let ratio = |a: f64, b: f64| if b > 0.0 { a / b } else { 1.0 };
                let alpha = if matches!(self.kind, Kind::Restore { .. }) { 0.3 + 0.7 * p as f32 } else { 1.0 };
                Xform {
                    scale: (lerp(ratio(from.size.w, frame.size.w), 1.0, p), lerp(ratio(from.size.h, frame.size.h), 1.0, p)),
                    from_center: c,
                    to_center: (lerp(fc.x, c.x, p), lerp(fc.y, c.y, p)).into(),
                    alpha,
                }
            }
        }
    }
}

/// A scale about a centre that also moves the centre, plus an opacity.
#[derive(Debug, Clone, Copy)]
pub struct Xform {
    pub scale: (f64, f64),
    pub from_center: Point<f64, Logical>,
    pub to_center: Point<f64, Logical>,
    pub alpha: f32,
}

impl Xform {
    pub fn identity() -> Self {
        Self { scale: (1.0, 1.0), from_center: (0.0, 0.0).into(), to_center: (0.0, 0.0).into(), alpha: 1.0 }
    }

    pub fn point(&self, p: Point<f64, Logical>) -> Point<f64, Logical> {
        (
            self.to_center.x + (p.x - self.from_center.x) * self.scale.0,
            self.to_center.y + (p.y - self.from_center.y) * self.scale.1,
        )
            .into()
    }

    pub fn rect(&self, r: Rectangle<f64, Logical>) -> Rectangle<f64, Logical> {
        Rectangle::new(self.point(r.loc), (r.size.w * self.scale.0, r.size.h * self.scale.1).into())
    }
}

/// The last picture of a window that is gone (closed or minimized) shrinking and fading away.
pub struct Ghost {
    pub id: Id,
    pub texture: GlesTexture,
    /// Size of the picture (the frame when it was taken).
    pub size: Size<i32, Logical>,
    pub from: Rectangle<f64, Logical>,
    pub to: Rectangle<f64, Logical>,
    pub alpha_to: f32,
    pub start: Instant,
    pub dur: Duration,
}

impl Ghost {
    pub fn done(&self, now: Instant) -> bool {
        now.saturating_duration_since(self.start) >= self.dur
    }

    /// Current rectangle and opacity.
    pub fn at(&self, now: Instant) -> (Rectangle<f64, Logical>, f32) {
        let t = if self.dur.is_zero() {
            1.0
        } else {
            now.saturating_duration_since(self.start).as_secs_f64() / self.dur.as_secs_f64()
        };
        let p = ease_out(t);
        let rect = Rectangle::new(
            (lerp(self.from.loc.x, self.to.loc.x, p), lerp(self.from.loc.y, self.to.loc.y, p)).into(),
            (lerp(self.from.size.w, self.to.size.w, p), lerp(self.from.size.h, self.to.size.h, p)).into(),
        );
        (rect, 1.0 + (self.alpha_to - 1.0) * p as f32)
    }
}

impl LunariaState {
    /// `ms` as a duration with the configured speed applied; `None` when animations are off.
    pub fn anim_duration(&self, ms: u32) -> Option<Duration> {
        let a = &self.config.animations;
        if !a.enabled || ms == 0 || a.speed <= 0.0 {
            return None;
        }
        Some(Duration::from_secs_f64(ms as f64 / 1000.0 / a.speed))
    }

    /// Where a minimized window shrinks to / grows from.
    pub fn minimize_target(&self, id: crate::wm::WindowId) -> Rectangle<f64, Logical> {
        if let Some(r) = self.wm.get(id).and_then(|m| m.minimize_rect) {
            return r.to_f64();
        }
        let out = self.output_rect();
        Rectangle::new(
            ((out.loc.x + out.size.w / 2 - 24) as f64, (out.loc.y + out.size.h - 56) as f64).into(),
            (48.0, 48.0).into(),
        )
    }

    pub fn start_window_anim(&mut self, id: crate::wm::WindowId, kind: Kind, ms: u32) {
        let Some(dur) = self.anim_duration(ms) else { return };
        if let Some(m) = self.wm.get_mut(id) {
            m.anim = Some(WinAnim::new(kind, dur));
        }
    }

    /// Frame (titlebar included) of a window in global coordinates, as a float rectangle.
    pub fn frame_f64(&self, id: crate::wm::WindowId) -> Option<Rectangle<f64, Logical>> {
        self.frame_rect(id).map(|r| r.to_f64())
    }

    pub fn add_ghost(
        &mut self,
        id: crate::wm::WindowId,
        to: Rectangle<f64, Logical>,
        alpha_to: f32,
        ms: u32,
    ) {
        let Some(dur) = self.anim_duration(ms) else { return };
        let Some(from) = self.frame_f64(id) else { return };
        let Some((texture, size)) = self.snapshot_window(id) else { return };
        self.wm.ghosts.push(Ghost {
            id: Id::new(),
            texture,
            size,
            from,
            to,
            alpha_to,
            start: Instant::now(),
            dur,
        });
    }
}
