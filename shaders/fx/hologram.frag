//@ Hologram foil | Texture
//@p Rainbow scale | 0.5 10 2.5 | number | 0.05 100
//@p Strength | 0 1 0.6 | number | 0 10
//@p Crinkle | 0 1 0.5 | number | 0 10
//@p Angle | 0 360 30 | deg
//@p Sparkle | 0 1 0.3 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv); float n = fbm(p * 5.0 + seed2()), l = lum(c.rgb), t = (rot(-p3) * p).x * p0 + n * p2 * 3.0 + l * 1.2;
  vec3 r = 0.5 + 0.5 * cos(TAU * (t + vec3(0.0, 0.33, 0.67))); r = mix(r, vec3(1.0), 0.25); float s = pow(hash(floor(p * 300.0) + SEED), 30.0) * p4 * 2.0;
  return vec4(mix(c.rgb, 1.0 - (1.0 - c.rgb * 0.8) * (1.0 - r * 0.75), p1) + s, c.a);
}
