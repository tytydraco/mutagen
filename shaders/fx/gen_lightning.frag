//@ Lightning | Generate
//@p Bolts | 1 6 2 | int
//@p Jaggedness | 0 1 0.5 | number | 0 10
//@p Glow | 0.002 0.04 0.01 | number | 0.0002 0.4
//@p Hue | 0 1 0.65 | hue
//@p Angle | 0 360 90 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p4) * C(uv); vec3 v = vec3(0.0); for (int i = 0; i < 6; i++) if (float(i) < p0) { float f = float(i), o = (hash1(f + SEED) - 0.5) * 0.8 * step(1.5, p0); float y = (fbm(vec2(p.x * 3.0 + f * 9.0, SEED + f)) - 0.5) * p1 * 1.4 + (noise(vec2(p.x * 40.0, f + SEED)) - 0.5) * 0.04 * p1; float d = abs(p.y - o - y);
    v += hsv(vec3(p3, 0.6, 1.0)) * p2 / (d + 0.002) * 0.45; v += vec3(1.0) * smoothstep(0.004, 0.0, d); }
  return vec4(v, src(uv).a);
}
