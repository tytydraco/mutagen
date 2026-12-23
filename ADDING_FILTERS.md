# Adding a filter

Add one file, `shaders/fx/<id>.frag`, then run `dart run tool/gen.dart`. The
filter then shows up in the browser, in mutation and in the tests.

    //@ Name | Category
    //@p Amount | 0 1 0.5              name | min max default
    //@p Angle | 0 360 0 | deg         degrees; the shader gets radians
    //@p Tint | 0 1 0.1 | hue          position on the color wheel
    //@p Size | 0.01 1 0.1 | log       finer control at small values
    //@p Count | 1 9 3 | int
    //@p Style | 0 1 0 | choice: Soft, Hard
    //@p Colors | 0 9 0 | palette      use palette(id, 0..1)
    #version 460 core
    #include "lib.glsl"

    vec4 fx(vec2 uv) {
      vec4 c = src(uv);
      return vec4(c.rgb * p0, c.a);
    }

- Settings arrive in order as `p0` to `p11`. `SEED` is the random seed.
- Express lengths as fractions of the short side, with `C`, `U` and `L` from
  `lib.glsl`, so that thumbnails and exports match.
- For a blurred copy of the picture, add `//@blur <setting number> <scale>` and
  `#define BLUR` before the include, then read it with `blr(uv)`.
- `//@passes 8` runs the shader on its own output; `uPass.x` is the pass number.
- Don't rename a file or reorder settings: saved recipes refer to both. New
  settings go at the end.
