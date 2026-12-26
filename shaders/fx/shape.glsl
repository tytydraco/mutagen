// Shared by the basic shapes. Each defines `float sh(vec2 q)`, which is
// negative inside the shape and zero on its edge, around a center of (0, 0) and
// before turning. The first settings are the same for all of them: color, two
// for the size, center x and y, rotation, outline and edge softness.
#include "lib.glsl"

float sh(vec2 q);

vec4 fx(vec2 uv) {
  vec2 q = rot(-p5) * (C(uv) - C(vec2(p3, p4))), e = vec2(0.002, 0.0);
  // Dividing by the slope makes it a distance, so edges are even all around.
  vec2 g = vec2(sh(q + e) - sh(q - e), sh(q + e.yx) - sh(q - e.yx)) / 0.004;
  float d = sh(q) / max(length(g), 0.25);
  if (p6 > 0.0) d = max(d, -d - p6 * 0.25);
  float w = p7 * 0.25 + 0.75 / R();
  return vec4(rgb(p0), 1.0 - smoothstep(-w, w, d));
}
// Cuts the turn into n parts, and folds them onto one that points up.
vec2 fold(vec2 q, float n) {
  float s = TAU / n, a = abs(mod(atan(q.x, -q.y) + s * 0.5, s) - s * 0.5);
  return length(q) * vec2(cos(a), sin(a));
}
float box(vec2 q, vec2 b) { vec2 a = abs(q) - b; return length(max(a, 0.0)) + min(max(a.x, a.y), 0.0); }
