import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/filter.dart';
import 'carousel.dart';
import 'color_field.dart';
import 'theme.dart';

/// A labelled slider that reports live values and when a drag starts and ends.
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.valueText,
    required this.value,
    required this.onStart,
    required this.onChanged,
    this.onReset,
    this.divisions,
    this.rainbow = false,
    this.usualEnd,
    this.isUnusual = false,
  });

  final String label, valueText;
  final double value;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;
  final VoidCallback? onReset;
  final int? divisions;
  final bool rainbow;

  /// Where the usual range ends, if the slider goes on past it.
  final double? usualEnd;

  /// Whether the value is outside the usual range.
  final bool isUnusual;

  @override
  Widget build(BuildContext context) {
    Widget slider = Slider(
      value: value.clamp(0, 1),
      secondaryTrackValue: usualEnd?.clamp(0, 1),
      divisions: divisions,
      onChangeStart: (_) => onStart(),
      onChanged: onChanged,
      semanticFormatterCallback: (_) => '$label $valueText',
    );
    if (rainbow) {
      slider = Stack(alignment: Alignment.center, children: [
        Container(
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: LinearGradient(colors: [
              for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h % 360, .8, 1).toColor(),
            ]),
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: Colors.transparent,
            inactiveTrackColor: Colors.transparent,
            thumbColor: HSVColor.fromAHSV(1, value.clamp(0, 1) * 360 % 360, .8, 1).toColor(),
          ),
          child: slider,
        ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: onReset,
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            Text(valueText,
                style: TextStyle(
                    fontSize: 14,
                    color: isUnusual ? accent : inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ]),
        ),
      ),
      SizedBox(height: 40, child: slider),
    ]);
  }
}

/// Goes through a list that loops around, by swiping the button or with the
/// arrows, or opens the whole list with a tap. It makes it quick to try every
/// blend mode in turn.
class OptionPicker extends StatefulWidget {
  const OptionPicker({
    super.key,
    required this.label,
    required this.options,
    required this.index,
    required this.onChanged,
    required this.onBrowse,
  });

  final String label;
  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onBrowse;

  @override
  State<OptionPicker> createState() => _OptionPickerState();
}

class _OptionPickerState extends State<OptionPicker> {
  // Nobody swipes this far back, so the list seems to have no start.
  static const _laps = 1000;

  int get _count => widget.options.length;

  /// The page of the option in use.
  late int _page = _count * _laps + widget.index.clamp(0, _count - 1);
  late final _controller = PageController(initialPage: _page);

  /// How many arrow presses are still gliding. What they pass isn't chosen.
  int _gliding = 0;

  @override
  void didUpdateWidget(OptionPicker old) {
    super.didUpdateWidget(old);
    final index = widget.index.clamp(0, _count - 1);
    if (old.options.length == _count && _page % _count == index) return;
    // Chosen elsewhere, such as in the whole list.
    _page = _count * _laps + index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasClients) _controller.jumpToPage(_page);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _arrived(int page) {
    if (_gliding > 0 || page == _page) return;
    _page = page;
    widget.onChanged(page % _count);
  }

  Future<void> _step(int by) async {
    _page += by;
    widget.onChanged(_page % _count);
    _gliding++;
    await _controller.animateToPage(_page,
        duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
    _gliding--;
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.label.toLowerCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(children: [
        Expanded(child: Text(widget.label, style: const TextStyle(fontSize: 14))),
        IconButton(
            onPressed: () => _step(-1), icon: const Icon(Icons.chevron_left), tooltip: 'Previous $name'),
        Container(
          width: 156,
          height: 44,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: const Color(0xFF3C3C3C), borderRadius: BorderRadius.circular(22)),
          child: NotificationListener<ScrollEndNotification>(
            // A finger can stop a glide halfway and take it back.
            onNotification: (_) {
              if (_controller.page case final at?) _arrived(at.round());
              return true;
            },
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(dragDevices: PointerDeviceKind.values.toSet(), scrollbars: false),
              child: PageView.builder(
                controller: _controller,
                pageSnapping: false,
                physics: const FlingPhysics(1, drag: 0.01),
                onPageChanged: _arrived,
                itemBuilder: (context, page) => TextButton(
                  style: TextButton.styleFrom(
                      foregroundColor: ink, padding: const EdgeInsets.symmetric(horizontal: 12)),
                  onPressed: widget.onBrowse,
                  child: Text(widget.options[page % _count], maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
            ),
          ),
        ),
        IconButton(onPressed: () => _step(1), icon: const Icon(Icons.chevron_right), tooltip: 'Next $name'),
      ]),
    );
  }
}

/// The right control for one filter setting.
class ParamControl extends StatelessWidget {
  const ParamControl({
    super.key,
    required this.spec,
    required this.value,
    required this.onStart,
    required this.onChanged,
    this.onBrowse,
    this.stretch = 1,
  });

  final ParamSpec spec;
  final double value;
  final VoidCallback onStart;
  final ValueChanged<double> onChanged;

  /// Needed for a choice.
  final VoidCallback? onBrowse;

  /// How many times its usual range the slider covers, where that is possible.
  final double stretch;

  @override
  Widget build(BuildContext context) {
    void set(double v) {
      onStart();
      onChanged(v);
    }

    if (spec.isChoice) {
      return OptionPicker(
        label: spec.name,
        options: spec.choices,
        index: value.round(),
        onChanged: (i) => set(i.toDouble()),
        onBrowse: onBrowse!,
      );
    }
    if (spec.kind == ParamKind.color) {
      return ColorField(
        label: spec.name,
        color: 0xFF000000 | value.round(),
        withOpacity: false,
        onChanged: (c) => set((c & 0xFFFFFF).toDouble()),
      );
    }
    final range = spec.stretched(stretch);
    return LabeledSlider(
      label: spec.name,
      valueText: spec.format(value),
      value: range.toSlider(value),
      rainbow: spec.kind == ParamKind.hue,
      divisions: spec.kind == ParamKind.whole ? (range.max - range.min).round() : null,
      usualEnd: range.max > spec.max ? range.toSlider(spec.max) : null,
      isUnusual: !spec.isUsual(value),
      onStart: onStart,
      onChanged: (t) => onChanged(range.fromSlider(t)),
      onReset: () => set(spec.def),
    );
  }
}

/// A line of a menu whose values are what to do.
PopupMenuItem<VoidCallback> menuItem(IconData icon, String text, VoidCallback act, {bool enabled = true}) =>
    PopupMenuItem(
      value: act,
      enabled: enabled,
      child: Row(children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
    );
