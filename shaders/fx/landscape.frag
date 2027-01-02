//@ Brightness landscape | Distort
//@p Height | 0 1 0.3 | number | 0 2
//@p Tilt | 10 90 42 | deg
//@p Turn | 0 360 0 | deg
//@p Zoom | 0.3 4 1.2 | log | 0.1 12
//@p Style | 0 2 0 | choice: Mesh, Lines, Solid
//@p Lines | 8 120 44 | int | 2 300
//@p Line width | 0.02 0.9 0.25
//@p Background | 05050F | color
//@p Upside down | 0 1 0 | choice: No, Yes
#version 460 core
#include "lib.glsl"

float ground(vec2 p) { float l = lum(src(U(p)).rgb); return (p8 > 0.5 ? 1.0 - l : l) * p0; }

vec4 fx(vec2 uv) {
  vec2 half_ = C(vec2(1.0)); float far = 2.1 * max(half_.x, half_.y) / 0.5 * 0.75, sz = R() / max(uRes.x, uRes.y);
  vec2 c = C(uv) * sz / p3 * 1.15;
  // The camera circles the picture, which lies flat with its top away from us.
  float e = clamp(p1, 0.1, 1.5707), ce = cos(e), se = sin(e);
  vec3 f = vec3(0.0, -se, -ce), up = vec3(0.0, ce, -se), ro = vec3(0.0, p0 * 0.35, 0.0) - f * far;
  vec3 rd = normalize(f * 1.3 + vec3(1.0, 0.0, 0.0) * c.x - up * c.y);
  ro.xz = rot(p2) * ro.xz; rd.xz = rot(p2) * rd.xz;
  vec4 back = vec4(rgb(p7), 1.0); float a = src(uv).a;
  if (rd.y > -0.001) return vec4(back.rgb, a);
  // Only the slab between the highest peak and the floor matters.
  float t = max((p0 + 0.001 - ro.y) / rd.y, 0.0), end = -ro.y / rd.y, dt = (end - t) / 140.0, was = t; vec3 p = ro + rd * t;
  for (int i = 0; i < 141; i++) {
    p = ro + rd * t;
    if (abs(p.x) < half_.x && abs(p.z) < half_.y && p.y <= ground(p.xz) + 0.0005) {
      for (int k = 0; k < 5; k++) { float m = (was + t) * 0.5; p = ro + rd * m; if (p.y <= ground(p.xz)) t = m; else was = m; }
      p = ro + rd * t; break;
    }
    was = t; t += dt;
  }
  if (abs(p.x) >= half_.x || abs(p.z) >= half_.y || t > end + dt * 0.5) return vec4(back.rgb, a);
  vec4 k = src(U(p.xz)); vec2 g = abs(fract(p.xz * p5) - 0.5) * 2.0;
  if (p4 > 1.5) {
    float s = ground(p.xz + vec2(0.006, 0.0)) - ground(p.xz - vec2(0.006, 0.0)) + ground(p.xz + vec2(0.0, 0.006)) - ground(p.xz - vec2(0.0, 0.006));
    return vec4(k.rgb * clamp(1.0 - s * 6.0, 0.35, 1.6), a);
  }
  float l = smoothstep(1.0 - p6 - 0.12, 1.0 - p6 + 0.08, p4 < 0.5 ? max(g.x, g.y) : g.y);
  return vec4(mix(mix(back.rgb, k.rgb, 0.25), k.rgb * 1.2 + 0.1, l), a);
}
