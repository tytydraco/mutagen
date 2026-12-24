//@ Motion blur | Blur and light
//@p Length | 0.01 0.6 0.12 | number | 0.005 6
//@p Angle | 0 360 30 | deg
//@p Trail | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = L(vec2(cos(p1), sin(p1)) * p0);
  float j = hash(uv * uRes.xy) / 32.0, w = 0.0;
  vec4 a = vec4(0.0);
  for (int i = 0; i < 32; i++) {
    float t = float(i) / 32.0 + j, k = mix(1.0, (1.0 - t) * 2.0, p2);
    a += src(uv + d * (t - 0.5 * (1.0 - p2))) * k; w += k;
  }
  return a / w;
}
