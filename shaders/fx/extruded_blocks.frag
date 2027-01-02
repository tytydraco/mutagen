//@ Extruded blocks | Stylize
//@p Block size | 0.02 0.3 0.06 | log | 0.008 1
//@p Height | 0 2 0.6 | number | 0 8
//@p Tall ones | 0 2 0 | choice: Bright, Dark, Random
//@p View X | 0 1 0.5
//@p View Y | 0 1 0.5
//@p Side shade | 0 1 0.5
//@p Gap | 0 0.4 0.03
#version 460 core
#include "lib.glsl"

// Looks down on the blocks, from the top layer to the floor.
vec4 fx(vec2 uv) {
  vec2 c = C(uv), v = C(vec2(p3, p4)); float a = src(uv).a;
  for (int i = 64; i >= 0; i--) {
    float z = float(i) / 64.0; vec2 g = ((c - v) / (1.0 + z * p1) + v) / p0, id = floor(g), f = g - id - 0.5;
    if (max(abs(f.x), abs(f.y)) > 0.5 - p6 * 0.5) continue;
    vec3 k = src(U((id + 0.5) * p0)).rgb;
    float h = p2 < 0.5 ? lum(k) : p2 < 1.5 ? 1.0 - lum(k) : hash(id + SEED);
    if (h < z) continue;
    if (h < z + 1.0 / 64.0) return vec4(k * 1.08, a);
    return vec4(k * (1.0 - p5 * (abs(f.x) > abs(f.y) ? 1.1 : 0.75)), a);
  }
  return vec4(0.02, 0.03, 0.05, a);
}
