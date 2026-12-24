//@ Alien map | Color
//@p Red frequency | 0 5 1 | number | 0 50
//@p Green frequency | 0 5 1.4 | number | 0 50
//@p Blue frequency | 0 5 0.8 | number | 0 50
//@p Red phase | 0 360 0 | deg
//@p Green phase | 0 360 60 | deg
//@p Blue phase | 0 360 200 | deg
//@p Mode | 0 1 0 | choice: RGB, HSV
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = p6 > 0.5 ? toHsv(c.rgb) : c.rgb;
  v = 0.5 + 0.5 * sin((v * 2.0 - 1.0) * uA.xyz * PI + vec3(p3, p4, p5));
  return vec4(p6 > 0.5 ? hsv(v) : v, c.a);
}
