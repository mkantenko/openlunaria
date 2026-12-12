//! Server-side titlebars: a CPU-rasterised strip (title in DM Sans, window controls from the
//! exported Figma icons) that is uploaded as a texture and redrawn only when its inputs change.

use resvg::{tiny_skia, usvg};
use smithay::utils::{Logical, Point, Rectangle};
use ttf_parser::{Face, GlyphId, OutlineBuilder, Tag};

use crate::wm::grabs::ResizeEdge;

/// Height of the titlebar strip: the 44px control pill plus 6px above and below (Figma 248:305).
pub const TITLE_H: i32 = 56;
/// Distance from the frame edge, inside and outside, that grabs a resize.
pub const EDGE: i32 = 6;

const PILL_W: f32 = 146.0;
const PILL_H: f32 = 44.0;
const PILL_MARGIN: f32 = 12.0;
const ICON: f32 = 22.0;
const ICON_STEP: f32 = ICON + 29.0;
const HOVER_R: f32 = 18.0;
const TITLE_X: f32 = 24.0;
const TITLE_PX: f32 = 22.0;

const FONT: &[u8] = include_bytes!("../../../assets/fonts/DMSans-VF.ttf");
const ICON_MIN: &str = include_str!("../../../assets/icons/ui/window-minimize.svg");
const ICON_MAX: &str = include_str!("../../../assets/icons/ui/window-maximize.svg");
const ICON_CLOSE: &str = include_str!("../../../assets/icons/ui/window-close.svg");

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Button {
    Minimize,
    Maximize,
    Close,
}

const BUTTONS: [Button; 3] = [Button::Minimize, Button::Maximize, Button::Close];

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Hit {
    Button(Button),
    Titlebar,
    Edge(ResizeEdge),
}

/// Everything the titlebar image depends on; the strip is redrawn when this changes.
#[derive(Debug, Clone, PartialEq)]
pub struct TitleKey {
    pub width: i32,
    pub title: String,
    pub hover: Option<Button>,
    pub focused: bool,
    pub radius: u32,
    pub fill: [f32; 4],
    pub text: [f32; 4],
}

fn button_center(width: i32, index: usize) -> (f32, f32) {
    let x0 = width as f32 - PILL_MARGIN - PILL_W;
    (x0 + 11.0 + ICON / 2.0 + index as f32 * ICON_STEP, TITLE_H as f32 / 2.0)
}

/// What a point inside or just around a server-side frame (titlebar included) grabs.
pub fn hit_test(frame: Rectangle<i32, Logical>, pos: Point<f64, Logical>, maximized: bool) -> Option<Hit> {
    let grow = if maximized { 0 } else { EDGE };
    let outer = Rectangle::new(
        (frame.loc.x - grow, frame.loc.y - grow).into(),
        (frame.size.w + 2 * grow, frame.size.h + 2 * grow).into(),
    );
    if !outer.to_f64().contains(pos) {
        return None;
    }
    let (rx, ry) = (pos.x - frame.loc.x as f64, pos.y - frame.loc.y as f64);
    if !maximized {
        let mut edges = ResizeEdge::empty();
        if rx < EDGE as f64 {
            edges |= ResizeEdge::LEFT;
        } else if rx >= (frame.size.w - EDGE) as f64 {
            edges |= ResizeEdge::RIGHT;
        }
        if ry < EDGE as f64 {
            edges |= ResizeEdge::TOP;
        } else if ry >= (frame.size.h - EDGE) as f64 {
            edges |= ResizeEdge::BOTTOM;
        }
        if !edges.is_empty() {
            return Some(Hit::Edge(edges));
        }
    }
    if ry < 0.0 || ry >= TITLE_H as f64 || rx < 0.0 || rx >= frame.size.w as f64 {
        return None;
    }
    for (i, b) in BUTTONS.iter().enumerate() {
        let (cx, cy) = button_center(frame.size.w, i);
        let reach = HOVER_R as f64 + 4.0;
        if (rx - cx as f64).abs() < reach && (ry - cy as f64).abs() < reach {
            return Some(Hit::Button(*b));
        }
    }
    Some(Hit::Titlebar)
}

pub fn rounded_rect(x: f32, y: f32, w: f32, h: f32, r: [f32; 4]) -> Option<tiny_skia::Path> {
    const K: f32 = 0.552_284_75;
    let [tl, tr, br, bl] = r.map(|v| v.min(w / 2.0).min(h / 2.0).max(0.0));
    let mut pb = tiny_skia::PathBuilder::new();
    pb.move_to(x + tl, y);
    pb.line_to(x + w - tr, y);
    pb.cubic_to(x + w - tr + tr * K, y, x + w, y + tr - tr * K, x + w, y + tr);
    pb.line_to(x + w, y + h - br);
    pb.cubic_to(x + w, y + h - br + br * K, x + w - br + br * K, y + h, x + w - br, y + h);
    pb.line_to(x + bl, y + h);
    pb.cubic_to(x + bl - bl * K, y + h, x, y + h - bl + bl * K, x, y + h - bl);
    pb.line_to(x, y + tl);
    pb.cubic_to(x, y + tl - tl * K, x + tl - tl * K, y, x + tl, y);
    pb.close();
    pb.finish()
}

fn paint(c: [f32; 4]) -> tiny_skia::Paint<'static> {
    let mut p = tiny_skia::Paint::default();
    p.set_color(tiny_skia::Color::from_rgba(c[0], c[1], c[2], c[3]).unwrap_or(tiny_skia::Color::BLACK));
    p.anti_alias = true;
    p
}

/// Renders an SVG icon of the exported set, tinted with `color`, into a `ICON`-sized pixmap.
fn icon(svg: &str, color: [f32; 4]) -> Option<tiny_skia::Pixmap> {
    let tree = usvg::Tree::from_str(svg, &usvg::Options::default()).ok()?;
    let side = ICON.ceil() as u32;
    let mut pixmap = tiny_skia::Pixmap::new(side, side)?;
    let k = ICON / tree.size().width().max(1.0);
    resvg::render(&tree, tiny_skia::Transform::from_scale(k, k), &mut pixmap.as_mut());
    for px in pixmap.pixels_mut() {
        // The source glyphs are black: keep only their coverage and tint it.
        let a = px.alpha() as f32 / 255.0 * color[3];
        let (r, g, b) = ((color[0] * a * 255.0) as u8, (color[1] * a * 255.0) as u8, (color[2] * a * 255.0) as u8);
        *px = tiny_skia::PremultipliedColorU8::from_rgba(r, g, b, (a * 255.0) as u8)
            .unwrap_or(tiny_skia::PremultipliedColorU8::TRANSPARENT);
    }
    Some(pixmap)
}

struct Outline(tiny_skia::PathBuilder);

impl OutlineBuilder for Outline {
    fn move_to(&mut self, x: f32, y: f32) {
        self.0.move_to(x, y);
    }
    fn line_to(&mut self, x: f32, y: f32) {
        self.0.line_to(x, y);
    }
    fn quad_to(&mut self, x1: f32, y1: f32, x: f32, y: f32) {
        self.0.quad_to(x1, y1, x, y);
    }
    fn curve_to(&mut self, x1: f32, y1: f32, x2: f32, y2: f32, x: f32, y: f32) {
        self.0.cubic_to(x1, y1, x2, y2, x, y);
    }
    fn close(&mut self) {
        self.0.close();
    }
}

/// Draws `text` (SemiBold DM Sans, `TITLE_PX`) with its baseline-centred box starting at `x`,
/// ellipsised to `max_w`.
fn draw_text(pixmap: &mut tiny_skia::Pixmap, text: &str, x: f32, max_w: f32, color: [f32; 4]) {
    let Ok(mut face) = Face::parse(FONT, 0) else { return };
    let _ = face.set_variation(Tag::from_bytes(b"wght"), 600.0);
    let _ = face.set_variation(Tag::from_bytes(b"opsz"), TITLE_PX.clamp(9.0, 40.0));
    let scale = TITLE_PX / face.units_per_em() as f32;
    let advance = |g: GlyphId| face.glyph_hor_advance(g).unwrap_or(0) as f32 * scale;
    let glyph = |c: char| face.glyph_index(c).unwrap_or(GlyphId(0));

    let ellipsis = glyph('…');
    let ellipsis_w = advance(ellipsis);
    let total: f32 = text.chars().map(|c| advance(glyph(c))).sum();
    let mut shown: Vec<(GlyphId, f32)> = Vec::new();
    let mut pen = 0.0;
    if total <= max_w {
        for c in text.chars() {
            let g = glyph(c);
            shown.push((g, pen));
            pen += advance(g);
        }
    } else {
        for c in text.chars() {
            let g = glyph(c);
            if pen + advance(g) + ellipsis_w > max_w {
                break;
            }
            shown.push((g, pen));
            pen += advance(g);
        }
        shown.push((ellipsis, pen));
    }

    // Vertically centre the cap-height box on the strip.
    let cap = face.capital_height().unwrap_or((face.ascender() as f32 * 0.7) as i16) as f32 * scale;
    let baseline = TITLE_H as f32 / 2.0 + cap / 2.0;
    let paint = paint(color);
    for (g, dx) in shown {
        let mut outline = Outline(tiny_skia::PathBuilder::new());
        if face.outline_glyph(g, &mut outline).is_none() {
            continue;
        }
        let Some(path) = outline.0.finish() else { continue };
        let transform = tiny_skia::Transform::from_row(scale, 0.0, 0.0, -scale, x + dx, baseline);
        pixmap.fill_path(&path, &paint, tiny_skia::FillRule::Winding, transform, None);
    }
}

/// Rasterises the titlebar strip; returns premultiplied RGBA bytes.
pub fn render(key: &TitleKey) -> Option<Vec<u8>> {
    let (w, h) = (key.width.max(1) as u32, TITLE_H as u32);
    let mut pixmap = tiny_skia::Pixmap::new(w, h)?;
    let r = key.radius as f32;
    let body = rounded_rect(0.0, 0.0, w as f32, h as f32, [r, r, 0.0, 0.0])?;
    pixmap.fill_path(&body, &paint(key.fill), tiny_skia::FillRule::Winding, tiny_skia::Transform::identity(), None);

    let mut text = key.text;
    if !key.focused {
        text[3] *= 0.55;
    }
    let pill_x = w as f32 - PILL_MARGIN - PILL_W;
    let max_title = (pill_x - TITLE_X - 16.0).max(0.0);
    draw_text(&mut pixmap, &key.title, TITLE_X, max_title, text);

    let pill = rounded_rect(pill_x, (h as f32 - PILL_H) / 2.0, PILL_W, PILL_H, [PILL_H / 2.0; 4])?;
    pixmap.fill_path(&pill, &paint([1.0, 1.0, 1.0, 1.0]), tiny_skia::FillRule::Winding, tiny_skia::Transform::identity(), None);

    for (i, (button, svg)) in BUTTONS.iter().zip([ICON_MIN, ICON_MAX, ICON_CLOSE]).enumerate() {
        let (cx, cy) = button_center(key.width, i);
        let hovered = key.hover == Some(*button);
        let close = *button == Button::Close;
        if hovered {
            let bg = if close { [1.0, 0.271, 0.227, 1.0] } else { [0.11, 0.11, 0.11, 0.10] };
            if let Some(circle) = rounded_rect(cx - HOVER_R, cy - HOVER_R, HOVER_R * 2.0, HOVER_R * 2.0, [HOVER_R; 4]) {
                pixmap.fill_path(&circle, &paint(bg), tiny_skia::FillRule::Winding, tiny_skia::Transform::identity(), None);
            }
        }
        let tint = if hovered && close { [1.0, 1.0, 1.0, 1.0] } else { [text[0], text[1], text[2], 1.0] };
        if let Some(glyph) = icon(svg, tint) {
            pixmap.draw_pixmap(
                (cx - ICON / 2.0).round() as i32,
                (cy - ICON / 2.0).round() as i32,
                glyph.as_ref(),
                &tiny_skia::PixmapPaint::default(),
                tiny_skia::Transform::identity(),
                None,
            );
        }
    }
    Some(pixmap.take())
}
