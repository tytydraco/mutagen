//@ Rose curve | Generate
//@p Petals | 1 16 6 | int | 1 160
//@p Layers | 1 12 6 | int | 1 120
//@p Twist | 0 90 15 | deg
//@p Hue | 0 1 0.93 | hue
//@p Hue travel | -1 1 0.2 | number | -10 10
//@p Background | 0 1 0.1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float r = length(p), a = atan(p.y, p.x), al = src(uv).a; vec3 v = vec3(p5);
  for (int i = 0; i < 12; i++) if (float(i) < p1) { float f = 1.0 - float(i) / p1, e = 0.47 * f * (0.62 + 0.38 * abs(cos((a + float(i) * p2) * p0 * 0.5))); float k = smoothstep(0.0, -0.006, r - e); v = mix(v, hsv(vec3(fract(p3 + f * p4 + 1.0), 0.75 - 0.35 * (1.0 - f), 0.55 + 0.45 * r / e)), k); }
  return vec4(v, al);
}
