import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/canvas.dart';
import '../engine/filter.dart';
import '../engine/filters.g.dart';
import '../engine/genome.dart';
import '../engine/mutate.dart';
import '../platform/platform.dart' as platform;
import '../session.dart';
import 'canvas_page.dart';
import 'controls.dart';
import 'filter_browser.dart';
import 'images.dart';
import 'recipes_page.dart';
import 'settings_page.dart';
import 'size_fields.dart';
import 'theme.dart';
import 'tree_page.dart';
import 'tune_page.dart';

/// Home: the current picture, and a grid of its variations.
class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.session});

  final Session session;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  Session get s => widget.session;

  void _say(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action, persist: false));
  }

  Future<T?> _push<T>(Widget page) =>
      Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

  Future<void> _tune([Genome? from, FilterSpec? adding]) async {
    final g = await _push<Genome>(TunePage(session: s, genome: from ?? s.current.genome, adding: adding));
    if (g != null) await s.adopt(g, adding?.name ?? 'Tuned by hand');
  }

  bool _hasRoom() {
    if (s.current.genome.genes.length < maxGenesByHand) return true;
    _say('This picture has $maxGenesByHand filters, which is the limit.',
        action: SnackBarAction(label: 'Flatten', onPressed: _flatten));
    return false;
  }

  void _addFilter(FilterSpec f) {
    if (_hasRoom()) _tune(null, f);
  }

  void _useFilter(FilterSpec f) {
    if (!_hasRoom()) return;
    final g = s.current.genome;
    s.adopt(g.insert(g.genes.length, Gene(filterId: f.id, seed: previewSeed)), f.name);
  }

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
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Text('A new picture starts a new family tree. Saved recipes stay.',
                style: TextStyle(color: inkSoft, fontSize: 13)),
          ),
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
    if (spec != null) await s.setCanvas(spec);
  }

  Future<void> _flatten() async {
    if (!s.canFlatten) return;
    final done = await _withProgress('Flattening', (p) async {
      await s.flatten(p);
      return true;
    });
    if (!mounted) return;
    if (done == null) return _say("This device couldn't draw the picture at full size.");
    _say('Filters are now part of the picture.', action: SnackBarAction(label: 'Undo', onPressed: s.unflatten));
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

  Future<void> _saveRecipe(Genome g) async {
    if (g.genes.isEmpty) return _say('Pick a variation first, then save its recipe.');
    final name = TextEditingController(text: g.genes.take(2).map((x) => x.spec.name).join(' + '));
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save recipe'),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, name.text), child: const Text('Save')),
        ],
      ),
    );
    if (result == null || !mounted) return;
    s.saveRecipe(result.trim().isEmpty ? 'Untitled' : result.trim(), g);
    _say('Recipe saved. Use it on any picture.');
  }

  void _settings() => _push<void>(SettingsPage(session: s));

  Future<void> _inspect(Variation v) async {
    final act = await _push<String>(_InspectPage(session: s, variation: v));
    if (!mounted) return;
    switch (act) {
      case 'evolve':
        s.choose(v);
      case 'tune':
        _tune(v.genome);
      case 'breed':
        s.breedWith(v.genome);
      case 'save':
        _saveRecipe(v.genome);
    }
  }

  Future<void> _recipes() async {
    final r = await _push<(String, Recipe)>(RecipesPage(session: s));
    if (r == null) return;
    r.$1 == 'use' ? s.adopt(r.$2.genome, r.$2.name) : s.breedWith(r.$2.genome);
  }

  void _back() {
    if (s.current.parent case final p?) {
      s.goTo(p);
    } else {
      s.unflatten();
    }
  }

  // Scrolls the picture out of the way of the list on a phone.
  final _scroll = ScrollController();
  // Keeps the search and category when the layout around the list changes.
  final _browser = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollTo(double Function(ScrollPosition) where) {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(where(_scroll.position),
        duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  void _showPicture() => _scrollTo((_) => 0);

  List<Widget> get _actions => [
    IconButton(
        onPressed: s.isReady ? _newPicture : null,
        icon: const Icon(Icons.add_photo_alternate_outlined),
        tooltip: 'New picture'),
    IconButton(
        onPressed: s.isReady ? _editCanvas : null,
        icon: const Icon(Icons.crop),
        tooltip: 'Canvas size and crop'),
    IconButton(
        onPressed: s.isReady ? _export : null,
        icon: const Icon(Icons.save_alt),
        tooltip: 'Save picture'),
    PopupMenuButton<VoidCallback>(
      enabled: s.isReady,
      onSelected: (act) => act(),
      itemBuilder: (_) => [
        PopupMenuItem(value: _recipes, child: const Text('Recipes')),
        PopupMenuItem(value: () => _push<void>(TreePage(session: s)), child: const Text('Family tree')),
        PopupMenuItem(value: _settings, child: const Text('Settings')),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) => CallbackShortcuts(
          // While the filter list is open these keys may be typing a search.
          bindings: s.view != HomeView.mutations ? const {} : {
            const SingleActivator(LogicalKeyboardKey.space): s.mutate,
            const SingleActivator(LogicalKeyboardKey.keyE): _tune,
            const SingleActivator(LogicalKeyboardKey.keyT): () => _push<void>(TreePage(session: s)),
            const SingleActivator(LogicalKeyboardKey.keyO): _openPhoto,
            const SingleActivator(LogicalKeyboardKey.keyS): _export,
            const SingleActivator(LogicalKeyboardKey.keyC): _editCanvas,
            const SingleActivator(LogicalKeyboardKey.keyF): _flatten,
            const SingleActivator(LogicalKeyboardKey.backspace): _back,
            for (final (i, k) in [
              LogicalKeyboardKey.digit1, LogicalKeyboardKey.digit2, LogicalKeyboardKey.digit3, //
              LogicalKeyboardKey.digit4, LogicalKeyboardKey.digit5, LogicalKeyboardKey.digit6,
              LogicalKeyboardKey.digit7, LogicalKeyboardKey.digit8, LogicalKeyboardKey.digit9,
            ].indexed)
              SingleActivator(k): () {
                if (i < s.variations.length && s.variations[i].image != null) s.choose(s.variations[i]);
              },
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              appBar: _isPhone(context) && s.isReady && s.view != HomeView.carousel
                  ? null
                  : AppBar(title: const Text('Mutagen'), actions: _actions),
              body: !s.isReady ? const Center(child: CircularProgressIndicator()) : SafeArea(child: _body(context)),
            ),
          ),
        ),
      );

  static bool _isPhone(BuildContext context) => MediaQuery.sizeOf(context).width < 800;

  Widget _body(BuildContext context) {
    final onBack = s.current.parent == null && !s.canUnflatten ? null : _back;
    final onFlatten = s.canFlatten ? _flatten : null;
    final strip = _LineageStrip(session: s, onTree: () => _push<void>(TreePage(session: s)));
    final phone = _isPhone(context);

    if (s.view == HomeView.carousel) {
      return Column(children: [
        _PanelSwitch(session: s),
        Expanded(
          child: FilterBrowser(
            key: _browser,
            session: s,
            genome: s.current.genome,
            onPick: _addFilter,
            onUse: _useFilter,
            carouselButtons: [
              IconButton(
                  onPressed: onBack,
                  icon: const Icon(Icons.undo),
                  tooltip: s.current.parent == null ? 'Undo flatten' : 'Back a generation'),
              IconButton(
                  onPressed: onFlatten,
                  icon: const Icon(Icons.layers_outlined),
                  tooltip: 'Flatten filters into the picture'),
            ],
          ),
        ),
        strip,
      ]);
    }

    final hero = _Hero(
      session: s,
      onTune: _tune,
      onSaveRecipe: () => _saveRecipe(s.current.genome),
      onBack: onBack,
      onFlatten: onFlatten,
    );
    final explore = ColoredBox(
      color: panel,
      child: Column(children: [
        _PanelSwitch(session: s),
        if (s.view == HomeView.grid)
          Expanded(
            child: FilterBrowser(
              key: _browser,
              session: s,
              genome: s.current.genome,
              onPick: _addFilter,
              primary: phone ? true : null,
              onSearch: () => _scrollTo((p) => p.maxScrollExtent),
            ),
          )
        else ...[
          Expanded(
            child: _VariationGrid(
              session: s,
              onOpen: _inspect,
              onChoose: (v) {
                _showPicture();
                s.choose(v);
              },
              primary: phone ? true : null,
            ),
          ),
          _MutateBar(session: s, onSettings: _settings),
        ],
      ]),
    );
    if (!phone) {
      return Row(children: [
        Expanded(flex: 5, child: Column(children: [Expanded(child: hero), strip])),
        Expanded(flex: 6, child: explore),
      ]);
    }
    // Everything above the list scrolls away, and then the list fills the
    // screen and scrolls by itself.
    return LayoutBuilder(
      builder: (context, box) => Stack(children: [
        NestedScrollView(
          controller: _scroll,
          headerSliverBuilder: (_, _) => [
            SliverAppBar(primary: false, title: const Text('Mutagen'), actions: _actions),
            SliverToBoxAdapter(
              child: SizedBox(height: math.max(140, (box.maxHeight - kToolbarHeight) * 0.36), child: hero),
            ),
            SliverToBoxAdapter(child: strip),
          ],
          body: explore,
        ),
        Positioned(
          right: 12,
          bottom: s.view == HomeView.mutations ? 78 : 16,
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
                onPressed: _showPicture, icon: const Icon(Icons.arrow_upward), tooltip: 'Back to the picture'),
          ),
        ),
      ]),
    );
  }
}

/// The current picture. Hold it to see the original.
class _Hero extends StatefulWidget {
  const _Hero({required this.session, required this.onTune, required this.onSaveRecipe, this.onBack, this.onFlatten});

  final Session session;
  final VoidCallback onTune, onSaveRecipe;
  final VoidCallback? onBack, onFlatten;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  bool _original = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final soft = IconButton.styleFrom(backgroundColor: const Color(0xCC212121), minimumSize: const Size(48, 48));
    return GestureDetector(
      onLongPressStart: (_) => setState(() => _original = true),
      onLongPressEnd: (_) => setState(() => _original = false),
      child: Stack(fit: StackFit.expand, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Stack(fit: StackFit.expand, children: [
            GenomeImage(renderer: s.renderer, genome: s.current.genome, base: s.work, fit: BoxFit.contain),
            if (_original) HeldImage(s.work, fit: BoxFit.contain),
            GuideLines(guides: s.guides, aspect: s.aspect),
          ]),
        ),
        if (_original) const Align(alignment: Alignment.topCenter, child: Chip(label: Text('Original'))),
        Positioned(
          left: 12,
          bottom: 8,
          child: IconButton(
              onPressed: widget.onBack, style: soft, icon: const Icon(Icons.undo), tooltip: s.current.parent == null ? 'Undo flatten' : 'Back a generation'),
        ),
        Positioned(
          right: 12,
          bottom: 8,
          child: Row(children: [
            IconButton(
                onPressed: widget.onFlatten,
                style: soft,
                icon: const Icon(Icons.layers_outlined),
                tooltip: 'Flatten filters into the picture'),
            const SizedBox(width: 8),
            IconButton(
                onPressed: widget.onSaveRecipe,
                style: soft,
                icon: const Icon(Icons.bookmark_add_outlined),
                tooltip: 'Save recipe'),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
                onPressed: widget.onTune, icon: const Icon(Icons.tune, size: 20), label: const Text('Tune')),
          ]),
        ),
      ]),
    );
  }
}

/// Every generation from the original to now.
class _LineageStrip extends StatelessWidget {
  const _LineageStrip({required this.session, required this.onTree});

  final Session session;
  final VoidCallback onTree;

  @override
  Widget build(BuildContext context) {
    final line = session.lineage.reversed.toList();
    return SizedBox(
      height: 64,
      child: Row(children: [
        Expanded(
          // Reversed so that the newest generation is always in view.
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            reverse: true,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            itemCount: line.length,
            itemBuilder: (context, i) {
              final n = line[i];
              return Tooltip(
                message: n.label,
                child: GestureDetector(
                  key: ValueKey(n.id),
                  onTap: () => session.goTo(n.id),
                  child: Container(
                    width: 48,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    clipBehavior: Clip.antiAlias,
                    foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: n.id == session.currentId ? Border.all(color: accent, width: 2.5) : null,
                    ),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: raised),
                    child: GenomeImage(
                        renderer: session.renderer, genome: n.genome, base: session.mini, queued: true),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(onPressed: onTree, icon: const Icon(Icons.account_tree_outlined), tooltip: 'Family tree'),
        ),
      ]),
    );
  }
}

/// Lets mutation suggest what comes next, or picks it from every filter.
class _PanelSwitch extends StatelessWidget {
  const _PanelSwitch({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<HomeView>(
            segments: [
              const ButtonSegment(value: HomeView.mutations, label: Text('Mutations')),
              const ButtonSegment(value: HomeView.carousel, label: Text('Carousel')),
              ButtonSegment(value: HomeView.grid, label: Text('All ${allFilters.length}')),
            ],
            selected: {session.view},
            showSelectedIcon: false,
            onSelectionChanged: (v) => session.show(v.first),
          ),
        ),
      );
}

class _VariationGrid extends StatelessWidget {
  const _VariationGrid({required this.session, required this.onOpen, required this.onChoose, this.primary});

  final Session session;
  final ValueChanged<Variation> onOpen, onChoose;
  final bool? primary;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final cols = math.max(2, (box.maxWidth / (box.maxWidth > 500 ? 190 : 130)).floor());
        return CustomScrollView(primary: primary, slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Text(session.error ?? 'Tap one to evolve it. Hold one to look closer.',
                  style: const TextStyle(fontSize: 13, color: inkSoft)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(10),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: session.aspect.clamp(0.72, 1.5),
              ),
              itemCount: session.variations.length,
              itemBuilder: (context, i) => _tile(session.variations[i]),
            ),
          ),
        ]);
      });

  Widget _tile(Variation v) {
    final image = v.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ColoredBox(
        color: raised,
        child: image == null
            ? null
            : Stack(fit: StackFit.expand, children: [
                HeldImage(image),
                if (v.label.isNotEmpty)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      color: const Color(0xA6101010),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      child: Text(v.label,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                Material(
                  color: Colors.transparent,
                  child: Semantics(
                    button: true,
                    label: 'Variation: ${v.label}',
                    child: InkWell(
                      onTap: () => onChoose(v),
                      onLongPress: () => onOpen(v),
                      onSecondaryTap: () => onOpen(v),
                    ),
                  ),
                ),
              ]),
      ),
    );
  }
}

class _MutateBar extends StatelessWidget {
  const _MutateBar({required this.session, required this.onSettings});

  final Session session;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 10),
        child: Row(children: [
          IconButton(onPressed: onSettings, icon: const Icon(Icons.settings_outlined), tooltip: 'Settings'),
          const Text('Subtle', style: TextStyle(fontSize: 13, color: inkSoft)),
          Expanded(
            child: Slider(
              value: session.wildness,
              onChanged: session.setWildness,
              onChangeEnd: (_) => session.mutate(),
              semanticFormatterCallback: (v) => 'Wildness ${(v * 100).round()}%',
            ),
          ),
          const Text('Wild', style: TextStyle(fontSize: 13, color: inkSoft)),
          const SizedBox(width: 12),
          FilledButton(onPressed: session.mutate, child: const Text('Mutate')),
        ]),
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

/// One variation, large, with everything you can do to it.
class _InspectPage extends StatelessWidget {
  const _InspectPage({required this.session, required this.variation});

  final Session session;
  final Variation variation;

  @override
  Widget build(BuildContext context) {
    final genes = variation.genome.genes;
    return Scaffold(
      appBar: AppBar(title: Text(variation.label, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 8,
              child: SizedBox.expand(
                child: GenomeImage(
                    renderer: session.renderer, genome: variation.genome, base: session.work, fit: BoxFit.contain),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(genes.isEmpty ? 'No filters' : genes.map((g) => g.spec.name).join(', then '),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: inkSoft, fontSize: 14)),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                FilledButton(onPressed: () => Navigator.pop(context, 'evolve'), child: const Text('Evolve this')),
                FilledButton.tonal(onPressed: () => Navigator.pop(context, 'tune'), child: const Text('Tune')),
                FilledButton.tonal(
                    onPressed: () => Navigator.pop(context, 'breed'), child: const Text('Breed with current')),
                FilledButton.tonal(onPressed: () => Navigator.pop(context, 'save'), child: const Text('Save recipe')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
