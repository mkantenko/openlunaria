//_DEFINES_

#if defined(EXTERNAL)
#extension GL_OES_EGL_image_external : require
#endif

precision highp float;
#if defined(EXTERNAL)
uniform samplerExternalOES tex;
#else
uniform sampler2D tex;
#endif

uniform float alpha;
varying vec2 v_coords;

#if defined(DEBUG_FLAGS)
uniform float tint;
#endif

// v_coords = uv_a + (pixel position inside the element) * uv_b
uniform vec2 uv_a;
uniform vec2 uv_b;
// Rounded clip rectangle (x, y, w, h) in element pixels, and its corner radius.
uniform vec4 clip_rect;
uniform float clip_radius;

float round_box(vec2 p, vec2 hs, float r) {
    vec2 q = abs(p) - hs + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec4 color = texture2D(tex, v_coords);

#if defined(NO_ALPHA)
    color = vec4(color.rgb, 1.0) * alpha;
#else
    color = color * alpha;
#endif

    vec2 px = (v_coords - uv_a) / uv_b;
    vec2 hs = clip_rect.zw * 0.5;
    float d = round_box(px - clip_rect.xy - hs, hs, clip_radius);
    color *= clamp(0.5 - d, 0.0, 1.0);

#if defined(DEBUG_FLAGS)
    if (tint == 1.0)
        color = vec4(0.0, 0.2, 0.0, 0.2) + color * 0.8;
#endif

    gl_FragColor = color;
}
