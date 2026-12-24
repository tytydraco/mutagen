#version 460 core
#include "fx/lib.glsl"
// Blends a filter's result over its input: uA = opacity, blend mode, mask
// kind, mask invert. uB = mask position, softness, scale, angle. uC.x = which
// part of the picture to affect, and 1 to lay the result over the input as a
// layer of its own instead of replacing it.
// Keep the mode and mask numbers in step with lib/engine/blend.dart.
uniform sampler2D uTop;

float dodge(float a, float b) { return b >= 0.999 ? 1.0 : min(a / (1.0 - b), 1.0); }
float burn(float a, float b) { return b <= 0.001 ? 0.0 : 1.0 - min((1.0 - a) / b, 1.0); }
float hard(float a, float b) { return b < 0.5 ? 2.0 * a * b : 1.0 - 2.0 * (1.0 - a) * (1.0 - b); }
float soft(float a, float b) {
  float d = a <= 0.25 ? ((16.0 * a - 12.0) * a + 4.0) * a : sqrt(a);
  return b < 0.5 ? a - (1.0 - 2.0 * b) * a * (1.0 - a) : a + (2.0 * b - 1.0) * (d - a);
}
float ch(float m, float a, float b) {
  if (m < 10.0) {
    if (m < 2.0) return b;
    if (m < 3.0) return a * b;
    if (m < 4.0) return 1.0 - (1.0 - a) * (1.0 - b);
    if (m < 5.0) return hard(b, a);
    if (m < 6.0) return soft(a, b);
    if (m < 7.0) return hard(a, b);
    if (m < 8.0) return dodge(a, b);
    if (m < 9.0) return burn(a, b);
    return a + b - 1.0;
  }
  if (m < 20.0) {
    if (m < 11.0) return a + b;
    if (m < 12.0) return a - b;
    if (m < 13.0) return abs(a - b);
    if (m < 14.0) return a + b - 2.0 * a * b;
    if (m < 15.0) return a / max(b, 0.004);
    if (m < 16.0) return a - b + 0.5;
    if (m < 17.0) return a + b - 0.5;
    if (m < 18.0) return min(a, b);
    if (m < 19.0) return max(a, b);
    return b < 0.5 ? burn(a, 2.0 * b) : dodge(a, 2.0 * b - 1.0);
  }
  if (m < 21.0) return a + 2.0 * b - 1.0;
  if (m < 22.0) return b < 0.5 ? min(a, 2.0 * b) : max(a, 2.0 * b - 1.0);
  if (m < 23.0) return step(1.0, a + b);
  if (m < 24.0) return 1.0 - abs(1.0 - a - b);
  if (m < 25.0) return b >= 0.999 ? 1.0 : min(a * a / (1.0 - b), 1.0);
  if (m < 26.0) return a >= 0.999 ? 1.0 : min(b * b / (1.0 - a), 1.0);
  if (m < 27.0) return min(a, b) - max(a, b) + 1.0;
  return b - a;
}
// The bitwise modes, one bit at a time because web shaders lack ^, & and |.
float bits(float op, float a, float b) {
  a = floor(sat1(a) * 255.0 + 0.5); b = floor(sat1(b) * 255.0 + 0.5);
  float o = 0.0, w = 1.0;
  for (int i = 0; i < 8; i++) {
    float x = mod(a, 2.0), y = mod(b, 2.0);
    o += w * (op < 0.5 ? abs(x - y) : op < 1.5 ? x * y : max(x, y));
    a = floor(a * 0.5); b = floor(b * 0.5); w *= 2.0;
  }
  return o / 255.0;
}
float ch2(float m, float a, float b) {
  if (m < 41.0) {
    if (m < 33.0) return (a + b) * 0.5;
    if (m < 34.0) return sqrt(a * b);
    if (m < 35.0) return sqrt(a * a + b * b);
    if (m < 36.0) return 2.0 * a * b / max(a + b, 0.004);
    if (m < 37.0) return 0.5 - 0.25 * cos(PI * a) - 0.25 * cos(PI * b);
    if (m < 38.0) return a + b < 1.0 ? 0.5 * a / max(1.0 - b, 0.004) : 1.0 - 0.5 * (1.0 - b) / max(a, 0.004);
    if (m < 39.0) return a + b < 1.0 ? 0.5 * b / max(1.0 - a, 0.004) : 1.0 - 0.5 * (1.0 - a) / max(b, 0.004);
    if (m < 40.0) return 1.0 - (1.0 - a) * (1.0 - a) / max(b, 0.004);
    return 1.0 - (1.0 - b) * (1.0 - b) / max(a, 0.004);
  }
  if (m < 42.0) return pow(max(a, 0.002), 1.0 / max(b, 0.02));
  if (m < 43.0) return pow(max(a, 0.002), b);
  if (m < 44.0) return fract((a + b) * 0.999);
  if (m < 45.0) return mod(a, max(b, 0.02)) / max(b, 0.02);
  if (m < 48.0) return bits(m - 45.0, a, b);
  if (m < 49.0) return 0.5 + 0.5 * sin((a - b) * TAU * 2.0);
  if (m < 50.0) return 1.0 - abs(mod(a * b * 8.0, 2.0) - 1.0);
  if (m < 58.0) return 1.0 - abs(a - b);
  return smoothstep(-0.02, 0.02, a - b);
}
vec3 clipC(vec3 c) {
  float l = lum(c), n = min(c.r, min(c.g, c.b)), x = max(c.r, max(c.g, c.b));
  if (n < 0.0) c = l + (c - l) * l / max(l - n, 1e-4);
  if (x > 1.0) c = l + (c - l) * (1.0 - l) / max(x - l, 1e-4);
  return c;
}
vec3 setLum(vec3 c, float l) { return clipC(c + l - lum(c)); }
vec3 blend(float m, vec3 a, vec3 b) {
  if (m < 27.5) return vec3(ch(m, a.r, b.r), ch(m, a.g, b.g), ch(m, a.b, b.b));
  if (m > 31.5) {
    if (m < 49.5 || (m > 56.5 && m < 58.5)) return vec3(ch2(m, a.r, b.r), ch2(m, a.g, b.g), ch2(m, a.b, b.b));
    if (m < 50.5) return lum(a) < lum(b) ? a : b;
    if (m < 51.5) return lum(a) > lum(b) ? a : b;
    if (m < 53.5) {
      vec3 x = toHsv(a), y = toHsv(b);
      return m < 52.5 ? hsv(vec3(fract(x.x + y.x), x.y, x.z)) : hsv(vec3(x.xy, y.z));
    }
    if (m < 54.5) return a + b - lum(b);
    if (m < 55.5) return a * lum(b);
    if (m < 56.5) return 1.0 - (1.0 - a) * (1.0 - lum(b));
    return b;  // the woven modes, which only change where it shows
  }
  vec3 ha = toHsv(a), hb = toHsv(b);
  if (m < 28.5) return setLum(hsv(vec3(hb.x, ha.y, ha.z)), lum(a));
  if (m < 29.5) return setLum(hsv(vec3(ha.x, hb.y, ha.z)), lum(a));
  if (m < 30.5) return setLum(b, lum(a));
  return setLum(a, lum(b));
}
// Flat tests, not else-if: web shaders limit how deeply branches nest.
float mask(vec2 uv, vec3 a) {
  float m = uA.z, t = 0.0; vec2 p = C(uv);
  if (m < 0.5) return 1.0;
  if (m > 0.5 && m < 1.5) t = lum(a);
  if (m > 1.5 && m < 2.5) t = 1.0 - abs(lum(a) - uB.x) * 2.0 - 0.5 + uB.x;
  if (m > 2.5 && m < 3.5) t = 1.0 - length(p);
  if (m > 3.5 && m < 4.5) t = (rot(-uB.w) * p).x + 0.5;
  if (m > 4.5 && m < 5.5) t = (fbm(p * uB.z + seed2()) - 0.5) * 1.6 + 0.5;
  if (m > 5.5 && m < 6.5) t = 0.5 + 0.5 * sin((rot(-uB.w) * p).x * uB.z * TAU);
  if (m > 6.5 && m < 7.5) t = toHsv(a).y;
  if (m > 7.5 && m < 8.5) t = 1.0 - hueDist(toHsv(a).x, uB.x) * 4.0 - 0.5 + uB.x;
  if (m > 8.5 && m < 9.5) {
    vec2 d = L(vec2(0.004 + 1.0 / R()));
    t = 3.0 * (length(src(uv + vec2(d.x, 0)).rgb - src(uv - vec2(d.x, 0)).rgb) + length(src(uv + vec2(0, d.y)).rgb - src(uv - vec2(0, d.y)).rgb));
  }
  if (m > 9.5 && m < 10.5) t = 0.5 + 0.5 * sin(length(p) * uB.z * TAU);
  if (m > 10.5 && m < 11.5) { vec2 s = sin(rot(-uB.w) * p * uB.z * PI); t = 0.5 + 0.5 * s.x * s.y * 2.0; }
  if (m > 11.5 && m < 12.5) t = 1.0 - length(fract(rot(-uB.w) * p * uB.z) - 0.5) * 1.4;
  if (m > 12.5 && m < 13.5) {
    vec2 q = p * uB.z + 60.0, id = vec2(0.0); float n = 9.0;
    for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
      vec2 i = floor(q) + vec2(float(x), float(y)); float l = length(q - i - hash2(i + SEED));
      if (l < n) { n = l; id = i; }
    }
    t = hash(id + SEED + 3.0);
  }
  if (m > 13.5 && m < 14.5) t = 0.5 + 0.5 * sin((atan(p.y, p.x) + uB.w) * floor(uB.z + 0.5));
  if (m > 14.5 && m < 15.5) t = max(abs(uv.x - 0.5), abs(uv.y - 0.5)) * 2.0;
  if (m > 15.5 && m < 16.5) t = 0.5 + 0.5 * sin(atan(p.y, p.x) + uB.w + length(p) * uB.z * TAU);
  if (m > 16.5) { vec2 q = p * uB.z * 0.6 + seed2(); t = 0.5 + 0.5 * sin((p.x + fbm(q + fbm(q) * 2.0) * 1.5) * uB.z * 3.0); }
  return smoothstep(uB.x - uB.y - 0.005, uB.x + uB.y + 0.005, t);
}
vec4 fx(vec2 uv) {
  vec4 a = src(uv), b = unpre(texture(uTop, flipY(uv)));
  float k = mask(uv, a.rgb); k = mix(k, 1.0 - k, uA.w) * uA.x;
  float m = floor(uA.y + 0.5);
  if (m > 0.5 && m < 1.5) k = step(hash(floor(uv * uRes.xy) + SEED) + 0.0001, k);
  if (m > 58.5) {
    vec2 g = floor(C(uv) * 110.0 + 500.0);
    k *= m < 59.5 ? mod(g.y, 2.0) : mod(g.x + g.y, 2.0);
  }
  vec3 v = sat3(blend(m, a.rgb, b.rgb));
  float w = floor(uC.x + 0.5);
  if (w > 0.5) {
    if (w < 1.5) v = vec3(v.r, a.gb);
    else if (w < 2.5) v = vec3(a.r, v.g, a.b);
    else if (w < 3.5) v = vec3(a.rg, v.b);
    else if (w < 4.5) v = setLum(a.rgb, lum(v));
    else if (w < 5.5) v = setLum(v, lum(a.rgb));
    else {
      vec3 x = toHsv(a.rgb), y = toHsv(v);
      v = w < 6.5 ? hsv(vec3(y.x, x.yz)) : hsv(vec3(x.x, y.y, x.z));
    }
    v = sat3(v);
  }
  v = mix(b.rgb, v, a.a);
  if (uC.y > 0.5) {
    k *= b.a;
    float w2 = a.a * (1.0 - k), all = k + w2;
    return vec4((a.rgb * w2 + v * k) / max(all, 0.001), all);
  }
  float o = mix(a.a, b.a, k);
  return vec4(mix(a.rgb * a.a, v * b.a, k) / max(o, 0.001), o);
}
