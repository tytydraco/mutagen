//@ Four corner gradient | Generate
//@p Top left | FF9A8B | color
//@p Top right | 845EC2 | color
//@p Bottom left | FFC75F | color
//@p Bottom right | 00C9A7 | color
//@p Softness | 0 1 1
//@p Warp | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * 2.0 + seed2(), u = uv + (vec2(noise(p), noise(p + 9.0)) - 0.5) * p5;
  float s = max(p4 * 0.5, 0.002); u = smoothstep(0.5 - s, 0.5 + s, u);
  return vec4(mix(mix(rgb(p0), rgb(p1), u.x), mix(rgb(p2), rgb(p3), u.x), u.y), src(uv).a);
}
