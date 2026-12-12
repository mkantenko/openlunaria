precision highp float;
varying vec2 v_coords;
uniform vec2 size;
uniform float alpha;

// Frame rectangle (x, y, w, h) inside the element, in pixels, and its corner radius.
uniform vec4 frame;
uniform float radius;
// Two Gaussian drop shadows: (blur, spread, offset_y) and straight-alpha colour.
uniform vec3 par1;
uniform vec4 col1;
uniform vec3 par2;
uniform vec4 col2;

float round_box(vec2 p, vec2 hs, float r) {
    vec2 q = abs(p) - hs + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float erf_approx(float x) {
    float x2 = x * x;
    float t = x2 * (1.2732395 + 0.147 * x2) / (1.0 + 0.147 * x2);
    float s = sqrt(1.0 - exp(-t));
    return x < 0.0 ? -s : s;
}

// Coverage of a Gaussian-blurred rounded rectangle at signed distance d from its edge.
float shadow(vec2 p, vec2 hs, vec3 par) {
    float sigma = max(par.x * 0.5, 0.01);
    float d = round_box(p - vec2(0.0, par.z), hs + par.y, radius + par.y);
    return 0.5 * (1.0 - erf_approx(d / (sigma * 1.4142136)));
}

void main() {
    vec2 px = v_coords * size;
    vec2 hs = frame.zw * 0.5;
    vec2 p = px - frame.xy - hs;
    float a1 = shadow(p, hs, par1) * col1.a;
    float a2 = shadow(p, hs, par2) * col2.a;
    vec3 rgb = col1.rgb * a1 + col2.rgb * a2 * (1.0 - a1);
    float a = a1 + a2 * (1.0 - a1);
    // Nothing is drawn under the (translucent) window itself.
    float outside = clamp(0.5 + round_box(p, hs, radius), 0.0, 1.0);
    gl_FragColor = vec4(rgb, a) * outside * alpha;
}
