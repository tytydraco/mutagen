//@ Zoom blur | Blur and light
//@p Strength | 0.02 1 0.25 | number | 0.002 10
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Brighten | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = vec2(p1, p2);
  float j = hash(uv * uRes.xy) / 32.0;
  vec4 a = vec4(0.0), m = vec4(0.0);
  for (int i = 0; i < 32; i++) {
    float t = float(i) / 32.0 + j;
    vec4 c = src(o + (uv - o) * (1.0 - t * p0));
    a += c / 32.0; m = max(m, c * (1.0 - t));
  }
  return vec4(mix(a.rgb, max(a.rgb, m.rgb), p3), a.a);
}
