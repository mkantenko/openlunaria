//! Optional accent ring around the focused window.

use smithay::{
    backend::renderer::{
        element::Kind,
        gles::{GlesError, GlesPixelProgram, GlesRenderer, Uniform, UniformName, UniformType, element::PixelShaderElement},
    },
    utils::{Logical, Rectangle},
};

const SHADER: &str = include_str!("shaders/border.frag");

pub fn compile(renderer: &mut GlesRenderer) -> Result<GlesPixelProgram, GlesError> {
    renderer.compile_custom_pixel_shader(
        SHADER,
        &[
            UniformName::new("frame", UniformType::_4f),
            UniformName::new("radius", UniformType::_1f),
            UniformName::new("width", UniformType::_1f),
            UniformName::new("color", UniformType::_4f),
        ],
    )
}

pub fn element(
    program: &GlesPixelProgram,
    frame: Rectangle<i32, Logical>,
    radius: f32,
    width: f32,
    color: [f32; 4],
    alpha: f32,
) -> PixelShaderElement {
    let reach = width.ceil() as i32 + 1;
    let area = Rectangle::new(
        (frame.loc.x - reach, frame.loc.y - reach).into(),
        (frame.size.w + 2 * reach, frame.size.h + 2 * reach).into(),
    );
    PixelShaderElement::new(
        program.clone(),
        area,
        None,
        alpha,
        vec![
            Uniform::new("frame", [reach as f32, reach as f32, frame.size.w as f32, frame.size.h as f32]),
            Uniform::new("radius", radius),
            Uniform::new("width", width),
            Uniform::new("color", color),
        ],
        Kind::Unspecified,
    )
}
