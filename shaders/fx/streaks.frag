//@ Light streaks | Blur and light
//@p Length | 0.05 0.8 0.35 | number | 0.005 8
//@p Angle | 0 180 0 | deg
//@p Threshold | 0.1 0.95 0.6
//@p Strength | 0 4 1.6 | number | 0 40
//@p Hue | 0 1 0.58 | hue
//@p Points | 1 4 1 | int | 1 40
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float a = 0.0, j = hash(uv * uRes.xy);
  for (int k = 0; k < 4; k++) {
    if (float(k) < p5) {
      float t = p1 + PI * float(k) / p5;
      vec2 d = L(vec2(cos(t), sin(t)) * p0);
      for (int i = 0; i < 24; i++) {
        float s = (float(i) + j) / 12.0 - 1.0;
        a += smoothstep(p2, p2 + 0.15, lum(src(uv + d * s).rgb)) * pow(1.0 - abs(s), 2.0);
      }
    }
  }
  return vec4(c.rgb + hsv(vec3(p4, 0.6, 1.0)) * a / 18.0 * p3, c.a);
}
