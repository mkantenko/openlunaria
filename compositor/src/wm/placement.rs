//! Where new windows go.

use smithay::utils::{Logical, Point, Rectangle, Size};

const CASCADE_STEP: i32 = 32;

/// Centres a new window in `usable`, shifted by a cascade offset per already-open window and
/// clamped so the window stays inside the usable area (top-left wins if it does not fit).
pub fn place_new_window(
    usable: Rectangle<i32, Logical>,
    size: Size<i32, Logical>,
    open_windows: usize,
) -> Point<i32, Logical> {
    let steps = (open_windows % 8) as i32;
    let centred_x = usable.loc.x + (usable.size.w - size.w) / 2 + steps * CASCADE_STEP;
    let centred_y = usable.loc.y + (usable.size.h - size.h) / 2 + steps * CASCADE_STEP;
    let max_x = usable.loc.x + usable.size.w - size.w;
    let max_y = usable.loc.y + usable.size.h - size.h;
    let x = centred_x.min(max_x).max(usable.loc.x);
    let y = centred_y.min(max_y).max(usable.loc.y);
    (x, y).into()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stays_inside_usable_area() {
        // 1920x1080 output minus a 64px bottom exclusive zone.
        let usable = Rectangle::new((0, 0).into(), (1920, 1016).into());
        for n in 0..20 {
            for size in [(800, 600), (1920, 1016), (2400, 1400), (50, 50)] {
                let p = place_new_window(usable, size.into(), n);
                assert!(p.x >= 0 && p.y >= 0, "{p:?}");
                if size.0 <= 1920 && size.1 <= 1016 {
                    assert!(p.x + size.0 <= 1920 && p.y + size.1 <= 1016, "{n} {size:?} -> {p:?}");
                }
            }
        }
    }
}
