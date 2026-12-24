//@ Chroma shift | Glitch
//@p Distance | 0 0.12 0.015 | number | 0 1.2
//@p Angle | 0 360 0 | deg
//@p Style | 0 1 0 | choice: Straight, From center
//@p Spectrum smear | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = p2 < 0.5 ? L(vec2(cos(p1), sin(p1)) * p0) : (uv - 0.5) * p0 * 2.0; vec4 c = src(uv);
  vec3 a = vec3(src(uv + d).r, c.g, src(uv - d).b), s = vec3(0.0), w = vec3(0.0);
  for (int i = 0; i < 16; i++) {
    float t = float(i) / 15.0; vec3 k = sat3(1.0 - abs(t - vec3(0.0, 0.5, 1.0)) * 2.0);
    s += src(uv + d * (1.0 - 2.0 * t)).rgb * k; w += k;
  }
  return vec4(mix(a, s / w, p3), c.a);
}
