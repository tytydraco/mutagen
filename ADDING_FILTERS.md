# Adding a filter

Add one file, `shaders/fx/<id>.frag`, then run `dart run tool/gen.dart`. The
filter then shows up in the list and in the tests.

    //@ Name | Category
    //@p Amount | 0 1 0.5              name | min max default
    //@p Angle | 0 360 0 | deg         degrees; the shader gets radians
    //@p Tint | 0 1 0.1 | hue          position on the color wheel
    //@p Ink | FF8800 | color           an exact color; use rgb(p0)
    //@p Size | 0.01 1 0.1 | log       finer control at small values
    //@p Count | 1 9 3 | int
    //@p Style | 0 1 0 | choice: Soft, Hard
    //@p Zoom | 0.5 4 1 | number | 0.05 40    may be stretched to 0.05..40
    //@p Colors | 0 9 0 | palette      use palette(id, 0..1), one setting at most
    #version 460 core
    #include "lib.glsl"

    vec4 fx(vec2 uv) {
      vec4 c = src(uv);
      return vec4(c.rgb * p0, c.a);
    }

- Settings arrive in order as `p0` to `p11`. `SEED` is the random seed.
- Express lengths as fractions of the short side, with `C`, `U` and `L` from
  `lib.glsl`, so that thumbnails and exports match.
- The last field is for the slider range in Settings, which lets people go past
  the usual minimum and maximum. Give the furthest values that still do something
  and don't leave a blank picture. Without it, the usual range is final. Loops
  need a fixed length, so that no value can freeze the device.
- Choosing a palette sets a choice to its option named `Palette`, and a setting
  named `Colored` to 1 if it is 0, so that the palette shows.
- For a blurred copy of the picture, add `//@blur <setting number> <scale>` and
  `#define BLUR` before the include, then read it with `blr(uv)`.
- `//@layer` lays the result over what is below, instead of replacing it, and
  gives an opaque white `src`. Use it for something with see-through parts, as
  the shapes in `shape.glsl` do.
- `//@passes 8` runs the shader on its own output; `uPass.x` is the pass number.
- `//@processor` means that `_top` in `renderer.dart` hands the work to Dart code,
  as it does for `neon.dart`. That is slow, so only use it for what a shader can't
  do.
- Don't rename a file or reorder settings: saved pictures refer to both. New
  settings go at the end. To merge a filter into another, translate its settings
  in `_merged` in `lib/engine/genome.dart`.
