//@ Double vision | Blur and light
//@p Distance | 0 0.3 0.06 | number | 0 3
//@p Angle | 0 360 15 | deg
//@p Ghosts | 1 6 2 | int
//@p Fade | 0 1 0.5
//@p Hue apart | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 a = src(uv); float w = 1.0; vec2 d = L(vec2(cos(p1), sin(p1)) * p0);
  for (int i = 1; i < 7; i++) if (float(i) <= p2) {
    float k = pow(1.0 - p3 * 0.7, float(i)); vec4 u = src(uv + d * float(i)), v = src(uv - d * float(i));
    u.rgb = hueRot(u.rgb, p4 * float(i)); v.rgb = hueRot(v.rgb, -p4 * float(i)); a += (u + v) * k; w += 2.0 * k;
  }
  return a / w;
}
