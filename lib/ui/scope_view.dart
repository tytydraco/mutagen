import 'package:material_ui/material_ui.dart';

import '../engine/genome.dart';
import '../scope.dart';
import 'theme.dart';
import 'zoom_view.dart';

/// Rebuilds whenever anything changes. Once the group being worked on is gone,
/// such as after an undo, its page closes.
class ScopeBuilder extends StatefulWidget {
  const ScopeBuilder({super.key, required this.scope, required this.builder});

  final LayerScope scope;
  final WidgetBuilder builder;

  @override
  State<ScopeBuilder> createState() => _ScopeBuilderState();
}

class _ScopeBuilderState extends State<ScopeBuilder> {
  // What the page fades out with.
  Widget _last = const SizedBox();
  bool _closing = false;

  void _close() {
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final route = mounted ? ModalRoute.of(context) : null;
      if (route == null) return;
      route.isCurrent ? Navigator.pop(context) : Navigator.removeRoute(context, route);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.scope.session,
        builder: (context, _) {
          if (_closing) return _last;
          if (widget.scope.exists) return _last = widget.builder(context);
          _close();
          return _last;
        },
      );
}

/// The picture with [genome] in place of the list being worked on. A group is
/// shown by itself or in the whole picture, and a button switches between them.
class ScopePicture extends StatelessWidget {
  const ScopePicture({super.key, required this.scope, required this.genome, this.wheel = true});

  final LayerScope scope;
  final Genome genome;
  final bool wheel;

  @override
  Widget build(BuildContext context) {
    final s = scope.session;
    final picture = PictureView(session: s, genome: scope.shown(genome), wheel: wheel);
    if (!scope.isGroup) return picture;
    return Stack(fit: StackFit.expand, children: [
      picture,
      Positioned(
        left: 12,
        bottom: 8,
        child: ActionChip(
          onPressed: () => s.change(() => s.groupInPicture = !s.groupInPicture),
          backgroundColor: const Color(0xCC212121),
          side: BorderSide.none,
          avatar: Icon(s.groupInPicture ? Icons.image_outlined : Icons.layers_outlined, size: 18, color: ink),
          label: Text(s.groupInPicture ? 'Whole picture' : 'Only this group'),
          tooltip: s.groupInPicture ? 'Show only this group' : 'Show the whole picture',
        ),
      ),
    ]);
  }
}
