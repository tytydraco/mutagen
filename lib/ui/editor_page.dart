import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/canvas.dart';
import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../platform/platform.dart' as platform;
import '../session.dart';
import 'canvas_page.dart';
import 'controls.dart';
import 'filter_browser.dart';
import 'filter_page.dart';
import 'settings_page.dart';
import 'size_fields.dart';
import 'theme.dart';
import 'zoom_view.dart';

/// Home: the picture, the filters on it, and every filter there is.
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.session});

  final Session session;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  Session get s => widget.session;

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

  void _newPicture() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (icon, title, act) in [
            (Icons.photo_library_outlined, 'Open a picture', _openPhoto),
            (Icons.crop_square, 'Start from an empty canvas', _newCanvas),
          ])
            ListTile(
              leading: Icon(icon),
              title: Text(title),
              onTap: () {
                Navigator.pop(context);
                act();
              },
            ),
          const SizedBox(height: 12),
        ]),
      ),
    );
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

  Genome _with(FilterSpec f) => s.genome.insert(s.genome.genes.length, Gene(filterId: f.id, seed: previewSeed));

  bool _hasRoom() {
    if (s.genome.genes.length < maxFilters) return true;
    _say('This picture has $maxFilters filters, which is the limit.',
        action: SnackBarAction(label: 'Flatten', onPressed: _flatten));
    return false;
  }

  void _add(FilterSpec f) {
    if (_hasRoom()) s.apply(_with(f), f.name);
  }

  Future<void> _tryOut(FilterSpec f) async {
    if (!_hasRoom()) return;
    final g = _with(f);
    final result = await _push<Genome>(
        FilterPage(session: s, genome: g, index: g.genes.length - 1, isNew: true));
    if (result != null) s.apply(result, f.name);
  }

  Future<void> _edit(int i) async {
    final before = s.genome, name = before.genes[i].spec.name;
    final result = await _push<Genome>(FilterPage(session: s, genome: before, index: i));
    if (result == null) return;
    s.apply(result, result.genes.length < before.genes.length ? 'Remove $name' : 'Change $name');
  }

  Future<void> _flatten() async {
    if (!s.canFlatten) return;
    final done = await _withProgress('Flattening', (p) async {
      await s.flatten(p);
      return true;
    });
    if (!mounted) return;
    _say(done == null
        ? "This device couldn't draw the picture at full size."
        : 'Filters are now part of the picture. Undo brings them back.');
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
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) => CallbackShortcuts(
          bindings: {
            for (final (control, meta) in const [(true, false), (false, true)]) ...{
              SingleActivator(LogicalKeyboardKey.keyZ, control: control, meta: meta): s.undo,
              SingleActivator(LogicalKeyboardKey.keyZ, control: control, meta: meta, shift: true): s.redo,
              SingleActivator(LogicalKeyboardKey.keyY, control: control, meta: meta): s.redo,
              SingleActivator(LogicalKeyboardKey.keyO, control: control, meta: meta): _openPhoto,
              SingleActivator(LogicalKeyboardKey.keyS, control: control, meta: meta): _export,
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
    final bar = _TopBar(
      session: s,
      onNew: _newPicture,
      onCanvas: _editCanvas,
      onSettings: () => _push<void>(SettingsPage(session: s)),
      onSave: _export,
    );
    final filters = _FilterStrip(session: s, onEdit: _edit, onFlatten: _flatten);
    final isPhone = MediaQuery.sizeOf(context).width < 800;
    final scrolls = isPhone && s.view == FilterView.grid;
    final browser = Column(children: [
      _ViewSwitch(session: s),
      Expanded(
        child: FilterBrowser(
          key: _browser,
          session: s,
          genome: s.genome,
          onPick: _tryOut,
          onAdd: _add,
          onFullScreen: (f) => showFullScreen(context, s, _with(f)),
          primary: scrolls ? true : null,
          onSearch: () => _scrollTo((p) => p.maxScrollExtent),
        ),
      ),
    ]);

    // The carousel's middle picture takes the place of the one on top.
    if (s.view == FilterView.carousel) return Column(children: [bar, Expanded(child: browser), filters]);

    final picture = PictureView(session: s, genome: s.genome, wheel: !isPhone);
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

/// The picture's own actions on the left, history in the middle, saving on the
/// right.
class _TopBar extends StatelessWidget {
  const _TopBar(
      {required this.session,
      required this.onNew,
      required this.onCanvas,
      required this.onSettings,
      required this.onSave});

  final Session session;
  final VoidCallback onNew, onCanvas, onSettings, onSave;

  @override
  Widget build(BuildContext context) {
    final undo = session.undoLabel, redo = session.redoLabel;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
        child: Row(children: [
          IconButton(
              onPressed: onNew, icon: const Icon(Icons.add_photo_alternate_outlined), tooltip: 'New picture'),
          IconButton(onPressed: onCanvas, icon: const Icon(Icons.crop), tooltip: 'Canvas size and crop'),
          IconButton(onPressed: onSettings, icon: const Icon(Icons.settings_outlined), tooltip: 'Settings'),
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

/// The filters on the picture, in order. Tap one to change it, and hold and
/// drag to move it.
class _FilterStrip extends StatelessWidget {
  const _FilterStrip({required this.session, required this.onEdit, required this.onFlatten});

  final Session session;
  final ValueChanged<int> onEdit;
  final VoidCallback onFlatten;

  @override
  Widget build(BuildContext context) {
    final genes = session.genome.genes;
    if (genes.isEmpty) {
      return const SizedBox(
        height: 60,
        child: Center(child: Text('No filters yet. Pick one to begin.', style: TextStyle(color: inkSoft))),
      );
    }
    return SizedBox(
      height: 60,
      child: Row(children: [
        Expanded(
          child: ReorderableListView.builder(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            itemCount: genes.length,
            onReorderItem: (from, to) {
              if (from != to) session.apply(session.genome.move(from, to), 'Move ${genes[from].spec.name}');
            },
            itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
              key: ObjectKey(genes[i]),
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Opacity(
                  opacity: genes[i].enabled ? 1 : 0.5,
                  child: Material(
                    color: raised,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onEdit(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (!genes[i].enabled)
                            const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Icon(Icons.visibility_off, size: 16, semanticLabel: 'Hidden'),
                            ),
                          Text('${i + 1}  ${genes[i].spec.name}'),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        TextButton.icon(
            onPressed: session.canFlatten ? onFlatten : null,
            icon: const Icon(Icons.layers_outlined, size: 20),
            label: const Text('Flatten')),
        const SizedBox(width: 8),
      ]),
    );
  }
}

/// Switches between the two ways to look through the filters.
class _ViewSwitch extends StatelessWidget {
  const _ViewSwitch({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<FilterView>(
            segments: [
              const ButtonSegment(value: FilterView.carousel, label: Text('Carousel')),
              ButtonSegment(value: FilterView.grid, label: Text('All ${allFilters.length} filters')),
            ],
            selected: {session.view},
            showSelectedIcon: false,
            onSelectionChanged: (v) => session.change(() => session.view = v.first),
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
