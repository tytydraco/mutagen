//@ Living cells | Glitch
//@p Cell size | 0.003 0.03 0.007 | log | 0.0003 0.12
//@p Starting level | 0.2 0.8 0.5
//@p Rule | 0 3 0 | choice: Smooth caves, Life, Maze, Coral
//@p Color | 0 1 1
//@passes 12
#version 460 core
#include "lib.glsl"

float cell(vec2 i) { vec4 c = src(U((i + 0.5) * p0)); if (uPass.x < 0.5) return step(p1 + (hash(i + SEED + 200.0) - 0.5) * 0.7, lum(c.rgb)); return step(0.5, 1.0 - c.a * step(lum(c.rgb), 0.12)); }
vec4 fx(vec2 uv) {
  vec2 i = floor(C(uv) / p0); float n = 0.0, me = cell(i); vec3 v = vec3(0.0), own = src(U((i + 0.5) * p0)).rgb;
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) if (x != 0 || y != 0) { vec2 j = i + vec2(float(x), float(y)); float a = cell(j); n += a; v += src(U((j + 0.5) * p0)).rgb * a; }
  float on = p2 < 0.5 ? step(3.5 + (1.0 - me), n) : p2 < 1.5 ? (abs(n - 3.0) < 0.5 || (me > 0.5 && abs(n - 2.0) < 0.5) ? 1.0 : 0.0) : p2 < 2.5 ? (abs(n - 3.0) < 0.5 || (me > 0.5 && n > 0.5 && n < 5.5) ? 1.0 : 0.0) : (abs(n - 3.0) < 0.5 || (me > 0.5 && n > 3.5) ? 1.0 : 0.0);
  vec3 w = me > 0.5 ? own : v / max(n, 1.0); w = max(w, vec3(0.2)); w = mix(vec3(lum(w)), w, p3); return vec4(w * on, src(uv).a);
}
