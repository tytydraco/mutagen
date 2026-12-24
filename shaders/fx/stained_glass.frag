//@ Stained glass | Stylize
//@p Panes | 3 40 12 | log | 0.3 400
//@p Lead width | 0.02 0.3 0.1 | number | 0.002 0.6
//@p Glow | 0 1.5 0.6 | number | 0 15
//@p Saturation | 0.5 3 1.7 | number | 0.05 30
//@p Texture | 0 1 0.3 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) * p0 + 200.0, id = vec2(0.0); float m = 9.0, n = 9.0;
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
    vec2 i = floor(q) + vec2(float(x), float(y)), s = i + hash2(i + SEED); float l = length(q - s);
    if (l < m) { n = m; m = l; id = s; } else if (l < n) n = l;
  }
  vec4 c = src(U((id - 200.0) / p0)); vec3 v = mix(vec3(lum(c.rgb)), c.rgb, p3);
  v *= 1.0 + p2 * (0.6 - m) + (fbm(q * 5.0) - 0.5) * p4;
  float e = smoothstep(p1, p1 + 0.05, n - m);
  return vec4(v * e + vec3(0.04) * (1.0 - e), c.a);
}
