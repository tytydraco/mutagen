import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

final _isPhone = Platform.isAndroid || Platform.isIOS;

Future<Uint8List?> pickImage() async {
  if (_isPhone) return (await ImagePicker().pickImage(source: ImageSource.gallery))?.readAsBytes();
  const images = XTypeGroup(
    label: 'Images',
    extensions: ['png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif'],
    uniformTypeIdentifiers: ['public.image'],
  );
  return (await openFile(acceptedTypeGroups: [images]))?.readAsBytes();
}

/// Saves a finished picture, a PNG or JPEG file. Returns where it went, or null if cancelled.
Future<String?> savePicture(Uint8List bytes, String name, {required bool jpeg}) async {
  if (_isPhone) {
    if (!await Gal.hasPermission()) await Gal.requestPermission();
    await Gal.putImageBytes(bytes, name: name);
    return 'your photo gallery';
  }
  final end = jpeg ? '.jpg' : '.png';
  final place = await getSaveLocation(suggestedName: '$name$end');
  if (place == null) return null;
  final path = place.path.toLowerCase().endsWith(end) ? place.path : '${place.path}$end';
  await File(path).writeAsBytes(bytes);
  return path;
}

Future<File> get _sourceFile async =>
    File('${(await getApplicationSupportDirectory()).path}/source-image');

/// The picture being worked on, kept so that the app can pick up again.
Future<void> saveSource(Uint8List bytes) async {
  try {
    await (await _sourceFile).writeAsBytes(bytes, flush: true);
  } on Exception {
    // No room or no such folder: carry on without being able to resume.
  }
}

Future<Uint8List?> loadSource() async {
  final f = await _sourceFile;
  return await f.exists() ? f.readAsBytes() : null;
}
