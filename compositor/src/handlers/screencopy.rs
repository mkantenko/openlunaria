//! `ext-image-copy-capture-v1` with `ext-output-image-capture-source-v1`: screenshots (`grim`) and
//! screen recording of whole outputs, through shm buffers.

use std::time::Duration;

use smithay::{
    output::{Output, WeakOutput},
    reexports::wayland_server::protocol::wl_shm,
    utils::{Physical, Size, Transform},
    wayland::{
        image_capture_source::{
            ImageCaptureSource, ImageCaptureSourceHandler, OutputCaptureSourceHandler, OutputCaptureSourceState,
        },
        image_copy_capture::{
            BufferConstraints, CaptureFailureReason, Frame, ImageCopyCaptureHandler, ImageCopyCaptureState, Session,
            SessionRef,
        },
    },
};

use crate::{backend::capture, state::LunariaState};

impl ImageCaptureSourceHandler for LunariaState {}

impl OutputCaptureSourceHandler for LunariaState {
    fn output_capture_source_state(&mut self) -> &mut OutputCaptureSourceState {
        &mut self.output_capture_source_state
    }

    fn output_source_created(&mut self, source: ImageCaptureSource, output: &Output) {
        source.user_data().insert_if_missing(|| output.downgrade());
    }
}

fn source_output(source: &ImageCaptureSource) -> Option<Output> {
    source.user_data().get::<WeakOutput>()?.upgrade()
}

impl ImageCopyCaptureHandler for LunariaState {
    fn image_copy_capture_state(&mut self) -> &mut ImageCopyCaptureState {
        &mut self.image_copy_capture_state
    }

    fn capture_constraints(&mut self, source: &ImageCaptureSource) -> Option<BufferConstraints> {
        let mode = source_output(source)?.current_mode()?;
        Some(BufferConstraints {
            size: (mode.size.w, mode.size.h).into(),
            shm: vec![wl_shm::Format::Argb8888, wl_shm::Format::Xrgb8888],
            dma: None,
        })
    }

    fn new_session(&mut self, session: Session) {
        self.capture_sessions.retain(|s| smithay::utils::IsAlive::alive(&s.as_ref()));
        self.capture_sessions.push(session);
    }

    fn frame(&mut self, session: &SessionRef, frame: Frame) {
        let Some(output) = source_output(&session.source()) else {
            frame.fail(CaptureFailureReason::Stopped);
            return;
        };
        let Some(mode) = output.current_mode() else {
            frame.fail(CaptureFailureReason::Unknown);
            return;
        };
        let size: Size<i32, Physical> = (mode.size.w, mode.size.h).into();
        let locks = self.session_locked.then_some(self.lock_surfaces.as_slice());
        let Some(backend) = self.backend.as_mut() else {
            frame.fail(CaptureFailureReason::Unknown);
            return;
        };
        let renderer = backend.renderer();
        let elements = capture::output_elements(renderer, &self.space, &output, locks);
        match capture::render_to_buffer(renderer, &elements, size, &frame.buffer()) {
            Ok(()) => {
                let now: Duration = self.clock.now().into();
                frame.success(Transform::Normal, None, now);
            }
            Err(err) => {
                tracing::debug!(%err, "output capture failed");
                frame.fail(CaptureFailureReason::BufferConstraints);
            }
        }
    }

    fn session_destroyed(&mut self, session: SessionRef) {
        self.capture_sessions.retain(|s| *s != session);
    }
}
