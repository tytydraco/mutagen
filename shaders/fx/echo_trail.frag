//@ Echo trail | Layer
//@p Copies | 2 16 7 | int | 2 160
//@p Distance | 0.005 0.2 0.04 | number | 0.0005 2
//@p Angle | 0 360 20 | deg
//@p Combine | 0 3 1 | choice: Average, Lighten, Darken, Difference
//@p Fade | 0 1 0.5
//@p Hue step | 0 1 0.06
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 a = src(uv); vec2 d = L(vec2(cos(p2), sin(p2)) * p1); float w = 1.0;
  for (int i = 1; i < 16; i++) {
    if (float(i) < p0) {
      float k = mix(1.0, 1.0 - float(i) / p0, p4);
      vec4 s = src(uv - d * float(i));
      s.rgb = hueRot(s.rgb, float(i) * p5 * TAU);
      if (p3 < 0.5) { a += s * k; w += k; }
      else if (p3 < 1.5) a.rgb = max(a.rgb, s.rgb * k);
      else if (p3 < 2.5) a.rgb = min(a.rgb, 1.0 - (1.0 - s.rgb) * k);
      else a.rgb = abs(a.rgb - s.rgb * k);
    }
  }
  return a / w;
}
