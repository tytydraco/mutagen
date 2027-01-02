//@ Swirling strokes | Stylize
//@p Stroke length | 0.02 0.4 0.12 | log | 0.002 2
//@p Stroke width | 0.003 0.05 0.0105 | log | 0.0003 0.5
//@p Swirl | 0 1 0.3 | number | 0 10
//@p Relief | 0 1 0.5 | number | 0 10
//@p Saturation | 0 2.5 1.4 | number | 0 25
//@p Smoothness | 0.004 0.06 0.016 | log | 0.002 0.3
//@blur 5 1
#version 460 core
#define BLUR
#include "lib.glsl"

// Along the shapes in the picture, and in slow curls where it is flat.
vec2 way(vec2 u) {
  float e = max(p5, 2.0 / R());
  vec2 g = vec2(lum(blr(u + L(vec2(e, 0))).rgb) - lum(blr(u - L(vec2(e, 0))).rgb),
                lum(blr(u + L(vec2(0, e))).rgb) - lum(blr(u - L(vec2(0, e))).rgb));
  float a = noise(C(u) * 3.0 + seed2()) * TAU * 1.5;
  vec2 t = vec2(-g.y, g.x) + 0.12 * p2 * vec2(cos(a), sin(a));
  return t / max(length(t), 1e-5);
}
vec4 fx(vec2 uv) {
  vec4 o = src(uv); vec3 c = o.rgb; float h = 0.0, k = 0.0, w = 1.0;
  for (int s = 0; s < 2; s++) {
    vec2 q = uv, t = way(uv); if (s > 0) t = -t;
    for (int i = 0; i < 10; i++) {
      q += L(t) * p0 / 20.0; c += src(q).rgb; w += 1.0;
      vec2 p = C(q) / p1, n = s > 0 ? vec2(t.y, -t.x) : vec2(-t.y, t.x);
      h += noise(p + SEED); k += noise(p + n * 0.45 + SEED);
      vec2 v = way(q); t = dot(v, t) < 0.0 ? -v : v;
    }
  }
  c /= w; h /= 20.0; k /= 20.0;
  c = mix(vec3(lum(c)), c, p4);
  return vec4(c * mix(1.0, 0.55 + 0.9 * smoothstep(0.35, 0.65, h), min(p3 * 2.0, 1.0)) + (h - k) * p3 * 5.0, o.a);
}
