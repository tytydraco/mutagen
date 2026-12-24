//@ Pointillism | Stylize
//@p Dot size | 0.006 0.08 0.02 | log | 0.0006 0.8
//@p Color scatter | 0 1 0.35 | number | 0 10
//@p Paper | 0 1 0.95
//@p Layers | 1 5 4 | int
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 r = vec4(vec3(p2), src(uv).a);
  for (int k = 0; k < 5; k++) if (float(k) < p3) {
    vec2 q = C(uv) / p0 + float(k) * 5.37 + 200.0;
    for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
      vec2 i = floor(q) + vec2(float(x), float(y)), h = hash2(i + SEED + float(k) * 19.0), s = i + h;
      if (length(q - s) < 0.42 + 0.2 * h.y) { vec3 c = src(U((s - float(k) * 5.37 - 200.0) * p0)).rgb; r.rgb = hueRot(c, (h.x - 0.5) * p1 * 3.0) * (1.0 + (h.y - 0.5) * p1); }
    }
  }
  return r;
}
