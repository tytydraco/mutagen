//@ Glow spot | Generate
//@p Glow | FFE3A3 | color
//@p Around | 1B1035 | color
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.4
//@p Size | 0.1 2 0.7 | log | 0.025 20
//@p Falloff | 0.5 5 1.6 | log | 0.05 50
//@p Stretch | 0.3 3 1 | log | 0.03 30
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) - C(vec2(p2, p3)); p.x /= p6;
  return vec4(mix(rgb(p0), rgb(p1), pow(smoothstep(0.0, 1.0, length(p) / p4), 1.0 / p5)), src(uv).a);
}
