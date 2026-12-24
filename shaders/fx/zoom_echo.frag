//@ Zoom echo | Distort
//@p Copies | 2 14 6 | int
//@p Scale step | 0.5 0.97 0.8 | number | 0.05 9.7
//@p Rotation step | -90 90 8 | deg
//@p Combine | 0 3 0 | choice: Average, Lighten, Darken, Difference
//@p Hue step | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv), a = c; vec2 p = C(uv); float k = 1.0, t = 0.0;
  for (int i = 1; i < 14; i++) {
    if (float(i) < p0) {
      k /= p1; t += p2;
      vec4 s = src(U(rot(t) * p * k));
      s.rgb = hueRot(s.rgb, float(i) * p4 * TAU);
      if (p3 < 0.5) a += s;
      else if (p3 < 1.5) a = max(a, s);
      else if (p3 < 2.5) a = vec4(min(a.rgb, s.rgb), a.a);
      else a = vec4(abs(a.rgb - s.rgb), a.a);
    }
  }
  return p3 < 0.5 ? a / p0 : a;
}
