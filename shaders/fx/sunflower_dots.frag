//@ Sunflower dots | Stylize
//@p Dot spacing | 0.005 0.08 0.0165 | log | 0.002 0.5
//@p Dot size | 0.1 1 0.9
//@p Follow brightness | 0 1 0.6
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Shading | 0 1 0.3
//@p Background | 0D0A14 | color
//@p Spiral | 0 2 0 | choice: Golden spiral, 30 arms, 24 arms
#version 460 core
#include "lib.glsl"

// Seed i sits at angle i * golden angle and radius sqrt(i). The seeds near a
// point differ by Fibonacci numbers, so only a few need checking.
vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p3, p4)), c = C(uv) - o; vec4 was = src(uv); vec3 v = rgb(p6);
  float n = dot(c, c) / (p0 * p0), best = 9.0;
  if (p7 > 0.5) {
    // Straight arms: rings of seeds that each turn by half a step.
    float arms = p7 < 1.5 ? 30.0 : 24.0, q = 1.0 + TAU / arms, lr = log(max(length(c), 1e-4) / p0) / log(q) * 2.0;
    for (int y = -1; y < 3; y++) {
      float k = floor(lr) + float(y), r = p0 * pow(q, k * 0.5), s = mod(k, 2.0) * 0.5;
      float a = (floor(atan(c.y, c.x) / TAU * arms - s + 0.5) + s) / arms * TAU; vec2 p = r * vec2(cos(a), sin(a));
      vec3 w = src(U(p + o)).rgb; float z = length(c - p) / (r * (q - 1.0) * 0.5 * p1 * mix(1.0, 0.35 + 0.65 * lum(w), p2));
      if (z < 1.0 && z < best) { best = z; v = w; }
    }
  } else {
    float g = 1.6180339887, k = max(floor(log(max(28.0992 * n, 1.0)) / 0.9624236501), 2.0);
    float f0 = floor(pow(g, k) / 2.2360679775 + 0.5), f1 = floor(pow(g, k + 1.0) / 2.2360679775 + 0.5);
    float odd = mod(k, 2.0) < 0.5 ? 1.0 : -1.0, g0 = odd * TAU * pow(g, -k), g1 = -odd * TAU * pow(g, -k - 1.0);
    float th = atan(c.y, c.x), det = g0 * f1 - g1 * f0; vec2 b = floor(vec2(th * f1 - g1 * n, g0 * n - f0 * th) / det);
    for (int y = -1; y < 3; y++) for (int x = -1; x < 3; x++) {
      float i = (b.x + float(x)) * f0 + (b.y + float(y)) * f1; if (i < 0.0) continue;
      float a = fract(i * 0.3819660113) * TAU; vec2 p = p0 * sqrt(i + 0.5) * vec2(cos(a), sin(a));
      vec3 w = src(U(p + o)).rgb; float z = length(c - p) / (p0 * p1 * mix(1.0, 0.35 + 0.65 * lum(w), p2));
      if (z < 1.0 && z < best) { best = z; v = w; }
    }
  }
  return vec4(best < 1.0 ? mix(v * (1.0 + p5 * 0.5 - p5 * best), rgb(p6), smoothstep(0.85, 1.0, best)) : v, was.a);
}
