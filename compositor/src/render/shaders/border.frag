precision highp float;
varying vec2 v_coords;
uniform vec2 size;
uniform float alpha;

uniform vec4 frame;
uniform float radius;
uniform float width;
uniform vec4 color;

float round_box(vec2 p, vec2 hs, float r) {
    vec2 q = abs(p) - hs + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 px = v_coords * size;
    vec2 hs = frame.zw * 0.5;
    float d = round_box(px - frame.xy - hs, hs, radius);
    // A ring just outside the frame edge, `width` pixels thick.
    float ring = clamp(0.5 + d, 0.0, 1.0) * clamp(0.5 + width - d, 0.0, 1.0);
    gl_FragColor = vec4(color.rgb * color.a, color.a) * ring * alpha;
}
