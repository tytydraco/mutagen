//@ Color bands | Generate
//@p Palette | 0 9 10 | palette
//@p Bands | 2 30 7 | int | 2 300
//@p Angle | 0 360 90 | deg
//@p Softness | 0 1 0
//@p Uneven | 0 1 0.4
//@p Wave | 0 0.3 0.05 | number | 0 3
//@p Shuffle | 0 1 0
#version 460 core
#include "lib.glsl"

float band(float i) { return mix(sat1(i / (p1 - 1.0)), hash1(i + SEED + 2.0), p6); }
vec4 fx(vec2 uv) {
  vec2 p = rot(-p2) * C(uv); float t = (p.x + 0.5 + p5 * (noise(vec2(p.y * 2.5, SEED)) - 0.5) * 2.0) * p1;
  t += p4 * (noise(vec2(t * 0.8, SEED + 4.0)) - 0.5) * 1.6; t = clamp(t, 0.0, p1 - 0.001);
  float i = floor(t), f = t - i, w = max(p3, 0.02) * 0.5;
  float v = f > 0.5 ? mix(band(i), band(min(i + 1.0, p1 - 1.0)), smoothstep(1.0 - w, 1.0 + w, f)) : mix(band(max(i - 1.0, 0.0)), band(i), smoothstep(-w, w, f));
  return vec4(palette(p0, v), src(uv).a);
}
