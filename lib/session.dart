import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'engine/blend.dart';
import 'engine/canvas.dart';
import 'engine/filters.g.dart';
import 'engine/genome.dart';
import 'engine/mutate.dart';
import 'engine/renderer.dart';
import 'engine/sample.dart';
import 'platform/platform.dart' as platform;

/// One step in the family tree.
class Node {
  Node(this.id, this.parent, this.genome, this.label);

  final int id;
  final int? parent;
  final Genome genome;
  final String label;
}

class Variation {
  Variation(this.genome, this.label);

  final Genome genome;
  final String label;
  ui.Image? image;
}

class Recipe {
  Recipe(this.name, this.genome);

  String name;
  final Genome genome;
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

/// What home shows for choosing the next step.
enum HomeView { mutations, carousel, grid }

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

/// What a flatten replaced, so that it can be undone.
typedef _Before = ({Uint8List file, bool blank, CanvasSpec canvas, Map<int, Node> nodes, int currentId, int nextId});

/// Everything the app remembers: the picture, its family tree, the current
/// batch of variations, and saved recipes.
class Session extends ChangeNotifier {
  Session({math.Random? rng}) : _rng = rng ?? math.Random();

  static const maxLongSide = 4096;
  static const _thumbSize = 420, _miniSize = 170, _maxNodes = 300;

  final math.Random _rng;
  final Renderer renderer = Renderer();

  /// The picture as it was opened, and that picture laid on the canvas.
  ui.Image? _photo, _source;
  ui.Image? _work, _thumb, _mini;
  CanvasSpec? _canvas;

  /// The opened picture as a file, much smaller than the decoded [_photo].
  Uint8List? _file;

  /// Flattens to undo, newest last. Forgotten when the app closes.
  final List<_Before> _flattened = [];
  bool blankCanvas = false;
  String? error;

  final Map<int, Node> nodes = {};
  int _nextId = 0;
  int currentId = 0;
  List<Variation> variations = [];
  List<Recipe> recipes = [];

  double wildness = 0.45;
  int batchSize = 9;

  HomeView view = HomeView.mutations;
  Set<String> categories = {...filterCategories};

  Set<String> blendGroups = {...BlendKind.groups};
  int filterLimit = maxGenes;
  bool useMasks = true;
  PreviewQuality quality = PreviewQuality.normal;
  Guides guides = Guides.none;
  bool saveAsJpeg = false;
  int jpegQuality = 92;
  double saveScale = 1;

  SharedPreferences? _prefs;
  int _batch = 0;

  bool get isReady => _work != null;

  /// The picture before any filters, at three sizes.
  ui.Image get work => _work!;
  ui.Image get thumb => _thumb!;
  ui.Image get mini => _mini!;
  double get aspect => work.width / work.height;
  ui.Image get photo => _photo!;
  CanvasSpec get canvas => _canvas!;

  /// The size the picture is saved at.
  CanvasSpec get exportCanvas => canvas.scaled(saveScale);
  Node get current => nodes[currentId]!;

  /// From the original to the current picture.
  List<Node> get lineage {
    final out = <Node>[];
    for (Node? n = current; n != null; n = nodes[n.parent]) {
      out.add(n);
    }
    return out.reversed.toList();
  }

  // Startup and saving.

  Future<void> start() async {
    _prefs = await SharedPreferences.getInstance();
    recipes = _read('recipes', (j) => [
          for (final r in j as List)
            Recipe(r['name'] as String, Genome.fromJson(r['genome'] as List)),
        ]) ?? [];
    // Settings lived with the picture before version 1.2.
    if (_read('settings', (j) => _restoreSettings(j)) == null) _read('session', _restoreSettings);
    final bytes = await platform.loadSource();
    ui.Image? image;
    if (bytes != null) {
      try {
        image = await _decode(bytes);
      } catch (_) {
        // The saved picture is unreadable; start again with the sample.
      }
    }
    if (image != null) {
      _file = bytes;
      final photo = image;
      CanvasSpec? canvas;
      _read('session', (j) => canvas = CanvasSpec.fromJson(j['canvas']));
      _setPhoto(photo, canvas);
      _read('session', _restoreTree);
    } else {
      final sample = await paintSample(1536, 2048);
      _setPhoto(sample);
      final png = await sample.toByteData(format: ui.ImageByteFormat.png);
      await _keepFile(Uint8List.sublistView(png!));
    }
    if (nodes.isEmpty) _resetTree();
    notifyListeners();
    await _refill();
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

  void _restoreTree(dynamic j) {
    final restored = <int, Node>{};
    for (final n in j['nodes'] as List) {
      restored[n['id'] as int] = Node(
          n['id'] as int, n['parent'] as int?, Genome.fromJson(n['genome'] as List), n['label'] as String);
    }
    final id = j['current'] as int;
    if (!restored.containsKey(id)) return;
    nodes.addAll(restored);
    currentId = id;
    _nextId = restored.keys.reduce(math.max) + 1;
    blankCanvas = j['blank'] == true;
  }

  bool _restoreSettings(dynamic j) {
    wildness = (j['wildness'] as num? ?? wildness).toDouble().clamp(0, 1);
    batchSize = (j['batch'] as int? ?? batchSize).clamp(1, 40);
    // Before version 1.4 there was only the grid, saved as 'browsing'.
    view = HomeView.values.asNameMap()[j['view']] ??
        (j['browsing'] == true ? HomeView.grid : HomeView.mutations);
    if (j['categories'] case final List c) {
      categories = c.cast<String>().toSet().intersection({...filterCategories});
    }
    if (j['blends'] case final List b) {
      blendGroups = b.cast<String>().toSet().intersection({...BlendKind.groups});
    }
    filterLimit = (j['limit'] as int? ?? filterLimit).clamp(1, maxGenesByHand);
    useMasks = j['masks'] != false;
    quality = PreviewQuality.values.asNameMap()[j['quality']] ?? quality;
    guides = Guides.values.asNameMap()[j['guides']] ?? guides;
    saveAsJpeg = j['jpeg'] == true;
    jpegQuality = (j['jpegQuality'] as int? ?? jpegQuality).clamp(1, 100);
    saveScale = (j['saveScale'] as num? ?? saveScale).toDouble().clamp(0.25, 2);
    return true;
  }

  Future<void> _save() async {
    await _prefs?.setString('session', jsonEncode({
      'nodes': [
        for (final n in nodes.values)
          {'id': n.id, 'parent': n.parent, 'label': n.label, 'genome': n.genome.toJson()},
      ],
      'current': currentId,
      'blank': blankCanvas,
      'canvas': _canvas?.toJson(),
    }));
    await _prefs?.setString('settings', jsonEncode({
      'wildness': wildness,
      'batch': batchSize,
      'view': view.name,
      'categories': categories.toList(),
      'blends': blendGroups.toList(),
      'limit': filterLimit,
      'masks': useMasks,
      'quality': quality.name,
      'guides': guides.name,
      'jpeg': saveAsJpeg,
      'jpegQuality': jpegQuality,
      'saveScale': saveScale,
    }));
  }

  // Pictures.

  Future<ui.Image> _decode(Uint8List bytes, [int longSide = maxLongSide]) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(buffer, getTargetSize: (w, h) {
      final k = math.min(1.0, longSide / math.max(w, h));
      return ui.TargetImageSize(width: (w * k).round(), height: (h * k).round());
    });
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }

  void _setPhoto(ui.Image photo, [CanvasSpec? canvas]) {
    _photo?.dispose();
    _photo = photo;
    _canvas = canvas ?? CanvasSpec.of(photo);
    _drawCanvas();
  }

  void _drawCanvas() {
    for (final old in [_source, _work, _thumb, _mini]) {
      old?.dispose();
    }
    final image = _source = canvas.draw(photo);
    _work = Renderer.fit(image, quality.size);
    _thumb = Renderer.fit(image, _thumbSize);
    _mini = Renderer.fit(image, _miniSize);
  }

  Future<void> _keepFile(Uint8List file) {
    _file = file;
    return platform.saveSource(file);
  }

  void _resetTree() {
    _clearVariations();
    nodes.clear();
    _nextId = 1;
    currentId = 0;
    nodes[0] = Node(0, null, Genome(), blankCanvas ? 'Blank' : 'Original');
  }

  /// Returns false when [bytes] isn't a picture this device can read.
  Future<bool> openImage(Uint8List bytes) async {
    final ui.Image image;
    try {
      image = await _decode(bytes);
    } catch (_) {
      return false;
    }
    blankCanvas = false;
    _flattened.clear();
    _setPhoto(image);
    _resetTree();
    notifyListeners();
    _save();
    await _keepFile(bytes);
    await _refill();
    return true;
  }

  /// Starts from an empty canvas, which the first batch fills with patterns.
  Future<void> openBlank(int width, int height, [int color = 0xFF808080]) async {
    // One flat color needs no detail: the canvas stretches it to size.
    final k = 64 / math.max(width, height);
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawColor(ui.Color(color), ui.BlendMode.src);
    final pic = rec.endRecording();
    final image = await pic.toImage(math.max(1, (width * k).round()), math.max(1, (height * k).round()));
    pic.dispose();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    blankCanvas = true;
    _flattened.clear();
    _setPhoto(image,
        CanvasSpec(width: width, height: height, fit: CanvasFit.stretch, background: color));
    _resetTree();
    notifyListeners();
    _save();
    await _keepFile(Uint8List.sublistView(png!));
    await _refill();
  }

  /// Lays the same photo out differently. Every filter stays.
  Future<void> setCanvas(CanvasSpec spec) async {
    _canvas = spec;
    _drawCanvas();
    notifyListeners();
    _save();
    await _refill();
  }

  bool get canFlatten => current.genome.active.isNotEmpty;
  bool get canUnflatten => _flattened.isNotEmpty;

  /// Draws every filter into the picture, which then starts a new family tree.
  Future<void> flatten(void Function(double) onProgress) async {
    final result = await renderer.renderForExport(current.genome, _source!, onProgress);
    final ByteData? png;
    try {
      png = await result.toByteData(format: ui.ImageByteFormat.png);
    } catch (_) {
      result.dispose();
      rethrow;
    }
    if (_file case final file?) {
      _flattened.add((
        file: file,
        blank: blankCanvas,
        canvas: canvas,
        nodes: {...nodes},
        currentId: currentId,
        nextId: _nextId,
      ));
      if (_flattened.length > 5) _flattened.removeAt(0);
    }
    blankCanvas = false;
    _setPhoto(result);
    _resetTree();
    notifyListeners();
    _save();
    _refill();
    await _keepFile(Uint8List.sublistView(png!));
  }

  /// Takes back the last [flatten], with its filters and family tree.
  Future<void> unflatten() async {
    if (_flattened.isEmpty) return;
    final before = _flattened.removeLast();
    final photo = await _decode(before.file, maxCanvasSide);
    blankCanvas = before.blank;
    _setPhoto(photo, before.canvas);
    _clearVariations();
    nodes
      ..clear()
      ..addAll(before.nodes);
    currentId = before.currentId;
    _nextId = before.nextId;
    notifyListeners();
    _save();
    _refill();
    await _keepFile(before.file);
  }

  /// The finished picture as a PNG or JPEG file.
  Future<Uint8List> export(void Function(double) onProgress) async {
    final spec = exportCanvas;
    final base = spec.width == canvas.width ? _source!.clone() : spec.draw(photo);
    final ui.Image result;
    try {
      result = await renderer.renderForExport(current.genome, base, onProgress);
    } finally {
      base.dispose();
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

  // Evolution.

  void _clearVariations() {
    _batch++;
    for (final v in variations) {
      v.image?.dispose();
    }
    variations = [];
  }

  /// Replaces the variations after the picture changed, or waits until they are
  /// on screen: drawing them would slow the filter previews down.
  Future<void> _refill() async {
    if (view == HomeView.mutations) return mutate();
    _clearVariations();
    notifyListeners();
  }

  void show(HomeView v) {
    change(() => view = v);
    if (v == HomeView.mutations && variations.isEmpty) mutate();
  }

  /// Fills the grid with new variations of the current picture.
  Future<void> mutate() => _fill((mutator, i) {
        // Early tiles stay close to the parent and later ones roam.
        final spread = 0.4 + 1.2 * i / math.max(1, batchSize - 1);
        return mutator.mutate(current.genome, (wildness * spread).clamp(0.0, 1.0),
            blankCanvas: blankCanvas);
      });

  /// Fills the grid with crosses between the current picture and [other].
  Future<void> breedWith(Genome other) {
    view = HomeView.mutations;
    return _fill((mutator, i) => mutator.breed(current.genome, other));
  }

  Future<void> _fill(Mutant Function(Mutator, int) make) async {
    if (!isReady) return;
    _clearVariations();
    final batch = _batch;
    error = null;
    final mutator = Mutator(_rng,
        categories: categories, blendGroups: blendGroups, limit: filterLimit, masks: useMasks);
    final count = batchSize;
    variations = [for (var i = 0; i < count; i++) Variation(current.genome, '')];
    notifyListeners();
    try {
      final parent = await renderer.render(current.genome, thumb);
      final seen = [await Fingerprint.of(parent)];
      parent.dispose();
      for (var i = 0; i < count; i++) {
        for (var attempt = 0;; attempt++) {
          if (batch != _batch) return;
          final m = make(mutator, i);
          final img = await renderer.render(m.genome, thumb);
          final f = await Fingerprint.of(img);
          final dull = f.isNearlyBlank || seen.any((s) => s.distance(f) < 0.012);
          if (batch != _batch) {
            img.dispose();
            return;
          }
          if (dull && attempt < 4) {
            img.dispose();
            continue;
          }
          seen.add(f);
          variations = [...variations]..[i] = (Variation(m.genome, m.label)..image = img);
          notifyListeners();
          break;
        }
        // Let the screen draw between tiles so that touches stay responsive.
        await SchedulerBinding.instance.endOfFrame;
      }
    } catch (e, st) {
      if (batch != _batch) return;
      error = 'Some variations could not be drawn on this device.';
      debugPrint('$e\n$st');
      notifyListeners();
    }
  }

  void _addNode(Genome g, String label) {
    if (nodes.length >= _maxNodes) _forgetOldest();
    final n = Node(_nextId++, currentId, g, label);
    nodes[n.id] = n;
    currentId = n.id;
  }

  /// Drops the oldest picture that nothing descends from.
  void _forgetOldest() {
    final parents = {for (final n in nodes.values) n.parent};
    final keep = {for (final n in lineage) n.id};
    for (final id in nodes.keys.toList()..sort()) {
      if (!parents.contains(id) && !keep.contains(id)) {
        nodes.remove(id);
        return;
      }
    }
  }

  Future<void> choose(Variation v) => adopt(v.genome, v.label);

  Future<void> adopt(Genome g, String label) async {
    _addNode(g, label);
    notifyListeners();
    _save();
    await _refill();
  }

  Future<void> goTo(int id) async {
    if (id == currentId || !nodes.containsKey(id)) return;
    currentId = id;
    notifyListeners();
    _save();
    await _refill();
  }

  void setWildness(double v) {
    wildness = v;
    notifyListeners();
  }

  /// Applies a change to the settings above and remembers it.
  void change(VoidCallback set) {
    final before = quality;
    set();
    if (quality != before) _drawCanvas();
    notifyListeners();
    _save();
  }

  void setBatchSize(int n) {
    change(() => batchSize = n);
    _refill();
  }

  // Recipes.

  void saveRecipe(String name, Genome g) {
    recipes = [Recipe(name, g), ...recipes];
    _saveRecipes();
  }

  void deleteRecipe(Recipe r) {
    recipes = [...recipes]..remove(r);
    _saveRecipes();
  }

  void restoreRecipe(int at, Recipe r) {
    recipes = [...recipes]..insert(at.clamp(0, recipes.length), r);
    _saveRecipes();
  }

  void _saveRecipes() {
    notifyListeners();
    _prefs?.setString('recipes',
        jsonEncode([for (final r in recipes) {'name': r.name, 'genome': r.genome.toJson()}]));
  }

  @override
  void dispose() {
    _clearVariations();
    for (final i in [_photo, _source, _work, _thumb, _mini]) {
      i?.dispose();
    }
    super.dispose();
  }
}
