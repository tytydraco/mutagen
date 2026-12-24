//@ Bokeh lights | Generate
//@p Density | 1 12 4 | log | 0.1 120
//@p Size | 0.1 0.6 0.35 | number | 0.05 6
//@p Hue | 0 1 0.08 | hue
//@p Hue spread | 0 1 0.25 | number | 0 10
//@p Edge | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec3 v = vec3(0.0);
  for (int k = 0; k < 3; k++) {
    vec2 q = C(uv) * p0 * (0.7 + float(k) * 0.4) + float(k) * 17.0 + 40.0;
    for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
      vec2 i = floor(q) + vec2(float(x), float(y)), h = hash2(i + SEED + float(k) * 31.0);
      float r = p1 * (0.4 + 0.6 * hash(i + 3.0 + SEED)), d = length(q - i - h) / r;
      float b = smoothstep(1.0, 0.9, d) * mix(1.0, 0.35 + 0.65 * smoothstep(0.6, 0.95, d), p4);
      v += hsv(vec3(fract(p2 + (h.x - 0.5) * p3), 0.75, 1.0)) * b * h.y * 0.35;
    }
  }
  return vec4(v, src(uv).a);
}
