//! Rendering into client-provided buffers, for screen and window capture protocols.

use smithay::{
    backend::{
        allocator::{Fourcc, dmabuf::Dmabuf},
        renderer::{
            Bind, BufferType, ExportMem, Offscreen, TextureMapping, buffer_type,
            damage::OutputDamageTracker,
            element::{
                AsRenderElements, RenderElement,
                surface::WaylandSurfaceRenderElement,
            },
            gles::{GlesRenderer, GlesTexture},
        },
    },
    desktop::{
        Space, Window,
        space::{SpaceRenderElements, space_render_elements},
    },
    output::Output,
    reexports::wayland_server::protocol::{wl_buffer::WlBuffer, wl_shm},
    utils::{Buffer, Physical, Rectangle, Scale, Size, Transform},
    wayland::{
        dmabuf::get_dmabuf,
        session_lock::LockSurface,
        shm::{BufferData, with_buffer_contents_mut},
    },
};

smithay::backend::renderer::element::render_elements! {
    /// Everything a capture of an output can contain.
    pub CaptureElement<=GlesRenderer>;
    Surface = WaylandSurfaceRenderElement<GlesRenderer>,
    Space = SpaceRenderElements<GlesRenderer, WaylandSurfaceRenderElement<GlesRenderer>>,
}

type Element = CaptureElement;

/// Surface-tree elements of the live lock surfaces, each at its output's origin.
pub fn lock_elements(
    renderer: &mut GlesRenderer,
    lock_surfaces: &[(Output, LockSurface)],
) -> Vec<WaylandSurfaceRenderElement<GlesRenderer>> {
    use smithay::{
        backend::renderer::element::{Kind, surface::render_elements_from_surface_tree},
        utils::IsAlive,
    };
    lock_surfaces
        .iter()
        .filter(|(_, s)| s.alive() && s.wl_surface().alive())
        .flat_map(|(_, s)| {
            render_elements_from_surface_tree(renderer, s.wl_surface(), (0, 0), 1.0, 1.0, Kind::Unspecified)
        })
        .collect()
}

/// The pixels of `output` as a client would see them: the locked scene while the session is locked.
pub fn output_elements(
    renderer: &mut GlesRenderer,
    space: &Space<Window>,
    output: &Output,
    lock_surfaces: Option<&[(Output, LockSurface)]>,
) -> Vec<Element> {
    match lock_surfaces {
        Some(locks) => lock_elements(renderer, locks).into_iter().map(Element::from).collect(),
        None => space_render_elements::<_, Window, _>(renderer, [space], output, 1.0)
            .map(|v| v.into_iter().map(Element::from).collect())
            .unwrap_or_default(),
    }
}

/// Renders a window's own content (no decorations, geometry at the origin) into `buffer` of `size`.
/// The size was announced to the client earlier and the window may have been resized since, so
/// the content is cropped or padded rather than rejected.
pub fn window_to_buffer(
    renderer: &mut GlesRenderer,
    window: &Window,
    size: Size<i32, Physical>,
    buffer: &WlBuffer,
) -> Result<(), String> {
    let geo = window.geometry();
    let elements: Vec<WaylandSurfaceRenderElement<GlesRenderer>> =
        window.render_elements(renderer, (-geo.loc.x, -geo.loc.y).into(), Scale::from(1.0), 1.0);
    render_to_buffer(renderer, &elements, size, buffer)
}

/// Renders `elements` at 1:1 into a client's shm or dmabuf `buffer`, which must be exactly `size`.
pub fn render_to_buffer<E: RenderElement<GlesRenderer>>(
    renderer: &mut GlesRenderer,
    elements: &[E],
    size: Size<i32, Physical>,
    buffer: &WlBuffer,
) -> Result<(), String> {
    let mut tracker = OutputDamageTracker::new(size, 1.0, Transform::Normal);
    match buffer_type(buffer) {
        Some(BufferType::Dma) => {
            let mut dmabuf: Dmabuf = get_dmabuf(buffer).map_err(|e| format!("dmabuf: {e:?}"))?.clone();
            let dsize = smithay::backend::allocator::Buffer::size(&dmabuf);
            if (dsize.w, dsize.h) != (size.w, size.h) {
                return Err("dmabuf size mismatch".into());
            }
            let mut fb = renderer.bind(&mut dmabuf).map_err(|e| format!("bind: {e:?}"))?;
            let result = tracker
                .render_output(renderer, &mut fb, 0, elements, [0.0, 0.0, 0.0, 0.0])
                .map_err(|e| format!("render: {e:?}"))?;
            result.sync.wait().map_err(|e| format!("sync: {e:?}"))?;
            Ok(())
        }
        Some(BufferType::Shm) => {
            let bsize: Size<i32, Buffer> = (size.w, size.h).into();
            let mut texture = Offscreen::<GlesTexture>::create_buffer(renderer, Fourcc::Abgr8888, bsize)
                .map_err(|e| format!("offscreen: {e:?}"))?;
            let mut fb = renderer.bind(&mut texture).map_err(|e| format!("bind: {e:?}"))?;
            tracker
                .render_output(renderer, &mut fb, 0, elements, [0.0, 0.0, 0.0, 0.0])
                .map_err(|e| format!("render: {e:?}"))?;
            let mapping = renderer
                .copy_framebuffer(&fb, Rectangle::from_size(bsize), Fourcc::Abgr8888)
                .map_err(|e| format!("copy: {e:?}"))?;
            let flipped = mapping.flipped();
            let bytes = renderer.map_texture(&mapping).map_err(|e| format!("map: {e:?}"))?;
            with_buffer_contents_mut(buffer, |ptr, len, data| write_shm(bytes, flipped, size, ptr, len, data))
                .map_err(|e| format!("shm access: {e:?}"))?
        }
        _ => Err("unsupported buffer type".into()),
    }
}

/// Copies RGBA rows (bottom-up unless `flipped`) into an shm buffer as BGRA (wl_shm Argb/Xrgb8888).
fn write_shm(
    rgba: &[u8],
    flipped: bool,
    size: Size<i32, Physical>,
    ptr: *mut u8,
    len: usize,
    data: BufferData,
) -> Result<(), String> {
    if !matches!(data.format, wl_shm::Format::Argb8888 | wl_shm::Format::Xrgb8888) {
        return Err("unsupported shm format".into());
    }
    let (w, h) = (size.w as usize, size.h as usize);
    let (stride, offset) = (data.stride as usize, data.offset as usize);
    if data.width != size.w || data.height != size.h || stride < w * 4 || offset + stride * (h - 1) + w * 4 > len {
        return Err("shm buffer does not fit".into());
    }
    for row in 0..h {
        let src_row = if flipped { row } else { h - 1 - row };
        let src = &rgba[src_row * w * 4..(src_row + 1) * w * 4];
        // Safety: the bounds were checked against `len` above and `ptr` is valid for `len` bytes.
        let dst = unsafe { std::slice::from_raw_parts_mut(ptr.add(offset + row * stride), w * 4) };
        for (d, s) in dst.chunks_exact_mut(4).zip(src.chunks_exact(4)) {
            d.copy_from_slice(&[s[2], s[1], s[0], s[3]]);
        }
    }
    Ok(())
}
