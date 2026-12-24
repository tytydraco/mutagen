//@ Vignette | Blur and light
//@p Amount | -1 1 0.7 | number | -10 10
//@p Size | 0.1 1 0.45 | number | 0.01 1
//@p Softness | 0.05 1 0.5
//@p Roundness | 0 1 0.6
//@p Hue | 0 1 0.7 | hue
//@p Color | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec2 q = abs(uv - 0.5) * 1.414;
  float d = mix(max(q.x, q.y) * 1.2, length(q), p3);
  float k = smoothstep(p1, p1 + p2, d);
  vec3 t = hsv(vec3(p4, p5, p5 * 0.6));
  return vec4(p0 > 0.0 ? mix(c.rgb, c.rgb * t * 0.6 + t * 0.4, k * p0) : c.rgb + (vec3(1.0) - c.rgb) * k * -p0, c.a);
}
