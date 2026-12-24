//@ Rust | Texture
//@p Amount | 0 1 0.45
//@p Scale | 0.5 10 2.5 | log | 0.05 100
//@p Dark areas first | 0 1 0.5
//@p Hue | 0 1 0.05 | hue
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv) * p1 + seed2(); float n = fbm(p + fbm(p * 2.0) * 1.5), g = fbm(p * 14.0), k = smoothstep(0.72 - p0 * 0.6, 0.82 - p0 * 0.6, n + (0.5 - lum(c.rgb)) * p2 * 0.5 + (g - 0.5) * 0.25);
  vec3 r = mix(hsv(vec3(p3, 0.85, 0.3)), hsv(vec3(fract(p3 + 0.03), 0.8, 0.85)), g) * (0.7 + 0.6 * noise(p * 60.0)); return vec4(mix(c.rgb, r * (0.6 + 0.5 * lum(c.rgb)), k), c.a);
}
