//@ 3D fractal | Generate
//@p Power | 2 14 8 | number | 2 30
//@p Zoom | 0.5 6 1 | log | 0.2 40
//@p Turn | 0 360 40 | deg
//@p Tilt | -90 90 29 | deg
//@p Palette | 0 9 8 | palette
//@p Color cycles | 0.2 5 1.1 | number | 0.02 50
//@p Glow | 0 1 0.3 | number | 0 5
//@p Background | 14102E | color
#version 460 core
#include "lib.glsl"

// Distance to the surface, and how close the point's path came to the center.
vec2 bulb(vec3 p) {
  vec3 z = p; float d = 1.0, r = length(z), near = 9.0;
  for (int i = 0; i < 7; i++) {
    if (r > 2.0) break;
    float a = acos(clamp(z.z / max(r, 1e-5), -1.0, 1.0)) * p0, b = atan(z.y, z.x) * p0, k = pow(r, p0 - 1.0);
    d = k * p0 * d + 1.0; z = k * r * vec3(sin(a) * cos(b), sin(a) * sin(b), cos(a)) + p;
    r = length(z); near = min(near, r);
  }
  return vec2(0.5 * log(max(r, 1e-5)) * r / d, near);
}

vec4 fx(vec2 uv) {
  vec3 ro = vec3(0.0, 0.0, -2.6), rd = normalize(vec3(C(uv) / p1, 0.95)); float t = 1.1, n = 0.0, a = src(uv).a;
  ro.yz = rot(p3) * ro.yz; rd.yz = rot(p3) * rd.yz; ro.xz = rot(p2) * ro.xz; rd.xz = rot(p2) * rd.xz;
  for (int i = 0; i < 90; i++) {
    vec3 p = ro + rd * t; vec2 d = bulb(p);
    if (d.x < 0.0012 / max(p1, 1.0)) {
      vec2 e = vec2(0.002 / max(p1, 1.0), 0.0);
      vec3 m = normalize(vec3(bulb(p + e.xyy).x, bulb(p + e.yxy).x, bulb(p + e.yyx).x) - d.x + 1e-7);
      float l = 0.25 + 0.95 * max(dot(m, normalize(ro + vec3(1.0, 1.0, 0.0))), 0.0);
      float c = 1.0 - abs(mod(d.y * p5, 2.0) - 1.0);
      return vec4(palette(p4, c) * l * (1.0 - n / 110.0), a);
    }
    t += d.x; n += 1.0; if (t > 5.0) break;
  }
  return vec4(rgb(p7) + palette(p4, 0.7) * p6 * n / 70.0, a);
}
