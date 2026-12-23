#version 460 core
#include "fx/lib.glsl"
// Gaussian blur for small radii, which some of Flutter's own blur backends
// round down to nothing. uA.x is sigma in pixels, up to about 1.5.
vec4 fx(vec2 uv) {
  vec4 a = vec4(0.0); float w = 0.0;
  for (int y = -3; y < 4; y++) for (int x = -3; x < 4; x++) {
    vec2 d = vec2(float(x), float(y));
    float k = exp(-dot(d, d) / (2.0 * p0 * p0));
    a += src(uv + d * px()) * k; w += k;
  }
  return a / w;
}
