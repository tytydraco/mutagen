import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/engine/layer_image.dart';
import 'package:mutagen/scope.dart';
import 'package:mutagen/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pictures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Session s;

  Future<List<int>> pixel(Genome g, [int x = 10, int y = 10]) async {
    final out = await s.renderer.render(g, s.work);
    final d = (await out.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
    final i = (y * out.width + x) * 4;
    out.dispose();
    return [for (var c = 0; c < 4; c++) d.getUint8(i + c)];
  }

  Matcher near(List<int> color) => pairwiseCompare<int, int>(color, (a, b) => (a - b).abs() <= 2, 'near');

  Gene flat(int rgb) {
    final g = Gene(filterId: 'flat_color');
    return g.withValue(g.spec.params.indexWhere((p) => p.name == 'Color'), rgb.toDouble());
  }

  setUp(() async {
    final folder = await Directory.systemTemp.createTemp('mutagen');
    addTearDown(() => folder.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (_) async => folder.path);
    SharedPreferences.setMockInitialValues({});
    s = Session();
    await s.start();
    await s.openImage((await corners().toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  });

  final invert = Gene(filterId: 'invert');

  test('filters in a group leave the rest alone', () async {
    // Half of a green layer, turned to magenta by a filter in its group.
    final layer = Gene.group(Genome([flat(0x00FF00), invert], 0, Start.empty));
    expect(await pixel(Genome([layer])), near([255, 0, 255, 255]));
    expect(await pixel(Genome([layer.copyWith(opacity: 0.5)]), 10, 30), near([128, 0, 255, 255]));
    expect(await pixel(Genome([layer.copyWith(blend: BlendKind.multiply)]), 50, 30), near([255, 0, 255, 255]));
    expect(await pixel(Genome([layer.copyWith(blend: BlendKind.multiply)]), 50, 10), near([0, 0, 0, 255]));
    // A filter alone has nothing to change on an empty layer.
    expect(await pixel(Genome([Gene.group(Genome([invert], 0, Start.empty))])), near([255, 0, 0, 255]));
    // Filters over everything below act as one.
    final both = Gene.group(Genome([invert, flat(0x0000FF)], 0));
    expect(await pixel(Genome([both.copyWith(opacity: 0.5)])), near([128, 0, 128, 255]));
    expect(await pixel(Genome([Gene.group(Genome([invert]))])), near([0, 255, 255, 255]));
    // A copy of the picture ignores the filters below it.
    final copy = Gene.group(Genome([invert], 0, Start.picture));
    expect(await pixel(Genome([flat(0), copy])), near([0, 255, 255, 255]));
    // The same, two groups down.
    expect(await pixel(Genome([Gene.group(Genome([layer, invert], 0, Start.empty))])), near([0, 255, 0, 255]));
  });

  test('putting something in a group and taking it out looks the same', () async {
    for (final g in [
      flat(0x408020).copyWith(blend: BlendKind.multiply, opacity: 0.7),
      flat(0x408020).copyWith(affects: AffectKind.hue),
      invert.copyWith(opacity: 0.3),
      invert.copyWith(blend: BlendKind.difference, mask: MaskKind.radial),
    ]) {
      for (final (x, y) in [(5, 5), (50, 10), (10, 30)]) {
        final one = Genome([g]), was = await pixel(one, x, y);
        expect(await pixel(one.wrap(0), x, y), near(was));
        expect(await pixel(one.wrap(0).ungroup(0), x, y), near(was));
        expect(await pixel(one.wrap(0).wrap(0), x, y), near(was));
      }
    }
  });

  test('a group is shown alone, or with what it changes', () async {
    final layer = Gene.group(Genome([flat(0x00FF00)], 0, Start.empty), name: 'Layer');
    final filters = Gene.group(Genome([invert]));
    s.apply(Genome([flat(0xFF0000), filters.copyWith(opacity: 0.2), layer.copyWith(enabled: false)]), 'Test');
    final a = LayerScope(s, layer.id), b = LayerScope(s, filters.id);
    expect((a.exists, a.isLayer, a.parent!.$2, b.isLayer), (true, true, 2, false));
    expect(await pixel(a.alone(a.genome)), near([0, 255, 0, 255]));
    expect(await pixel(b.alone(b.genome)), near([0, 255, 255, 255]));
    expect(b.alone(b.genome), same(b.alone(b.genome)));
    expect(b.whole(b.genome), same(s.genome));
    a.apply(Genome([flat(0x0000FF)], 0, Start.empty), 'Blue');
    expect(await pixel(a.alone(a.genome)), near([0, 0, 255, 255]));
    await s.undo();
    await s.undo();
    expect(a.exists, isFalse);
    expect(a.genome.genes, isEmpty);
  });

  test('a flattened group stays a layer, survives a restart, and can be undone', () async {
    final inside = Genome([flat(0x00FF00), invert, invert.copyWith(mask: MaskKind.radial)], 0, Start.empty);
    final group = Gene.group(inside, name: 'Mine').copyWith(blend: BlendKind.screen);
    s.apply(Genome([invert, group]), 'Test');
    final was = [for (final x in [5, 40, 70]) await pixel(s.genome, x, 20)];
    final scope = LayerScope(s, group.id);
    expect(scope.canFlatten, isTrue);
    await s.flattenGroup(group.id, scope.alone(scope.genome), (_) {});
    expect((s.undoLabel, scope.genome.genes.single.image != null, scope.canFlatten), ('Flatten Mine', true, false));
    expect(scope.group!.blend, BlendKind.screen);
    for (final (i, x) in [5, 40, 70].indexed) {
      expect(await pixel(s.genome, x, 20), near(was[i]));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    s.dispose();

    s = Session();
    await s.start();
    expect(s.undoLabel, 'Flatten Mine');
    for (final (i, x) in [5, 40, 70].indexed) {
      expect(await pixel(s.genome, x, 20), near(was[i]));
    }
    await s.undo();
    expect(LayerScope(s, group.id).genome.genes.length, 3);
    // Redoing needs the picture again, which was let go of.
    await s.redo();
    expect(await pixel(s.genome, 5, 20), near(was[0]));
    await s.openBlank(10, 10);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    s.dispose();
    s = Session();
    await s.start();
    expect(s.genome.genes, isEmpty);
    s.dispose();
  });

  test('an image layer fits, fills, stretches, crops, turns and is saved', () async {
    // 80 by 40 in four colors, on a clear square canvas.
    final file = (await corners().toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    await s.openBlank(100, 100, 0x00000000);
    // A pattern fills it, unless it is to keep the shape of what is there.
    expect((await pixel(Genome([flat(0).copyWith(fills: true)]))).last, 255);
    expect((await pixel(Genome([flat(0)]))).last, 0);
    final image = Gene(filterId: 'image', image: LayerImage(file));
    Future<List<int>> at(Gene g, int x, int y) => pixel(Genome([g]), x, y);
    final fit = image.withValue(0, 0), fill = image.withValue(0, 1);
    expect((await at(fit, 10, 10)).last, 0, reason: 'clear above it');
    expect(await at(fit, 10, 40), near([255, 0, 0, 255]));
    expect(await at(fill, 10, 10), near([255, 0, 0, 255]));
    expect(await at(image.withValue(0, 2), 90, 90), near([255, 255, 255, 255]));
    // 80 pixels of 100, however large it is drawn.
    final actual = image.withValue(0, 3);
    expect([(await at(actual, 8, 50)).last, (await at(actual, 12, 45)).last], [0, 255]);
    expect((await at(fit.withValue(1, 0.5), 10, 48)).last, 0);
    expect(await at(fit.withValue(2, 1), 60, 40), near([255, 0, 0, 255]));
    expect(await at(fit.withValue(4, 180), 90, 60), near([255, 0, 0, 255]));
    expect(await at(fit.withValue(5, 1), 90, 40), near([255, 0, 0, 255]));
    // Only the green corner.
    final green = image.withCrop(const ui.Rect.fromLTRB(0.5, 0, 1, 0.5));
    expect(await at(green, 5, 50), near([0, 255, 0, 255]));

    s.apply(Genome([green]), 'Image');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    s.dispose();
    s = Session();
    await s.start();
    expect(await pixel(s.genome, 5, 50), near([0, 255, 0, 255]));
    s.dispose();
  });
}
