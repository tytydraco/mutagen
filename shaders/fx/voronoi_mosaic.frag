//@ Mosaic | Stylize
//@p Cells | 3 90 28 | log | 0.3 900
//@p Grout | 0 0.3 0.05
//@p Grout brightness | 0 1 0.05
//@p Irregularity | 0 1 0.9 | number | 0 10
//@p Light | 0 1 0.2 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) * p0 + 200.0, id = vec2(0.0), o = vec2(0.0); float m = 9.0, n = 9.0;
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
    vec2 i = floor(q) + vec2(float(x), float(y)), s = i + mix(vec2(0.5), hash2(i + SEED), p3);
    float l = length(q - s);
    if (l < m) { n = m; m = l; id = s; o = q - s; } else if (l < n) n = l;
  }
  vec4 c = src(U((id - 200.0) / p0));
  c.rgb *= 1.0 - (o.x + o.y) * p4;
  return vec4(mix(vec3(p2), c.rgb, smoothstep(p1, p1 + 0.05, n - m + 0.0001)), c.a);
}
