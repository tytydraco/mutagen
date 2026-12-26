import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../engine/layer_image.dart';
import 'crop_box.dart';

/// Chooses the part of an image layer to use. Pops with it in fractions, or
/// null if nothing should change.
class ImageCropPage extends StatefulWidget {
  const ImageCropPage({super.key, required this.image, required this.crop, required this.canvasAspect});

  final LayerImage image;
  final Rect crop;
  final double canvasAspect;

  @override
  State<ImageCropPage> createState() => _ImageCropPageState();
}

class _ImageCropPageState extends State<ImageCropPage> {
  static const _all = Rect.fromLTWH(0, 0, 1, 1);

  late Rect _crop = widget.crop;

  /// The width over height the box is held to, in pixels, or null for any.
  double? _shape;
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    widget.image.open(1).then((image) => mounted ? setState(() => _image = image) : image.dispose());
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  void _pick(double? shape) => setState(() {
        _shape = shape;
        if (shape != null) _crop = largestCrop(shape / _aspect, _crop);
      });

  double get _aspect => _image!.width / _image!.height;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
              onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close), tooltip: 'Cancel'),
          title: const Text('Crop image'),
          actions: [
            TextButton(
                onPressed: () => setState(() {
                      _shape = null;
                      _crop = _all;
                    }),
                child: const Text('Reset')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton(onPressed: () => Navigator.pop(context, _crop), child: const Text('Done')),
            ),
          ],
        ),
        body: SafeArea(
          child: _image == null
              ? const SizedBox()
              : Column(children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: CropBox(
                          image: _image!,
                          crop: _crop,
                          shape: _shape == null ? null : _shape! / _aspect,
                          onChanged: (r) => setState(() => _crop = r)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Wrap(spacing: 8, children: [
                      for (final (name, shape) in [('Free', null), ('Canvas shape', widget.canvasAspect), ('Square', 1.0)])
                        ChoiceChip(
                          label: Text(name),
                          selected: _shape == shape,
                          showCheckmark: false,
                          onSelected: (_) => _pick(shape),
                        ),
                    ]),
                  ),
                ]),
        ),
      );
}
