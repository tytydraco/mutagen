//@ One-line scribble | Stylize
//@p Rows | 8 120 46 | int | 2 300
//@p Height | 0.1 2 0.75 | number | 0.05 8
//@p Loops | 0.5 12 5 | number | 0.05 60
//@p Pen width | 0.02 0.5 0.15 | log | 0.005 1
//@p Angle | 0 360 0 | deg
//@p Wobble | 0 1 0.3 | number | 0 10
//@p Ink | 1A1A5A | color
//@p Paper | FAF5E6 | color
//@p Picture color | 0 1 0
#version 460 core
#include "lib.glsl"

// One wave per row, taller where the picture is darker.
vec4 fx(vec2 uv) {
  vec2 c = rot(-p4) * C(uv); float row = floor(c.y * p0), d = 9.0; vec4 o = src(uv);
  for (int k = -2; k < 3; k++) {
    float r = row + float(k), y = (r + 0.5) / p0, f = p2 * p0;
    float a = (1.0 - lum(src(U(rot(p4) * vec2(c.x, y))).rgb)) * p1 / p0;
    float ph = c.x * f + sin(c.x * 31.0 + r * 1.7) * p5 * 6.0;
    d = min(d, abs(c.y - y - a * sin(ph)) / length(vec2(a * (f + cos(c.x * 31.0 + r * 1.7) * p5 * 186.0) * cos(ph), 1.0)));
  }
  float w = p3 * 0.5 / p0, e = 0.6 / R();
  return vec4(mix(mix(rgb(p6), o.rgb, p8), rgb(p7), smoothstep(w - e, w + e, d)), o.a);
}
