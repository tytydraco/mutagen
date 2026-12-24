//@ Night vision | Color
//@p Gain | 0.5 5 2 | number | 0.125 50
//@p Hue | 0 1 0.33 | hue
//@p Noise | 0 1 0.4 | number | 0 10
//@p Goggles | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float l = 1.0 - exp(-lum(c.rgb) * p0);
  l += (hash(floor(uv * uRes.xy) + SEED) - 0.5) * p2 * 0.5;
  l *= 0.9 + 0.1 * sin(C(uv).y * 700.0); l *= mix(1.0, smoothstep(0.56, 0.42, length(C(uv))), p3);
  return vec4(mix(hsv(vec3(p1, 0.9, 1.0)), vec3(1.0), l * l * 0.6) * l, c.a);
}
