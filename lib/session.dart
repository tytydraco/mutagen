import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'engine/canvas.dart';
import 'engine/genome.dart';
import 'engine/layer_image.dart';
import 'engine/renderer.dart';
import 'engine/sample.dart';
import 'platform/platform.dart' as platform;

/// How far sliders without a natural limit go, times their usual range.
enum SliderRange {
  usual('Usual', 1),
  x2('2×', 2),
  x4('4×', 4),
  x10('10×', 10);

  const SliderRange(this.label, this.stretch);
  final String label;
  final double stretch;
}

/// An opened, blank or flattened picture, before any canvas or filter.
class Picture {
  const Picture(this.file, {this.longSide = Session.maxLongSide, this.isBlank = false});

  /// As a PNG, JPEG or the like, which is much smaller than the pixels.
  final Uint8List file;

  /// The most pixels to read along its longer side.
  final int longSide;
  final bool isBlank;
}

/// One point in the history. Together its parts give the whole result.
class Edit {
  const Edit(this.picture, this.canvas, this.genome, this.label);

  final Picture picture;
  final CanvasSpec canvas;
  final Genome genome;

  /// What was done to get here.
  final String label;
}

/// How big to draw the picture while working. Saving is always full size.
enum PreviewQuality {
  fast('Fast', 800),
  normal('Normal', 1200),
  sharp('Sharp', 2000);

  const PreviewQuality(this.label, this.size);
  final String label;
  final int size;
}

/// How the list of filters is laid out.
enum GalleryView { carousel, grid }

/// Lines over the picture to compose by. Never saved into it.
enum Guides {
  none('None'),
  thirds('Thirds'),
  center('Center'),
  golden('Golden'),
  grid('Grid');

  const Guides(this.label);
  final String label;
}

/// Everything the app remembers: the picture, what has been done to it, and
/// the settings.
class Session extends ChangeNotifier {
  static const maxLongSide = 4096;
  static const _thumbSize = 420, _maxEdits = 200, _maxPictures = 6, _maxLayerImages = 16;

  final Renderer renderer = Renderer();

  /// The picture as it was opened, and that picture laid on the canvas.
  ui.Image? _photo, _source;
  ui.Image? _work, _thumb;

  List<Edit> _edits = [];
  int _at = 0;

  /// Counts moves through the history, so that a slow one can be overtaken.
  int _move = 0;

  GalleryView view = GalleryView.grid;

  /// The same for blend modes and other choices within a filter.
  GalleryView choiceView = GalleryView.carousel;
  PreviewQuality quality = PreviewQuality.normal;
  Guides guides = Guides.none;

  /// Whether a group is shown in the whole picture while it is worked on.
  bool groupInPicture = false;
  SliderRange sliderRange = SliderRange.usual;
  bool saveAsJpeg = false;
  int jpegQuality = 92;
  double saveScale = 1;

  SharedPreferences? _prefs;

  /// The flattened layers read when starting, by name.
  Map<String, LayerImage> _images = {};
  Future<void> _filesSaved = Future.value();

  bool get isReady => _work != null;

  /// The picture before any filters, as big as the canvas and at two smaller
  /// sizes.
  ui.Image get full => _source!;
  ui.Image get work => _work!;
  ui.Image get thumb => _thumb!;
  double get aspect => work.width / work.height;
  ui.Image get photo => _photo!;
  CanvasSpec get canvas => current.canvas;

  /// Whether the canvas is empty and see-through.
  bool get isClear => current.picture.isBlank && canvas.background >>> 24 == 0;
  Genome get genome => current.genome;

  /// The size the picture is saved at.
  CanvasSpec get exportCanvas => canvas.scaled(saveScale);
  Edit get current => _edits[_at];

  // Startup and saving.

  Future<void> start() async {
    _prefs = await SharedPreferences.getInstance();
    // Settings lived with the picture before version 1.2.
    if (_read('settings', (j) => _restoreSettings(j)) == null) _read('session', _restoreSettings);
    final bytes = await platform.loadSource();
    if (bytes != null) {
      try {
        final photo = await _decode(bytes, maxLongSide);
        _photo = photo;
        final files = await platform.loadLayers();
        _images = {for (final MapEntry(:key, :value) in files.entries) key: LayerImage(value, id: key)};
        _read('session', (j) => _restoreEdits(j, bytes));
        if (_edits.isEmpty) _edits = [Edit(Picture(bytes), CanvasSpec.of(photo), Genome(), 'Open picture')];
      } catch (_) {
        // The saved picture is unreadable; start again with the sample.
      }
    }
    _images = {};
    if (_edits.isEmpty) {
      final sample = await paintSample(1536, 2048);
      final file = await _png(sample);
      _photo?.dispose();
      _photo = sample;
      _edits = [Edit(Picture(file), CanvasSpec.of(sample), Genome(), 'Open picture')];
      await platform.saveSource(file);
    }
    _drawCanvas();
    notifyListeners();
  }

  T? _read<T>(String key, T Function(dynamic) parse) {
    final text = _prefs?.getString(key);
    if (text == null) return null;
    try {
      return parse(jsonDecode(text));
    } catch (_) {
      return null; // Written by another version, or damaged.
    }
  }

  void _restoreEdits(dynamic j, Uint8List file) {
    final picture = Picture(file, isBlank: j['blank'] == true);
    if (j['nodes'] case final List nodes) {
      // Before version 2 the history was a tree. Keep the branch in use.
      final byId = {for (final n in nodes) n['id'] as int: n};
      final canvas = CanvasSpec.fromJson(j['canvas']) ?? CanvasSpec.of(photo);
      final line = <Edit>[];
      for (dynamic n = byId[j['current']]; n != null; n = byId[n['parent']]) {
        line.add(Edit(picture, canvas, Genome.fromJson(n['genome'] as List), n['label'] as String));
      }
      _edits = line.reversed.toList();
      _at = math.max(0, _edits.length - 1);
      return;
    }
    final edits = [
      for (final e in j['edits'] as List)
        Edit(picture, CanvasSpec.fromJson(e['canvas']) ?? CanvasSpec.of(photo),
            Genome.fromJson(e['genome'] as List, _images), e['label'] as String),
    ];
    final at = j['at'] as int;
    if (at < 0 || at >= edits.length) return;
    _edits = edits;
    _at = at;
  }

  bool _restoreSettings(dynamic j) {
    view = GalleryView.values.asNameMap()[j['view']] ?? view;
    choiceView = GalleryView.values.asNameMap()[j['choiceView']] ?? choiceView;
    quality = PreviewQuality.values.asNameMap()[j['quality']] ?? quality;
    sliderRange = SliderRange.values.asNameMap()[j['sliderRange']] ?? sliderRange;
    guides = Guides.values.asNameMap()[j['guides']] ?? guides;
    saveAsJpeg = j['jpeg'] == true;
    jpegQuality = (j['jpegQuality'] as int? ?? jpegQuality).clamp(1, 100);
    saveScale = (j['saveScale'] as num? ?? saveScale).toDouble().clamp(0.25, 2);
    return true;
  }

  Future<void> _save() async {
    if (_edits.isNotEmpty) {
      // Only the current picture is kept as a file, so only its edits are too.
      bool same(Edit e) => identical(e.picture, current.picture);
      var from = _at, to = _at + 1;
      while (from > 0 && same(_edits[from - 1])) {
        from--;
      }
      while (to < _edits.length && same(_edits[to])) {
        to++;
      }
      final layers = {
        for (final e in _edits.sublist(from, to))
          for (final i in e.genome.images) i.id: i.file,
      };
      final text = jsonEncode({
        'blank': current.picture.isBlank,
        'at': _at - from,
        'edits': [
          for (final e in _edits.sublist(from, to))
            {'label': e.label, 'canvas': e.canvas.toJson(), 'genome': e.genome.toJson()},
        ],
      });
      // One at a time, and before anything needs them.
      await (_filesSaved = _filesSaved.then((_) => platform.saveLayers(layers)));
      await _prefs?.setString('session', text);
    }
    await _prefs?.setString('settings', jsonEncode({
      'view': view.name,
      'choiceView': choiceView.name,
      'quality': quality.name,
      'guides': guides.name,
      'sliderRange': sliderRange.name,
      'jpeg': saveAsJpeg,
      'jpegQuality': jpegQuality,
      'saveScale': saveScale,
    }));
  }

  // Pictures.

  Future<ui.Image> _decode(Uint8List bytes, int longSide) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(buffer, getTargetSize: (w, h) {
      final k = math.min(1.0, longSide / math.max(w, h));
      return ui.TargetImageSize(width: (w * k).round(), height: (h * k).round());
    });
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  static Future<Uint8List> _png(ui.Image image) async =>
      Uint8List.sublistView((await image.toByteData(format: ui.ImageByteFormat.png))!);

  void _drawCanvas() {
    for (final old in [_source, _work, _thumb]) {
      old?.dispose();
    }
    final image = _source = canvas.draw(photo);
    renderer.canvasWidth = canvas.width;
    _work = Renderer.fit(image, quality.size);
    _thumb = Renderer.fit(image, _thumbSize);
  }

  /// Returns false when [bytes] isn't a picture this device can read.
  Future<bool> openImage(Uint8List bytes) async {
    final ui.Image photo;
    try {
      photo = await _decode(bytes, maxLongSide);
    } catch (_) {
      return false;
    }
    await _startWith(photo, Picture(bytes), CanvasSpec.of(photo), 'Open picture');
    return true;
  }

  /// Starts from an empty canvas.
  Future<void> openBlank(int width, int height, [int color = 0xFF808080]) async {
    // One flat color needs no detail: the canvas stretches it to size.
    final k = 64 / math.max(width, height);
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawColor(ui.Color(color), ui.BlendMode.src);
    final pic = rec.endRecording();
    final photo = await pic.toImage(math.max(1, (width * k).round()), math.max(1, (height * k).round()));
    pic.dispose();
    await _startWith(photo, Picture(await _png(photo), isBlank: true),
        CanvasSpec(width: width, height: height, fit: CanvasFit.stretch, background: color), 'New canvas');
  }

  bool get canFlatten => genome.active.isNotEmpty;

  /// Draws a group into one layer, which stays in the group by itself. Nothing
  /// outside it changes. [alone] is how the group looks without the rest.
  Future<void> flattenGroup(int id, Genome alone, void Function(double) onProgress) async {
    final result = await renderer.renderForExport(alone, _source!, onProgress);
    final Uint8List file;
    try {
      file = await _png(result);
    } finally {
      result.dispose();
    }
    final way = genome.wayTo(id);
    if (way == null) return;
    final (list, i) = way.last;
    final layer = Gene(filterId: 'image', image: LayerImage(file), name: 'Flattened layer');
    apply(genome.withGroup(id, Genome([layer], 0, Start.empty)), 'Flatten ${list.genes[i].title}');
  }

  /// Draws every filter into the picture, which then has none.
  Future<void> flatten(void Function(double) onProgress) async {
    final result = await renderer.renderForExport(genome, _source!, onProgress);
    final Uint8List file;
    try {
      file = await _png(result);
    } catch (_) {
      result.dispose();
      rethrow;
    }
    await _startWith(result, Picture(file, longSide: maxCanvasSide), CanvasSpec.of(result), 'Flatten');
  }

  // History.

  Future<void> _startWith(ui.Image photo, Picture picture, CanvasSpec canvas, String label) {
    _add(Edit(picture, canvas, Genome(), label));
    _photo?.dispose();
    _photo = photo;
    _show(redraw: true);
    return platform.saveSource(picture.file);
  }

  void _add(Edit e) {
    _move++;
    _edits = [..._edits.take(_at + 1), e];
    // Forget the oldest edits, and any pictures only they used.
    var drop = math.max(0, _edits.length - _maxEdits);
    while (_edits.skip(drop).map((e) => e.picture).toSet().length > _maxPictures) {
      drop++;
    }
    while (drop < _edits.length - 1 &&
        _edits.skip(drop).expand((e) => e.genome.images).toSet().length > _maxLayerImages) {
      drop++;
    }
    _edits = _edits.sublist(drop);
    _at = _edits.length - 1;
  }

  void _show({required bool redraw}) {
    if (redraw) _drawCanvas();
    notifyListeners();
    final used = genome.images.toSet();
    for (final i in {for (final e in _edits) ...e.genome.images}.difference(used)) {
      i.rest();
    }
    _save();
  }

  /// Changes the filters.
  void apply(Genome g, String label) {
    _add(Edit(current.picture, canvas, g, label));
    _show(redraw: false);
  }

  /// Lays the same photo out differently. Every filter stays.
  void setCanvas(CanvasSpec spec) {
    _add(Edit(current.picture, spec, genome, 'Canvas'));
    _show(redraw: true);
  }

  /// What undo and redo would take back or repeat, or null if there is nothing.
  String? get undoLabel => _edits.isEmpty || _at == 0 ? null : current.label;
  String? get redoLabel => _at + 1 < _edits.length ? _edits[_at + 1].label : null;

  Future<void> undo() => _goTo(_at - 1);
  Future<void> redo() => _goTo(_at + 1);

  Future<void> _goTo(int to) async {
    if (to < 0 || to >= _edits.length) return;
    final from = current, next = _edits[to], move = ++_move;
    if (!identical(from.picture, next.picture)) {
      final photo = await _decode(next.picture.file, next.picture.longSide);
      if (move != _move) return photo.dispose();
      _photo?.dispose();
      _photo = photo;
      platform.saveSource(next.picture.file);
    }
    _at = to;
    _show(redraw: !identical(from.canvas, next.canvas));
  }

  /// The finished picture as a PNG or JPEG file.
  Future<Uint8List> export(void Function(double) onProgress) async {
    final spec = genome.needsFullSize ? canvas : exportCanvas;
    final base = spec.width == canvas.width ? _source!.clone() : spec.draw(photo);
    ui.Image result;
    try {
      result = await renderer.renderForExport(genome, base, onProgress);
    } finally {
      base.dispose();
    }
    if (exportCanvas.width != result.width) {
      final drawn = result;
      result = Renderer.resize(drawn, exportCanvas.width, exportCanvas.height);
      drawn.dispose();
    }
    if (!saveAsJpeg) {
      final data = await result.toByteData(format: ui.ImageByteFormat.png);
      result.dispose();
      return Uint8List.sublistView(data!);
    }
    // JPEG has no transparency.
    final rec = ui.PictureRecorder();
    ui.Canvas(rec)
      ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
      ..drawImage(result, ui.Offset.zero, ui.Paint());
    final pic = rec.endRecording();
    final flat = await pic.toImage(result.width, result.height);
    pic.dispose();
    result.dispose();
    final raw = await flat.toByteData();
    final (w, h) = (flat.width, flat.height);
    flat.dispose();
    return compute(_encodeJpeg, (Uint8List.sublistView(raw!), w, h, jpegQuality));
  }

  static Uint8List _encodeJpeg((Uint8List, int, int, int) job) {
    final (pixels, w, h, quality) = job;
    return img.encodeJpg(
        img.Image.fromBytes(width: w, height: h, bytes: pixels.buffer, bytesOffset: pixels.offsetInBytes, numChannels: 4),
        quality: quality);
  }

  /// Applies a change to the settings above and remembers it.
  void change(VoidCallback set) {
    final before = quality;
    set();
    if (quality != before) _drawCanvas();
    notifyListeners();
    _save();
  }

  @override
  void dispose() {
    for (final i in [_photo, _source, _work, _thumb]) {
      i?.dispose();
    }
    super.dispose();
  }
}
