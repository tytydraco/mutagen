//@ Water reflection | Distort
//@p Waterline | 0.2 0.9 0.6
//@p Ripple | 0 0.1 0.025 | number | 0 1
//@p Wave size | 5 120 40 | log | 0.5 1200
//@p Darkness | 0 1 0.3
//@p Hue | 0 1 0.55 | hue
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  if (uv.y < p0) return src(uv);
  float d = (uv.y - p0) / max(1.0 - p0, 0.01);
  float w = noise(vec2(uv.x * 4.0 + SEED, pow(d, 0.6) * p2)) - 0.5;
  vec4 c = src(vec2(uv.x + w * p1 * (0.4 + d * 2.0), 2.0 * p0 - uv.y + w * p1));
  return vec4(mix(c.rgb, c.rgb * hsv(vec3(p4, 0.5, 0.8)), p3), c.a);
}
