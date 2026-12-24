//@ Lens flare | Blur and light
//@p X | 0 1 0.3
//@p Y | 0 1 0.25
//@p Strength | 0 2 1 | number | 0 20
//@p Hue | 0 1 0.08 | hue
//@p Ghosts | 0 1 0.6
//@p Rays | 0 1 0.5 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec2 o = C(vec2(p0, p1)), p = C(uv), d = p - o;
  float r = length(d), a = atan(d.y, d.x);
  vec3 h = hsv(vec3(p3, 0.55, 1.0));
  vec3 f = h * (0.05 / (r * r * 12.0 + 0.05));
  f += h * p5 * pow(noise(vec2(a * 9.0, SEED)) , 3.0) * 0.6 / (1.0 + r * 9.0) * 2.0;
  for (int i = 0; i < 6; i++) {
    float k = hash1(float(i) + SEED) * 2.4 - 0.7, s = 0.03 + 0.1 * hash1(float(i) * 3.1 + SEED);
    float q = length(p + o * k);
    f += p4 * 0.22 * hsv(vec3(fract(p3 + float(i) * 0.17), 0.7, 1.0)) * smoothstep(s, s * 0.85, q) * smoothstep(0.0, s, q);
  }
  return vec4(c.rgb + f * p2, c.a);
}
