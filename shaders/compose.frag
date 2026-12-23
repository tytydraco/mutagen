#version 460 core
#include "fx/lib.glsl"
// Blends a filter's result over its input: uA = opacity, blend mode, mask
// kind, mask invert. uB = mask position, softness, scale, angle.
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
vec3 clipC(vec3 c) {
  float l = lum(c), n = min(c.r, min(c.g, c.b)), x = max(c.r, max(c.g, c.b));
  if (n < 0.0) c = l + (c - l) * l / max(l - n, 1e-4);
  if (x > 1.0) c = l + (c - l) * (1.0 - l) / max(x - l, 1e-4);
  return c;
}
vec3 setLum(vec3 c, float l) { return clipC(c + l - lum(c)); }
vec3 blend(float m, vec3 a, vec3 b) {
  if (m < 27.5) return vec3(ch(m, a.r, b.r), ch(m, a.g, b.g), ch(m, a.b, b.b));
  vec3 ha = toHsv(a), hb = toHsv(b);
  if (m < 28.5) return setLum(hsv(vec3(hb.x, ha.y, ha.z)), lum(a));
  if (m < 29.5) return setLum(hsv(vec3(ha.x, hb.y, ha.z)), lum(a));
  if (m < 30.5) return setLum(b, lum(a));
  return setLum(a, lum(b));
}
float mask(vec2 uv, vec3 a) {
  float m = uA.z, t; vec2 p = C(uv);
  if (m < 0.5) return 1.0;
  if (m < 1.5) t = lum(a);
  else if (m < 2.5) t = 1.0 - abs(lum(a) - uB.x) * 2.0 - 0.5 + uB.x;
  else if (m < 3.5) t = 1.0 - length(p);
  else if (m < 4.5) t = (rot(-uB.w) * p).x + 0.5;
  else if (m < 5.5) t = (fbm(p * uB.z + seed2()) - 0.5) * 1.6 + 0.5;
  else if (m < 6.5) t = 0.5 + 0.5 * sin((rot(-uB.w) * p).x * uB.z * TAU);
  else if (m < 7.5) t = toHsv(a).y;
  else t = 1.0 - hueDist(toHsv(a).x, uB.x) * 4.0 - 0.5 + uB.x;
  return smoothstep(uB.x - uB.y - 0.005, uB.x + uB.y + 0.005, t);
}
vec4 fx(vec2 uv) {
  vec4 a = src(uv), b = unpre(texture(uTop, flipY(uv)));
  float k = mask(uv, a.rgb); k = mix(k, 1.0 - k, uA.w) * uA.x;
  float m = floor(uA.y + 0.5);
  if (m > 0.5 && m < 1.5) k = step(hash(floor(uv * uRes.xy) + SEED) + 0.0001, k);
  vec3 v = sat3(blend(m, a.rgb, b.rgb));
  v = mix(b.rgb, v, a.a);
  float o = mix(a.a, b.a, k);
  return vec4(mix(a.rgb * a.a, v * b.a, k) / max(o, 0.001), o);
}
