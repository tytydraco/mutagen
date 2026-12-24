// Shared by every filter. A filter defines `vec4 fx(vec2 uv)` and returns a
// straight-alpha colour. See ADDING_FILTERS.md.
//
// Flutter's web backend runs these as SkSL, so stick to its subset: constant
// loop bounds, no integer % or bit operations, no round() or tanh(), and no
// array lookups with a computed index.
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec4 uRes;   // width, height, flip textures vertically (0/1), seed
uniform vec4 uA;     // parameters 0-3
uniform vec4 uB;     // parameters 4-7
uniform vec4 uC;     // parameters 8-11
uniform vec4 uK0;    // the colors of a custom palette, and where each one sits
uniform vec4 uK1;
uniform vec4 uK2;
uniform vec4 uK3;
uniform vec4 uK4;
uniform vec4 uK5;
uniform vec4 uK6;
uniform vec4 uK7;
uniform vec2 uPass;  // pass index, pass count
uniform sampler2D uTex;
#ifdef BLUR
uniform sampler2D uBlur;  // uTex after a Gaussian blur, for filters with @blur
#endif

out vec4 fragColor;

#define p0 uA.x
#define p1 uA.y
#define p2 uA.z
#define p3 uA.w
#define p4 uB.x
#define p5 uB.y
#define p6 uB.z
#define p7 uB.w
#define p8 uC.x
#define p9 uC.y
#define p10 uC.z
#define p11 uC.w
#define SEED uRes.w
#define PI 3.14159265
#define TAU 6.28318531

// Lengths are fractions of the short side, so a thumbnail matches the export.
float R() { return min(uRes.x, uRes.y); }
vec2 px() { return 1.0 / uRes.xy; }
vec2 C(vec2 uv) { return (uv - 0.5) * uRes.xy / R(); }  // centred, aspect-true
vec2 U(vec2 p) { return p * R() / uRes.xy + 0.5; }      // and back
vec2 L(vec2 d) { return d * R() / uRes.xy; }            // offset to uv offset

vec2 mir(vec2 u) { return 1.0 - abs(mod(u, 2.0) - 1.0); }
vec2 flipY(vec2 u) { return vec2(u.x, mix(u.y, 1.0 - u.y, uRes.z)); }
vec4 unpre(vec4 c) { return c.a > 0.0 ? vec4(c.rgb / c.a, c.a) : vec4(0.0); }
vec4 src(vec2 u) { return unpre(texture(uTex, flipY(mir(u)))); }
#ifdef BLUR
vec4 blr(vec2 u) { return unpre(texture(uBlur, flipY(mir(u)))); }
#endif

float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
float sat1(float x) { return clamp(x, 0.0, 1.0); }
vec3 sat3(vec3 x) { return clamp(x, 0.0, 1.0); }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, s, -s, c); }

float hash1(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}
vec2 hash2(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.xx + q.yz) * q.zy);
}
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
             mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 5; i++) { v += a * noise(p); p = rot(0.6) * p * 2.03 + 17.1; a *= 0.5; }
  return v / 0.97;
}
vec2 seed2() { return vec2(SEED * 1.37, SEED * 0.71); }

vec3 hsv(vec3 c) {
  vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
  return c.z * mix(vec3(1.0), sat3(p - 1.0), c.y);
}
vec3 toHsv(vec3 c) {
  vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
  vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
  vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
  float d = q.x - min(q.w, q.y);
  return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-5)), d / (q.x + 1e-5), q.x);
}
vec3 hueRot(vec3 c, float a) {  // rotate around the grey axis
  vec3 k = vec3(0.57735);
  return c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a));
}
vec3 rgb(float v) {  // unpacks a color setting
  return vec3(floor(v / 65536.0), mod(floor(v / 256.0), 256.0), mod(v, 256.0)) / 255.0;
}
float hueDist(float a, float b) { return abs(fract(a - b + 0.5) - 0.5); }

vec3 ramp4(float t, vec3 a, vec3 b, vec3 c, vec3 d) {
  t = sat1(t) * 3.0;
  return t < 1.0 ? mix(a, b, t) : t < 2.0 ? mix(b, c, t - 1.0) : mix(c, d, t - 2.0);
}
// Each color takes over from the one before it. Unused ones repeat the last.
vec3 blendTo(vec3 v, vec4 a, vec4 b, float t) { return mix(v, b.rgb, sat1((t - a.w) / max(b.w - a.w, 1e-4))); }
vec3 custom(float t) {
  t = sat1(t);
  vec3 v = blendTo(uK0.rgb, uK0, uK1, t);
  v = blendTo(v, uK1, uK2, t); v = blendTo(v, uK2, uK3, t); v = blendTo(v, uK3, uK4, t);
  v = blendTo(v, uK4, uK5, t); v = blendTo(v, uK5, uK6, t); return blendTo(v, uK6, uK7, t);
}
// Keep this list in step with palettes in tool/gen.dart, which also reads the
// colors from here for the palette editor.
vec3 palette(float id, float t) {
  vec3 a = vec3(0.0), b = a, c = a, d = a;
  id = floor(id + 0.5);
  if (id == 26.0) return custom(t);
  if (id == 0.0) { a = vec3(.04,.02,.10); b = vec3(.55,.06,.38); c = vec3(.98,.45,.16); d = vec3(1.,.95,.70); }
  if (id == 1.0) { a = vec3(.02,.05,.16); b = vec3(.02,.34,.50); c = vec3(.35,.78,.72); d = vec3(.96,.98,.86); }
  if (id == 2.0) { a = vec3(.13,.03,.29); b = vec3(.86,.11,.50); c = vec3(.20,.72,.92); d = vec3(.98,.98,.72); }
  if (id == 3.0) { a = vec3(.05,.10,.06); b = vec3(.22,.38,.17); c = vec3(.74,.69,.30); d = vec3(.97,.93,.78); }
  if (id == 4.0) { a = vec3(.0,.0,.35); b = vec3(.0,.75,.75); c = vec3(.95,.90,.10); d = vec3(.85,.05,.05); }
  if (id == 5.0) { a = vec3(.10,.09,.12); b = vec3(.36,.30,.42); c = vec3(.85,.62,.60); d = vec3(1.,.93,.86); }
  if (id == 6.0) { a = vec3(.06,.22,.06); b = vec3(.19,.38,.19); c = vec3(.55,.67,.06); d = vec3(.75,.85,.30); }
  if (id == 7.0) { a = vec3(.07,.02,.02); b = vec3(.62,.05,.05); c = vec3(.93,.80,.68); d = vec3(1.,1.,.97); }
  if (id == 8.0) { a = vec3(.09,.04,.35); b = vec3(.40,.35,.95); c = vec3(1.,.55,.75); d = vec3(1.,.92,.55); }
  if (id == 10.0) { a = vec3(.13,.08,.30); b = vec3(.76,.22,.42); c = vec3(.99,.56,.36); d = vec3(1.,.88,.62); }
  if (id == 11.0) { a = vec3(.0,.03,.10); b = vec3(.0,.18,.35); c = vec3(.05,.55,.62); d = vec3(.72,1.,.86); }
  if (id == 12.0) { a = vec3(.12,.01,.10); b = vec3(.45,.03,.32); c = vec3(.86,.20,.45); d = vec3(1.,.80,.84); }
  if (id == 13.0) { a = vec3(.14,.05,.03); b = vec3(.52,.16,.06); c = vec3(.88,.50,.10); d = vec3(.98,.88,.55); }
  if (id == 14.0) { a = vec3(.05,.08,.18); b = vec3(.24,.42,.68); c = vec3(.62,.84,.96); d = vec3(1.,1.,1.); }
  if (id == 15.0) { a = vec3(.03,.06,.02); b = vec3(.12,.42,.05); c = vec3(.62,.95,.08); d = vec3(.98,1.,.70); }
  if (id == 16.0) { a = vec3(.20,.09,.12); b = vec3(.62,.30,.22); c = vec3(.91,.66,.42); d = vec3(.99,.93,.80); }
  if (id == 17.0) { a = vec3(.30,.10,.45); b = vec3(.98,.40,.70); c = vec3(.55,.82,1.); d = vec3(1.,.96,.80); }
  if (id == 18.0) { a = vec3(.0,.0,.0); b = vec3(.22,.22,.25); c = vec3(.62,.61,.60); d = vec3(1.,.98,.94); }
  if (id == 19.0) { a = vec3(.08,.05,.02); b = vec3(.42,.26,.06); c = vec3(.86,.65,.20); d = vec3(1.,.95,.70); }
  if (id == 20.0) { a = vec3(.02,.08,.09); b = vec3(.04,.36,.26); c = vec3(.50,.70,.20); d = vec3(1.,.88,.40); }
  if (id == 21.0) { a = vec3(.03,.10,.32); b = vec3(.80,.10,.18); c = vec3(.98,.96,.92); d = vec3(.20,.50,.80); }
  if (id == 22.0) { a = vec3(.05,.0,.20); b = vec3(.95,.0,.60); c = vec3(.95,.95,.0); d = vec3(.0,.95,.80); }
  if (id == 23.0) { a = vec3(.10,.22,.55); b = vec3(.0,.60,.55); c = vec3(1.,.42,.40); d = vec3(1.,.93,.45); }
  if (id == 24.0) { a = vec3(.15,.04,.06); b = vec3(.45,.16,.18); c = vec3(.78,.52,.44); d = vec3(.96,.88,.80); }
  if (id == 25.0) { a = vec3(.03,.04,.15); b = vec3(.16,.20,.55); c = vec3(.10,.80,.55); d = vec3(.85,1.,.65); }
  return id == 9.0 ? 0.5 + 0.5 * cos(TAU * (t + vec3(0.0, 0.33, 0.67))) : ramp4(t, a, b, c, d);
}

vec4 fx(vec2 uv);

void main() {
  vec4 c = fx(FlutterFragCoord().xy / uRes.xy);
  c = clamp(c, 0.0, 1.0);
  fragColor = vec4(c.rgb * c.a, c.a);
}
