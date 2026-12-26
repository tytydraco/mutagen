import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/canvas.dart';
import '../engine/filter.dart';
import '../engine/genome.dart';
import '../engine/layer_image.dart';
import '../platform/platform.dart' as platform;
import '../scope.dart';
import '../session.dart';
import 'canvas_page.dart';
import 'controls.dart';
import 'filter_browser.dart';
import 'filter_page.dart';
import 'layers_page.dart';
import 'scope_view.dart';
import 'settings_page.dart';
import 'size_fields.dart';
import 'theme.dart';
import 'zoom_view.dart';

/// The picture, the filters on it, and every filter there is. The same screen
/// opens again for each group, to work on what is in it.
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.session, this.groupId});

  final Session session;

  /// The group to work on, or null for the whole picture.
  final int? groupId;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  Session get s => widget.session;
  late final LayerScope _here = LayerScope(s, widget.groupId);

  // Scrolls the picture out of the way of the list on a phone.
  final _scroll = ScrollController();
  // Keeps the search and category when the layout around the list changes.
  final _browser = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _say(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action, persist: false));
  }

  Future<T?> _push<T>(Widget page) =>
      Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

  Future<void> _openPhoto() async {
    try {
      final bytes = await platform.pickImage();
      if (bytes == null) return;
      if (!await s.openImage(bytes) && mounted) {
        _say("That file isn't a picture this device can open.");
      }
    } on Exception catch (e) {
      debugPrint('$e');
      if (mounted) _say("The picture couldn't be opened.");
    }
  }

  Future<void> _newCanvas() async {
    final c = await _push<(int, int, int)>(const NewCanvasPage());
    if (c == null) return;
    final (w, h, color) = c;
    await s.openBlank(w, h, color);
  }

  Future<void> _editCanvas() async {
    final spec = await _push<CanvasSpec>(CanvasPage(session: s));
    if (spec != null) s.setCanvas(spec);
  }

  // Filters.

  /// A new filter goes in front, and changes all that is seen, as its preview
  /// showed.
  Genome _with(FilterSpec f) =>
      _here.genome.add(newGene(f).copyWith(includesBehind: _here.genome.behind > 0));

  bool _hasRoom() {
    if (_here.genome.genes.length < maxFilters) return true;
    _say('This ${_here.isGroup ? 'group' : 'picture'} has $maxFilters filters, which is the limit.',
        action: SnackBarAction(label: 'Flatten', onPressed: () => _flatten(widget.groupId)));
    return false;
  }

  void _add(FilterSpec f) {
    if (f == imageSpec) return _addImage();
    if (_hasRoom()) _here.apply(_with(f), f.name);
  }

  /// Brings in a picture as a layer, and opens its settings to place it.
  void _addImage() async {
    if (!_hasRoom()) return;
    final LayerImage image;
    try {
      final bytes = await platform.pickImage();
      if (bytes == null) return;
      image = LayerImage(bytes);
      (await image.open(1)).dispose();
    } catch (e) {
      debugPrint('$e');
      if (mounted) _say("That file isn't a picture this device can open.");
      return;
    }
    if (!mounted || !_here.exists) return;
    // All of it shows at first, whatever its shape.
    final gene = Gene(filterId: imageSpec.id, image: image, includesBehind: _here.genome.behind > 0).withValue(0, 0);
    await _place(_here.genome.add(gene), imageSpec.name);
  }

  Future<void> _tryOut(FilterSpec f) async {
    if (f == imageSpec) return _addImage();
    if (!_hasRoom()) return;
    await _place(_with(f), f.name);
  }

  /// Sets up the last filter of [g] before adding it.
  Future<void> _place(Genome g, String label) async {
    final result = await _push<Genome>(
        FilterPage(scope: _here, genome: g, index: g.genes.length - 1, isNew: true));
    if (result != null) _here.apply(result, label);
  }

  Future<void> _edit(int i) async {
    final gene = _here.genome.genes[i];
    if (gene.group == null) return _adjust(_here, i);
    await _push<void>(EditorPage(session: s, groupId: gene.id));
  }

  /// Sets up a filter, or how a group is laid over the rest.
  Future<void> _adjust(LayerScope where, int i) async {
    final before = where.genome, name = before.genes[i].title;
    final result = await _push<Genome>(FilterPage(scope: where, genome: before, index: i));
    if (result == null) return;
    where.apply(result, result.genes.length < before.genes.length ? 'Remove $name' : 'Change $name');
  }

  void _adjustGroup() {
    if (_here.parent case (final up, final i)?) _adjust(up, i);
  }

  void _layers() => _push<void>(LayersPage(
      scope: _here, onEdit: _edit, onAdjust: (i) => _adjust(_here, i), onImage: _addImage, onFlatten: _flatten));

  /// Flattens the group with this id, or the whole picture.
  Future<void> _flatten(int? id) async {
    final what = LayerScope(s, id);
    if (!what.canFlatten) return;
    final done = await _withProgress('Flattening', (p) async {
      await (id == null ? s.flatten(p) : s.flattenGroup(id, what.alone(what.genome), p));
      return true;
    });
    if (!mounted) return;
    _say(done == null
        ? "This device couldn't draw the picture at full size."
        : id == null
            ? 'Filters are now part of the picture. Undo brings them back.'
            : 'The group is now one layer. Undo brings its filters back.');
  }

  /// Shows a progress bar during [work]. Returns null if it fails.
  Future<T?> _withProgress<T>(String title, Future<T> Function(void Function(double)) work) async {
    final progress = ValueNotifier(0.0);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(title),
          content: ValueListenableBuilder(
            valueListenable: progress,
            builder: (_, v, _) => LinearProgressIndicator(value: v == 0 || v == 1 ? null : v),
          ),
        ),
      ),
    );
    T? result;
    try {
      result = await work((v) => progress.value = v);
    } catch (e) {
      debugPrint('$e');
    }
    if (mounted) Navigator.pop(context);
    return result;
  }

  Future<void> _export() async {
    final go = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _SaveSheet(session: s),
    );
    if (go != true || !mounted) return;
    final size = s.exportCanvas, jpeg = s.saveAsJpeg;
    final file = await _withProgress('Drawing at ${size.width} × ${size.height}', s.export);
    if (!mounted) return;
    if (file == null) return _say("This device couldn't draw the picture at that size.");
    try {
      final stamp = DateTime.now().toIso8601String().substring(0, 19).replaceAll(':', '-');
      final where = await platform.savePicture(file, 'mutagen-$stamp', jpeg: jpeg);
      if (where != null && mounted) _say('Saved to $where.');
    } catch (e) {
      debugPrint('$e');
      if (mounted) _say("The picture couldn't be saved.");
    }
  }

  // Layout.

  void _scrollTo(double Function(ScrollPosition) where) {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(where(_scroll.position),
        duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => ScopeBuilder(
        scope: _here,
        builder: (context) => CallbackShortcuts(
          bindings: {
            for (final (control, meta) in const [(true, false), (false, true)]) ...{
              SingleActivator(LogicalKeyboardKey.keyZ, control: control, meta: meta): s.undo,
              SingleActivator(LogicalKeyboardKey.keyZ, control: control, meta: meta, shift: true): s.redo,
              SingleActivator(LogicalKeyboardKey.keyY, control: control, meta: meta): s.redo,
              if (!_here.isGroup) ...{
                SingleActivator(LogicalKeyboardKey.keyO, control: control, meta: meta): _openPhoto,
                SingleActivator(LogicalKeyboardKey.keyS, control: control, meta: meta): _export,
              },
            },
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              body: SafeArea(
                child: s.isReady ? _body(context) : const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
        ),
      );

  Widget _body(BuildContext context) {
    final bar = _here.isGroup ? _GroupBar(scope: _here, onAdjust: _adjustGroup) : _TopBar(
      session: s,
      onOpen: _openPhoto,
      onNew: _newCanvas,
      onCanvas: _editCanvas,
      onSettings: () => _push<void>(SettingsPage(session: s)),
      onSave: _export,
    );
    final filters = _FilterStrip(
        scope: _here, onEdit: _edit, onLayers: _layers, onFlatten: () => _flatten(widget.groupId));
    final isPhone = MediaQuery.sizeOf(context).width < 800;
    final scrolls = isPhone && s.view == GalleryView.grid;
    final browser = FilterBrowser(
      key: _browser,
      scope: _here,
      onPick: _tryOut,
      onAdd: _add,
      onFullScreen: (f) =>
          f == imageSpec ? _addImage() : showFullScreen(context, s, _here.shown(_with(f))),
      primary: scrolls ? true : null,
      onSearch: () => _scrollTo((p) => p.maxScrollExtent),
    );

    // The carousel's middle picture takes the place of the one on top.
    if (s.view == GalleryView.carousel) return Column(children: [bar, Expanded(child: browser), filters]);

    final picture = ScopePicture(scope: _here, genome: _here.genome, wheel: !isPhone);
    if (!isPhone) {
      return Column(children: [
        bar,
        Expanded(
          child: Row(children: [
            Expanded(flex: 5, child: Column(children: [Expanded(child: picture), filters])),
            Expanded(flex: 6, child: ColoredBox(color: panel, child: browser)),
          ]),
        ),
      ]);
    }
    // Everything above the list scrolls away, and then the list fills the
    // screen and scrolls by itself.
    return LayoutBuilder(
      builder: (context, box) => Stack(children: [
        NestedScrollView(
          controller: _scroll,
          headerSliverBuilder: (_, _) => [
            SliverToBoxAdapter(child: bar),
            SliverToBoxAdapter(child: SizedBox(height: math.max(140, box.maxHeight * 0.4), child: picture)),
            SliverToBoxAdapter(child: filters),
          ],
          body: ColoredBox(color: panel, child: browser),
        ),
        Positioned(
          right: 12,
          bottom: 16,
          child: ListenableBuilder(
            listenable: _scroll,
            builder: (_, button) {
              final gone = _scroll.hasClients && _scroll.offset > box.maxHeight * 0.36;
              return IgnorePointer(
                ignoring: !gone,
                child: AnimatedOpacity(
                    opacity: gone ? 1 : 0, duration: const Duration(milliseconds: 150), child: button),
              );
            },
            child: IconButton.filled(
                onPressed: () => _scrollTo((_) => 0),
                icon: const Icon(Icons.arrow_upward),
                tooltip: 'Back to the picture'),
          ),
        ),
      ]),
    );
  }
}

/// The menu on the left, and history and saving on the right.
class _TopBar extends StatelessWidget {
  const _TopBar(
      {required this.session,
      required this.onOpen,
      required this.onNew,
      required this.onCanvas,
      required this.onSettings,
      required this.onSave});

  final Session session;
  final VoidCallback onOpen, onNew, onCanvas, onSettings, onSave;

  @override
  Widget build(BuildContext context) {
    final undo = session.undoLabel, redo = session.redoLabel;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
        child: Row(children: [
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onSelected: (act) => act(),
            itemBuilder: (_) => [
              menuItem(Icons.photo_library_outlined, 'Open a picture', onOpen),
              menuItem(Icons.crop_square, 'New empty canvas', onNew),
              const PopupMenuDivider(),
              menuItem(Icons.crop, 'Canvas size and crop', onCanvas),
              menuItem(Icons.settings_outlined, 'Settings', onSettings),
            ],
          ),
          const Spacer(),
          IconButton(
              onPressed: undo == null ? null : session.undo,
              icon: const Icon(Icons.undo),
              tooltip: undo == null ? 'Undo' : 'Undo: $undo'),
          IconButton(
              onPressed: redo == null ? null : session.redo,
              icon: const Icon(Icons.redo),
              tooltip: redo == null ? 'Redo' : 'Redo: $redo'),
          const SizedBox(width: 8),
          FilledButton(
              onPressed: onSave,
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              child: const Text('Save')),
        ]),
      ),
    );
  }
}

/// Which group this is, the way back out of it, and history.
class _GroupBar extends StatelessWidget {
  const _GroupBar({required this.scope, required this.onAdjust});

  final LayerScope scope;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final s = scope.session, undo = s.undoLabel, redo = s.redoLabel;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
        child: Row(children: [
          BackButton(onPressed: () => Navigator.pop(context)),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(scope.group?.title ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              Text(['Group in picture', ...scope.outside].join(' › '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: inkSoft)),
            ]),
          ),
          IconButton(onPressed: onAdjust, icon: const Icon(Icons.tune), tooltip: 'Name, blend and area'),
          IconButton(
              onPressed: undo == null ? null : s.undo,
              icon: const Icon(Icons.undo),
              tooltip: undo == null ? 'Undo' : 'Undo: $undo'),
          IconButton(
              onPressed: redo == null ? null : s.redo,
              icon: const Icon(Icons.redo),
              tooltip: redo == null ? 'Redo' : 'Redo: $redo'),
        ]),
      ),
    );
  }
}

/// The filters around the picture, from back to front. Tap one to change it, and
/// hold and drag to move it.
class _FilterStrip extends StatelessWidget {
  const _FilterStrip(
      {required this.scope, required this.onEdit, required this.onLayers, required this.onFlatten});

  final LayerScope scope;
  final ValueChanged<int> onEdit;
  final VoidCallback onLayers, onFlatten;

  @override
  Widget build(BuildContext context) {
    final g = scope.genome, layers = g.layers;
    return SizedBox(
      height: 60,
      child: Row(children: [
        Expanded(
          child: g.genes.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Text(
                      g.start == Start.empty || (!scope.isGroup && scope.session.isClear)
                          ? 'Empty. Pick something from Generate to fill it.'
                          : 'No filters yet. Pick one to begin.',
                      style: const TextStyle(color: inkSoft)),
                )
              : ReorderableListView.builder(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            itemCount: layers.length,
            onReorderItem: (from, to) {
              if (from != to) {
                scope.apply(g.moveLayer(from, to), 'Move ${layers[from]?.title ?? 'picture'}');
              }
            },
            itemBuilder: (context, at) {
              final gene = layers[at], i = g.indexOfLayer(at);
              return ReorderableDelayedDragStartListener(
                key: ValueKey(gene == null ? 'picture' : gene.group == null ? gene : gene.id),
                index: at,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: gene == null
                      ? Tooltip(
                          message: scope.isGroup && g.start == Start.below
                              ? 'Everything below the group'
                              : 'Picture. Filters before it go behind it',
                          child: _pill(
                              onTap: onLayers,
                              icon: scope.isGroup && g.start == Start.below
                                  ? Icons.vertical_align_bottom
                                  : Icons.image_outlined))
                      : Opacity(
                          opacity: gene.enabled ? 1 : 0.5,
                          child: _pill(
                              onTap: () => onEdit(i),
                              icon: !gene.enabled
                                  ? Icons.visibility_off
                                  : gene.group == null
                                      ? null
                                      : Icons.folder_outlined,
                              text: '${i + 1}  ${gene.title}'),
                        ),
                ),
              );
            },
          ),
        ),
        TextButton.icon(
            onPressed: onLayers, icon: const Icon(Icons.layers_outlined, size: 20), label: const Text('Layers')),
        if (scope.canFlatten)
          IconButton(
              onPressed: onFlatten,
              icon: const Icon(Icons.compress),
              color: accent,
              tooltip: scope.isGroup ? 'Flatten this group' : 'Flatten'),
        const SizedBox(width: 4),
      ]),
    );
  }

  Widget _pill({required VoidCallback onTap, String? text, IconData? icon}) => Material(
        color: raised,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: text == null ? 10 : 14),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null)
                Padding(
                  padding: EdgeInsets.only(right: text == null ? 0 : 6),
                  child: Icon(icon,
                      size: text == null ? 20 : 16, semanticLabel: switch (icon) {
                        Icons.visibility_off => 'Hidden',
                        Icons.folder_outlined => 'Group',
                        _ => null,
                      }),
                ),
              if (text != null)
                // Short enough to drag along the strip of a small phone.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
            ]),
          ),
        ),
      );
}

/// How to save the picture. Pops with true to go ahead.
class _SaveSheet extends StatelessWidget {
  const _SaveSheet({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final s = session, size = s.exportCanvas;
          return SafeArea(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('PNG')),
                      ButtonSegment(value: true, label: Text('JPEG')),
                    ],
                    selected: {s.saveAsJpeg},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => s.change(() => s.saveAsJpeg = v.first),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Text(
                      s.saveAsJpeg
                          ? 'Smaller files. See-through parts turn white.'
                          : 'Exact colors, and see-through parts stay that way.',
                      style: const TextStyle(fontSize: 13, color: inkSoft)),
                ),
                if (s.saveAsJpeg)
                  LabeledSlider(
                    label: 'Quality',
                    valueText: '${s.jpegQuality}%',
                    value: (s.jpegQuality - 40) / 60,
                    onStart: () {},
                    onChanged: (t) => s.change(() => s.jpegQuality = (40 + t * 60).round()),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SegmentedButton<double>(
                    segments: [
                      for (final k in {0.25, 0.5, 1.0, 2.0, s.saveScale}.toList()..sort())
                        ButtonSegment(value: k, label: Text('${(k * 100).round()}%')),
                    ],
                    selected: {s.saveScale},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => s.change(() => s.saveScale = v.first),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text('Save ${size.width} × ${size.height}'),
                  ),
                ),
              ]),
            ),
          );
        },
      );
}
