import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../engine/renderer.dart';

/// Shows an image that its owner may dispose at any time, by keeping a clone.
class HeldImage extends StatefulWidget {
  const HeldImage(this.image, {super.key, this.fit = BoxFit.cover});

  final ui.Image image;
  final BoxFit fit;

  @override
  State<HeldImage> createState() => _HeldImageState();
}

class _HeldImageState extends State<HeldImage> {
  late ui.Image _held = widget.image.clone();

  @override
  void didUpdateWidget(HeldImage old) {
    super.didUpdateWidget(old);
    if (!_held.isCloneOf(widget.image)) {
      _held.dispose();
      _held = widget.image.clone();
    }
  }

  @override
  void dispose() {
    _held.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RawImage(image: _held, fit: widget.fit, filterQuality: FilterQuality.medium);
}

/// Renders [genome] over [base] and shows it. While a render is running, only
/// the newest change is kept, so dragging a slider never builds up a backlog.
class GenomeImage extends StatefulWidget {
  const GenomeImage({
    super.key,
    required this.renderer,
    required this.genome,
    required this.base,
    this.original,
    this.fit = BoxFit.cover,
    this.queued = false,
  });

  final Renderer renderer;
  final Genome genome;
  final ui.Image base;

  /// The untouched picture, when [base] already has filters on it.
  final ui.Image? original;
  final BoxFit fit;

  /// Wait in line with other thumbnails, one per frame.
  final bool queued;

  @override
  State<GenomeImage> createState() => _GenomeImageState();
}

class _GenomeImageState extends State<GenomeImage> {
  static Future<void> _line = Future.value();

  ui.Image? _image;
  bool _busy = false, _stale = false, _failed = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(GenomeImage old) {
    super.didUpdateWidget(old);
    if (!identical(old.genome, widget.genome) || !identical(old.base, widget.base)) _refresh();
  }

  Future<void> _refresh() async {
    if (_busy) {
      _stale = true;
      return;
    }
    _busy = true;
    if (widget.queued) {
      final turn = _line;
      _line = turn.then((_) async {
        SchedulerBinding.instance.scheduleFrame();
        await SchedulerBinding.instance.endOfFrame;
      });
      await turn;
    }
    do {
      _stale = false;
      if (!mounted) break;
      try {
        final img = await widget.renderer.render(widget.genome, widget.base, original: widget.original);
        if (!mounted) {
          img.dispose();
          break;
        }
        setState(() {
          _image?.dispose();
          _image = img;
          _failed = false;
        });
      } catch (e) {
        debugPrint('$e');
        if (mounted) setState(() => _failed = true);
      }
    } while (_stale);
    _busy = false;
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const Center(child: Icon(Icons.broken_image_outlined));
    return RawImage(image: _image, fit: widget.fit, filterQuality: FilterQuality.medium);
  }
}
