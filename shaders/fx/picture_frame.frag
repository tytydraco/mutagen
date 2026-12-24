//@ Nested frames | Layer
//@p Frames | 1 10 4 | int
//@p Border | 0.02 0.3 0.1 | number | 0.002 1.2
//@p Rotation step | -45 45 0 | deg | -450 450
//@p Hue step | 0 1 0.15
//@p Alternate invert | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = uv; float n = 0.0;
  for (int i = 0; i < 10; i++) {
    if (float(i) < p0) {
      vec2 t = U(rot(p2) * C(q));
      t = (t - 0.5) / (1.0 - 2.0 * p1) + 0.5;
      if (t.x > 0.0 && t.x < 1.0 && t.y > 0.0 && t.y < 1.0) { q = t; n += 1.0; }
    }
  }
  vec4 c = src(q);
  vec3 v = hueRot(c.rgb, n * p3 * TAU);
  return vec4(mix(v, 1.0 - v, p4 * mod(n, 2.0)), c.a);
}
