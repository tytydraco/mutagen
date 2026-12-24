//@ Sky and ground | Generate
//@p Sky | 2B5876 | color
//@p Horizon color | FFC3A0 | color
//@p Ground | 1F2937 | color
//@p Horizon | 0.05 0.95 0.62
//@p Glow height | 0.05 1.5 0.6 | number | 0.0125 15
//@p Haze | 0 1 0.35
//@p Hills | 0 0.3 0.06 | number | 0 1.2
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float x = C(uv).x, h = p3 - (fbm(vec2(x * 2.5, SEED)) - 0.5) * p6 * 2.0, u = p3 - uv.y;
  vec3 s = mix(rgb(p1), rgb(p0), smoothstep(0.0, 1.0, u / p4)), g = mix(rgb(p2), rgb(p1), p5 * exp(-max(uv.y - h, 0.0) * 9.0));
  return vec4(mix(s, g, smoothstep(-px().y, px().y, uv.y - h)), src(uv).a);
}
