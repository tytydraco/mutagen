//@ Fur | Texture
//@p Hair size | 0.006 0.06 0.016 | log | 0.002 0.3
//@p Length | 0.15 1 1
//@p Thickness | 0.1 1 0.5
//@p Direction | 0 360 0 | deg
//@p Waviness | 0 1 0.5
//@p Shading | 0 1 0.6
#version 460 core
#include "lib.glsl"

// Each cell of a grid has one root. The hair on top wins.
vec4 fx(vec2 uv) {
  vec2 c = rot(-p3) * C(uv), g = floor(c / p0); vec4 o = src(uv); float top = -1.0;
  o.rgb *= 1.0 - p5 * 0.9;
  for (int y = -6; y < 2; y++) for (int x = -5; x < 6; x++) {
    vec2 id = g + vec2(float(x), float(y)), h = hash2(id + SEED + 500.0), r = (id + h) * p0;
    float a = ((noise(r * 4.5 + seed2()) - 0.5) * 3.4 + (h.x - 0.5) * 0.6) * p4;
    vec2 t = vec2(sin(a), cos(a)), d = (c - r) / p0; float s = dot(d, t) / (5.0 * p1);
    if (s < 0.0 || s > 1.0) continue;
    float w = abs(dot(d, vec2(t.y, -t.x)) - s * s * (h.y - 0.5) * p4 * 1.5), z = hash(id * 1.7 + 90.0);
    if (w < 0.76 * p2 * (1.0 - s) && z > top) {
      top = z; o = src(U(rot(p3) * r)); o.rgb *= mix(1.0, 0.45 + 0.85 * s + 0.3 * (h.y - 0.5), p5);
    }
  }
  return o;
}
