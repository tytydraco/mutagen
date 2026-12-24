//@ Hue and saturation | Color
//@p Hue | 0 360 40 | deg
//@p Saturation | 0 3 1.3 | number | 0 30
//@p Lightness | -0.5 0.5 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = hueRot(c.rgb, p0);
  v = mix(vec3(lum(v)), v, p1);
  v = p2 > 0.0 ? mix(v, vec3(1.0), p2) : v * (1.0 + p2);
  return vec4(v, c.a);
}
