//@ Galaxy | Generate
//@p Arms | 1 6 2 | int | 1 60
//@p Winding | 1 12 5 | number | 0.1 120
//@p Tilt | 0 80 45 | deg
//@p Hue | 0 1 0.62 | hue
//@p Core | 0.02 0.4 0.12 | number | 0.02 4
//@p Rotation | 0 360 30 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p5) * C(uv); p.y /= max(cos(p2), 0.15); float r = length(p), a = atan(p.y, p.x), n = fbm(p * 7.0 + seed2()); float s = pow(0.5 + 0.5 * cos((a + log(r + 0.03) * p1) * p0 + (n - 0.5) * 3.0), 2.5);
  vec3 v = hsv(vec3(p3 + (n - 0.5) * 0.15, 0.6, 1.0)) * s * exp(-r * 3.6) * (0.5 + n) * 1.8 + vec3(1.0, 0.85, 0.62) * exp(-r * r / (p4 * p4)); vec2 g = p * 170.0 + 300.0; v += pow(hash(floor(g) + SEED), 26.0) * (0.3 + s * 1.4 * exp(-r * 2.0)) * smoothstep(0.5, 0.1, length(fract(g) - 0.5)) * 2.0;
  return vec4(v, src(uv).a);
}
