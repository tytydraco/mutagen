import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fingerprint.dart';
import 'pictures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('undo and redo cover filters, canvas, flatten and new pictures', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Session();
    final png = await corners().toByteData(format: ui.ImageByteFormat.png);
    Future<Fingerprint> look() async => Fingerprint.of(await s.renderer.render(s.genome, s.work));
    await s.openImage(png!.buffer.asUint8List());
    expect((s.undoLabel, s.redoLabel), (null, null));

    final invert = Genome([Gene(filterId: 'invert')]);
    s.apply(invert, 'Invert');
    s.setCanvas(s.canvas.turned());
    final turned = await look();
    await s.flatten((_) {});
    expect(s.genome.genes, isEmpty);
    expect(s.canvas.width, 40);
    expect((await look()).distance(turned), lessThan(0.01));
    await s.openBlank(300, 200);
    expect((s.aspect, s.undoLabel, s.current.picture.isBlank), (1.5, 'New canvas', true));

    await s.undo();
    expect((s.undoLabel, s.redoLabel), ('Flatten', 'New canvas'));
    expect((await look()).distance(turned), lessThan(0.01));
    await s.undo();
    expect(s.genome, same(invert));
    expect((await look()).distance(turned), lessThan(0.01));
    await s.undo();
    expect((s.canvas.width, s.work.width), (80, 80));
    expect(s.genome, same(invert));
    await s.undo();
    await s.undo();
    expect((s.undoLabel, s.genome.genes.length), (null, 0));
    for (var i = 0; i < 6; i++) {
      await s.redo();
    }
    expect((s.undoLabel, s.redoLabel), ('New canvas', null));

    // A new edit replaces what could have been redone, and pictures don't pile up.
    await s.undo();
    s.apply(invert, 'Invert');
    expect(s.redoLabel, null);
    for (var i = 0; i < 12; i++) {
      await s.openBlank(10 + i, 10);
    }
    var steps = 0;
    while (s.undoLabel != null) {
      await s.undo();
      steps++;
    }
    expect(steps, 5);
    s.dispose();
  });

  test('a picture from before version 2 opens with its history', () async {
    final folder = await Directory.systemTemp.createTemp('mutagen');
    addTearDown(() => folder.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (_) async => folder.path);
    final png = await corners().toByteData(format: ui.ImageByteFormat.png);
    await File('${folder.path}/source-image').writeAsBytes(png!.buffer.asUint8List());
    Map<String, Object?> node(int id, int? parent, List<String> filters) => {
          'id': id,
          'parent': parent,
          'label': 'Step $id',
          'genome': [for (final f in filters) Gene(filterId: f).toJson()],
        };
    SharedPreferences.setMockInitialValues({
      'settings': jsonEncode({'view': 'mutations', 'wildness': 0.4, 'guides': 'thirds', 'jpeg': true}),
      'session': jsonEncode({
        'nodes': [node(0, null, []), node(1, 0, ['swirl']), node(2, 0, ['bloom']), node(3, 1, ['swirl', 'invert'])],
        'current': 3,
        'blank': false,
      }),
    });
    var s = Session();
    await s.start();
    expect((s.view, s.guides, s.saveAsJpeg), (GalleryView.grid, Guides.thirds, true));
    expect(s.genome.genes.map((g) => g.filterId), ['swirl', 'invert']);
    expect((s.work.width, s.undoLabel), (80, 'Step 3'));
    await s.undo();
    expect(s.genome.genes.map((g) => g.filterId), ['swirl']);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    s.dispose();

    // And again, now that it is saved the new way.
    s = Session();
    await s.start();
    expect((s.undoLabel, s.redoLabel), ('Step 1', 'Step 3'));
    s.dispose();
  });
}
