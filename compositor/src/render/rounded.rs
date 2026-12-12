//! Rounded-corner clipping of surface textures with a custom texture shader.

use smithay::{
    backend::renderer::{
        Texture,
        element::{
            Element, Id, Kind, RenderElement, UnderlyingStorage,
            surface::{WaylandSurfaceRenderElement, WaylandSurfaceTexture},
        },
        gles::{
            GlesError, GlesFrame, GlesRenderer, GlesTexProgram, Uniform, UniformName, UniformType,
        },
        utils::{CommitCounter, DamageSet, OpaqueRegions},
    },
    utils::{Buffer, Physical, Point, Rectangle, Scale, Transform, user_data::UserDataMap},
};

const SHADER: &str = include_str!("shaders/clip.frag");

pub fn compile(renderer: &mut GlesRenderer) -> Result<GlesTexProgram, GlesError> {
    renderer.compile_custom_texture_shader(
        SHADER,
        &[
            UniformName::new("uv_a", UniformType::_2f),
            UniformName::new("uv_b", UniformType::_2f),
            UniformName::new("clip_rect", UniformType::_4f),
            UniformName::new("clip_radius", UniformType::_1f),
        ],
    )
}

/// A surface element drawn through the rounded-rectangle mask of `clip` (output pixels).
pub struct ClippedSurface {
    inner: WaylandSurfaceRenderElement<GlesRenderer>,
    program: GlesTexProgram,
    clip: Rectangle<i32, Physical>,
    radius: f32,
}

impl ClippedSurface {
    pub fn new(
        inner: WaylandSurfaceRenderElement<GlesRenderer>,
        program: GlesTexProgram,
        clip: Rectangle<i32, Physical>,
        radius: f32,
    ) -> Self {
        Self { inner, program, clip, radius }
    }
}

impl Element for ClippedSurface {
    fn id(&self) -> &Id {
        self.inner.id()
    }

    fn current_commit(&self) -> CommitCounter {
        self.inner.current_commit()
    }

    fn location(&self, scale: Scale<f64>) -> Point<i32, Physical> {
        self.inner.location(scale)
    }

    fn src(&self) -> Rectangle<f64, Buffer> {
        self.inner.src()
    }

    fn transform(&self) -> Transform {
        self.inner.transform()
    }

    fn geometry(&self, scale: Scale<f64>) -> Rectangle<i32, Physical> {
        self.inner.geometry(scale)
    }

    fn damage_since(&self, scale: Scale<f64>, commit: Option<CommitCounter>) -> DamageSet<i32, Physical> {
        self.inner.damage_since(scale, commit)
    }

    /// The masked corners are transparent, so nothing here may be treated as opaque.
    fn opaque_regions(&self, _scale: Scale<f64>) -> OpaqueRegions<i32, Physical> {
        OpaqueRegions::default()
    }

    fn alpha(&self) -> f32 {
        self.inner.alpha()
    }

    fn kind(&self) -> Kind {
        self.inner.kind()
    }
}

impl RenderElement<GlesRenderer> for ClippedSurface {
    fn draw(
        &self,
        frame: &mut GlesFrame<'_, '_>,
        src: Rectangle<f64, Buffer>,
        dst: Rectangle<i32, Physical>,
        damage: &[Rectangle<i32, Physical>],
        opaque_regions: &[Rectangle<i32, Physical>],
        cache: Option<&UserDataMap>,
    ) -> Result<(), GlesError> {
        let transform = self.inner.transform();
        let WaylandSurfaceTexture::Texture(texture) = self.inner.texture() else {
            return self.inner.draw(frame, src, dst, damage, opaque_regions, cache);
        };
        let tex = texture.size();
        if transform != Transform::Normal || dst.size.is_empty() || tex.is_empty() {
            return self.inner.draw(frame, src, dst, damage, opaque_regions, cache);
        }
        // v_coords = uv_a + pixel * uv_b (see the vertex shader and `build_texture_mat`).
        let (tw, th) = (tex.w as f32, tex.h as f32);
        let (sx, sy) = (src.loc.x as f32, src.loc.y as f32);
        let (bx, by) = (
            src.size.w as f32 / dst.size.w as f32 / tw,
            src.size.h as f32 / dst.size.h as f32 / th,
        );
        let (a, b) = if texture.is_y_inverted() {
            ([sx / tw, 1.0 - sy / th], [bx, -by])
        } else {
            ([sx / tw, sy / th], [bx, by])
        };
        let rect = [
            (self.clip.loc.x - dst.loc.x) as f32,
            (self.clip.loc.y - dst.loc.y) as f32,
            self.clip.size.w as f32,
            self.clip.size.h as f32,
        ];
        frame.render_texture_from_to(
            texture,
            src,
            dst,
            damage,
            // The corner mask makes every pixel potentially translucent.
            &[],
            transform,
            self.inner.alpha(),
            Some(&self.program),
            &[
                Uniform::new("uv_a", a),
                Uniform::new("uv_b", b),
                Uniform::new("clip_rect", rect),
                Uniform::new("clip_radius", self.radius),
            ],
        )
    }

    fn underlying_storage(&self, renderer: &mut GlesRenderer) -> Option<UnderlyingStorage<'_>> {
        self.inner.underlying_storage(renderer)
    }
}
