import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:web/web.dart' as web;

Future<Uint8List?> pickImage() async {
  const images = XTypeGroup(label: 'Images', mimeTypes: ['image/*']);
  return (await openFile(acceptedTypeGroups: [images]))?.readAsBytes();
}

/// index.html may define `mutagenSave(name, blob)` for hosts that block
/// ordinary downloads. It resolves to false when the person declines.
Future<String?> savePicture(Uint8List bytes, String name, {required bool jpeg}) async {
  final file = jpeg ? '$name.jpg' : '$name.png';
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: jpeg ? 'image/jpeg' : 'image/png'));
  final custom = globalContext['mutagenSave'];
  if (custom.isA<JSFunction>()) {
    final done = (custom as JSFunction).callAsFunction(null, file.toJS, blob) as JSPromise<JSBoolean>;
    return (await done.toDart).toDart ? 'your downloads' : null;
  }
  final url = web.URL.createObjectURL(blob);
  web.HTMLAnchorElement()
    ..href = url
    ..download = file
    ..click();
  // Some browsers read the file a moment after the click.
  Future.delayed(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  return 'your downloads';
}

/// Pictures are too big for browser local storage, so the web version starts
/// with the sample each time. Recipes are still kept.
Future<void> saveSource(Uint8List bytes) async {}
Future<Uint8List?> loadSource() async => null;
Future<void> saveLayers(Map<String, Uint8List> layers) async {}
Future<Map<String, Uint8List>> loadLayers() async => {};
