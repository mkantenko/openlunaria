//! Soft drop shadows (two Gaussian layers) behind a rounded frame, drawn by a pixel shader.

use smithay::{
    backend::renderer::{
        element::Kind,
        gles::{GlesError, GlesPixelProgram, GlesRenderer, Uniform, UniformName, UniformType, element::PixelShaderElement},
    },
    utils::{Logical, Rectangle},
};

const SHADER: &str = include_str!("shaders/shadow.frag");

pub fn compile(renderer: &mut GlesRenderer) -> Result<GlesPixelProgram, GlesError> {
    renderer.compile_custom_pixel_shader(
        SHADER,
        &[
            UniformName::new("frame", UniformType::_4f),
            UniformName::new("radius", UniformType::_1f),
            UniformName::new("par1", UniformType::_3f),
            UniformName::new("col1", UniformType::_4f),
            UniformName::new("par2", UniformType::_3f),
            UniformName::new("col2", UniformType::_4f),
        ],
    )
}

/// One Gaussian shadow layer.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Layer {
    pub blur: f32,
    pub spread: f32,
    pub offset_y: f32,
    pub color: [f32; 4],
}

impl Layer {
    pub const NONE: Layer = Layer { blur: 0.0, spread: 0.0, offset_y: 0.0, color: [0.0; 4] };

    /// How far the shadow reaches past the frame (about three sigma).
    fn reach(&self) -> f32 {
        if self.color[3] <= 0.0 {
            return 0.0;
        }
        self.blur * 1.5 + self.spread.max(0.0) + self.offset_y.abs()
    }
}

/// Everything that decides how a frame's shadow looks.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Params {
    pub frame: Rectangle<i32, Logical>,
    pub radius: f32,
    pub layers: [Layer; 2],
    pub alpha: f32,
}

pub fn element(program: &GlesPixelProgram, p: &Params) -> PixelShaderElement {
    let reach = p.layers.iter().map(Layer::reach).fold(0.0, f32::max).ceil() as i32;
    let area = Rectangle::new(
        (p.frame.loc.x - reach, p.frame.loc.y - reach).into(),
        (p.frame.size.w + 2 * reach, p.frame.size.h + 2 * reach).into(),
    );
    let [a, b] = p.layers;
    PixelShaderElement::new(
        program.clone(),
        area,
        None,
        p.alpha,
        vec![
            Uniform::new("frame", [reach as f32, reach as f32, p.frame.size.w as f32, p.frame.size.h as f32]),
            Uniform::new("radius", p.radius),
            Uniform::new("par1", [a.blur, a.spread, a.offset_y]),
            Uniform::new("col1", a.color),
            Uniform::new("par2", [b.blur, b.spread, b.offset_y]),
            Uniform::new("col2", b.color),
        ],
        Kind::Unspecified,
    )
}
