//@ Surface blur | Blur and light
//@p Radius | 0.003 0.05 0.015 | number | 0.003 0.5
//@p Edge threshold | 0.02 0.6 0.15
//@p Saturation | 0 2 1.1 | number | 0 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 a = c.rgb; float w = 1.0;
  for (int i = 0; i < 48; i++) {
    float r = sqrt((float(i) + 0.5) / 48.0), t = float(i) * 2.39996; vec3 q = src(uv + L(vec2(cos(t), sin(t)) * r * p0)).rgb, d = q - c.rgb;
    float k = exp(-dot(d, d) / (p1 * p1)); a += q * k; w += k;
  }
  a /= w; return vec4(mix(vec3(lum(a)), a, p2), c.a);
}
