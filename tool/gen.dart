// Reads the //@ header of every shader in shaders/fx and writes the filter
// catalogue (lib/engine/filters.g.dart) and the shader list in pubspec.yaml.
// Run: dart run tool/gen.dart
import 'dart:io';
import 'dart:math' as math;

// In step with palette() in shaders/fx/lib.glsl.
const palettes = [
  'Ember', 'Tide', 'Candy', 'Moss', 'Heatmap', //
  'Dusk', 'Handheld', 'Poster', 'Vapor', 'Rainbow', //
  'Sunset beach', 'Deep sea', 'Berry', 'Autumn', 'Ice', //
  'Toxic', 'Desert', 'Bubblegum', 'Noir', 'Gold leaf', //
  'Jungle', 'Flag', 'Acid', 'Riso', 'Rosewood', //
  'Aurora', 'Custom', //
];

/// The colors of each palette in lib.glsl, as "(position, ARGB)" pairs.
String paletteStops() {
  final glsl = File('shaders/fx/lib.glsl').readAsStringSync();
  String stop(double at, Iterable<double> rgb) =>
      '($at, 0xFF${rgb.map((v) => (v * 255).round().toRadixString(16).padLeft(2, '0')).join().toUpperCase()})';
  String line(int id) {
    if (palettes[id] == 'Custom') return '';
    // The one that is a formula.
    if (palettes[id] == 'Rainbow') {
      return [
        for (var i = 0; i < 7; i++)
          stop(i / 6, [0, 0.33, 0.67].map((p) => 0.5 + 0.5 * math.cos(2 * math.pi * (i / 6 + p)))),
      ].join(', ');
    }
    final row = RegExp('id == $id\\.0\\) \\{(.*)\\}').firstMatch(glsl)![1]!;
    final colors = RegExp(r'vec3\(([^)]*)\)').allMatches(row).toList();
    return [
      for (final (i, m) in colors.indexed) stop(i / (colors.length - 1), m[1]!.split(',').map(double.parse)),
    ].join(', ');
  }

  return [for (var i = 0; i < palettes.length; i++) '  [${line(i)}], // ${palettes[i]}\n'].join();
}
const categoryOrder = [
  'Color', 'Blur and light', 'Distort', 'Stylize', //
  'Glitch', 'Texture', 'Layer', 'Generate',
];

String q(String s) => "'${s.replaceAll("'", r"\'")}'";

void main() {
  final files = Directory('shaders/fx')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.frag'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final specs = <({int cat, bool isLayer, String name, String code})>[];
  for (final f in files) {
    final id = f.uri.pathSegments.last.replaceAll('.frag', '');
    Never fail(String why) => throw FormatException('$id: $why');
    var name = '', cat = '', blur = '', passes = '', layer = '', processor = '';
    final params = <String>[];
    for (final line in f.readAsLinesSync().where((l) => l.startsWith('//@'))) {
      if (line.startsWith('//@p ')) {
        final parts = line.substring(5).split('|').map((s) => s.trim()).toList();
        // A color setting has only a default, as RRGGBB.
        final nums = parts.length > 2 && parts[2] == 'color'
            ? [0.0, 16777215.0, int.parse(parts[1], radix: 16).toDouble()]
            : parts[1].split(RegExp(r'\s+')).map(double.parse).toList();
        if (nums.length != 3) fail('needs "min max default": $line');
        // Palettes are only ever added to, so headers needn't count them.
        if (parts.length > 2 && parts[2] == 'palette') nums[1] = palettes.length - 1;
        if (nums[2] < nums[0] || nums[2] > nums[1]) fail('default out of range: $line');
        final kindText = parts.length > 2 ? parts[2] : 'number';
        final kind = kindText.split(':').first.trim();
        final choices = switch (kind) {
          'choice' => kindText.split(':')[1].split(',').map((s) => s.trim()).toList(),
          'palette' => palettes,
          _ => const <String>[],
        };
        if (choices.isNotEmpty && choices.length != nums[1] + 1) fail('choice count: $line');
        final k = switch (kind) { 'int' => 'whole', _ => kind };
        var reach = '';
        if (parts.length > 3) {
          final [lo, hi] = parts[3].split(RegExp(r'\s+')).map(double.parse).toList();
          if (lo > nums[0] || hi < nums[1]) fail('reach is inside the range: $line');
          if (lo.sign != nums[0].sign) fail('reach crosses zero: $line');
          reach = ', reach: ($lo, $hi)';
        }
        params.add('ParamSpec(${q(parts[0])}, ${nums[0]}, ${nums[1]}, ${nums[2]}, '
            'ParamKind.$k${choices.isEmpty ? '' : ', choices: [${choices.map(q).join(', ')}]'}$reach)');
      } else if (line.startsWith('//@blur ')) {
        final p = line.substring(8).trim().split(' ');
        blur = ', blurParam: ${p[0]}, blurScale: ${p[1]}';
      } else if (line == '//@layer') {
        layer = ', isLayer: true';
      } else if (line == '//@processor') {
        processor = ', onProcessor: true';
      } else if (line.startsWith('//@passes ')) {
        passes = ', passes: ${line.substring(10).trim()}';
      } else {
        final p = line.substring(3).split('|').map((s) => s.trim()).toList();
        (name, cat) = (p[0], p[1]);
      }
    }
    final seeded = RegExp(r'SEED|seed2').hasMatch(f.readAsStringSync()) ? ', seeded: true' : '';
    if (params.length > 12) fail('more than 12 parameters');
    if (!categoryOrder.contains(cat)) fail('unknown category "$cat"');
    specs.add((
      cat: categoryOrder.indexOf(cat),
      isLayer: layer.isNotEmpty,
      name: name,
      code: '  FilterSpec(${q(id)}, ${q(name)}, ${q(cat)}, [\n'
          '${params.map((p) => '    $p,\n').join()}  ]$blur$passes$seeded$layer$processor),\n',
    ));
  }
  // Shapes come before the patterns.
  specs.sort((a, b) => a.cat != b.cat
      ? a.cat - b.cat
      : a.isLayer != b.isLayer
          ? (a.isLayer ? -1 : 1)
          : a.name.compareTo(b.name));
  File('lib/engine/filters.g.dart').writeAsStringSync(
      '// Generated by tool/gen.dart from the shader headers. Do not edit.\n'
      '// dart format off\n'
      "import 'filter.dart';\n\n"
      'const filterCategories = [${categoryOrder.map(q).join(', ')}];\n\n'
      'const customPalette = ${palettes.indexOf('Custom')};\n\n'
      '/// The colors of each palette, by number: where they sit from 0 to 1, and ARGB.\n'
      'const paletteStops = <List<ColorStop>>[\n${paletteStops()}];\n\n'
      'const allFilters = <FilterSpec>[\n${specs.map((s) => s.code).join()}];\n');

  final pub = File('pubspec.yaml');
  final text = pub.readAsStringSync();
  const a = '    # shaders:begin (tool/gen.dart)\n', b = '    # shaders:end\n';
  final list = ['shaders/compose.frag', 'shaders/blur.frag', for (final f in files) 'shaders/fx/${f.uri.pathSegments.last}'];
  pub.writeAsStringSync(text.replaceRange(text.indexOf(a) + a.length, text.indexOf(b),
      list.map((s) => '    - $s\n').join()));
  stdout.writeln('${specs.length} filters');
}
