import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// A picture used as a layer, kept as the file it came in.
class LayerImage {
  LayerImage(this.file, {String? id})
      : id = id ?? '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_made++}';

  static int _made = 0;

  /// Names the file while it is stored.
  final String id;
  final Uint8List file;

  /// Enough for every preview, and far less memory than the whole picture.
  static const _previewSize = 2048;
  Future<ui.Image>? _preview;

  /// More than any canvas has use for.
  static const _mostSize = 8192;

  /// The size of the whole picture, once it has been opened.
  int width = 0, height = 0;

  /// The picture with enough pixels to be drawn [size] long. The caller owns it.
  Future<ui.Image> open(int size) async =>
      size > _previewSize ? _decode(_mostSize) : (await (_preview ??= _decode(_previewSize))).clone();

  /// Frees the memory until the picture is needed again.
  void rest() {
    _preview?.then((image) => image.dispose(), onError: (_) {});
    _preview = null;
  }

  Future<ui.Image> _decode(int longest) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(file);
    final codec = await ui.instantiateImageCodecWithSize(buffer, getTargetSize: (w, h) {
      width = w;
      height = h;
      final k = math.min(1.0, longest / math.max(w, h));
      return ui.TargetImageSize(width: math.max(1, (w * k).round()), height: math.max(1, (h * k).round()));
    });
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }
}
