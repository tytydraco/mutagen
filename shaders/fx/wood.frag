//@ Wood print | Texture
//@p Grain | 2 40 12 | log | 0.2 400
//@p Strength | 0 1 0.6 | number | 0 10
//@p Knots | 0 1 0.4
//@p Hue | 0 1 0.08 | hue
//@p Angle | 0 180 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = rot(-p4) * C(uv), q = p * vec2(0.6, 4.0) + seed2(); float n = noise(q) + p2 * noise(p * 2.0 + seed2()) * 2.0, g = fract((p.y + n * 0.2) * p0), f = noise(p * vec2(12.0, 400.0));
  vec3 w = hsv(vec3(p3, 0.55, 0.85)) * (0.65 + 0.35 * smoothstep(0.0, 0.6, g) * smoothstep(1.0, 0.85, g)) * (0.85 + 0.2 * f); return vec4(mix(c.rgb, c.rgb * w * 1.25 + w * 0.12, p1), c.a);
}
