//@ Dilate and erode | Stylize
//@p Radius | 0.001 0.03 0.008 | number | 0.001 0.3
//@p Mode | 0 1 0 | choice: Dilate, Erode
//@p Shape | 0 2 0 | choice: Round, Square, Star
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 m = c.rgb; float bl = lum(m), s = p1 < 0.5 ? 1.0 : -1.0;
  for (int i = 0; i < 48; i++) {
    float r = sqrt((float(i) + 0.5) / 48.0), t = float(i) * 2.39996; vec2 d = vec2(cos(t), sin(t));
    if (p2 > 1.5) d *= 0.25 + 0.75 * pow(abs(cos(t * 2.0)), 6.0); else if (p2 > 0.5) d /= max(abs(d.x), abs(d.y));
    vec3 q = src(uv + L(d * r * p0)).rgb; float l = lum(q); if (s * l > s * bl) { bl = l; m = q; }
  }
  return vec4(m, c.a);
}
