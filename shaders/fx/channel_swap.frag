//@ Channel swap | Color
//@p Order | 0 4 0 | choice: GBR, BRG, GRB, RBG, BGR
//@p Amount | 0 1 1 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = p0 < 0.5 ? c.gbr : p0 < 1.5 ? c.brg : p0 < 2.5 ? c.grb : p0 < 3.5 ? c.rbg : c.bgr;
  return vec4(mix(c.rgb, v, p1), c.a);
}
