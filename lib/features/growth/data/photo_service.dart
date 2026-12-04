import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

enum PhotoOrigin { camera, gallery }

/// Takes or picks a photo. Returns the raw bytes, or null if the farmer cancelled.
abstract class PhotoSource {
  Future<Uint8List?> pick(PhotoOrigin origin);

  /// A photo taken while Android killed the app to free memory for the camera
  /// (common on 2–4 GB phones). Returns null when nothing was lost.
  Future<Uint8List?> recoverLost();
}

class ImagePickerPhotoSource implements PhotoSource {
  ImagePickerPhotoSource([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    final file = await _picker.pickImage(
      source: origin == PhotoOrigin.camera ? ImageSource.camera : ImageSource.gallery,
      // Resized natively to the size preparePhoto keeps anyway, so the Dart side
      // never decodes a full camera photo (too slow and too big on cheap phones).
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  @override
  Future<Uint8List?> recoverLost() async {
    if (!Platform.isAndroid) return null;
    try {
      final lost = await _picker.retrieveLostData();
      final file = lost.isEmpty ? null : (lost.file ?? lost.files?.firstOrNull);
      return file?.readAsBytes();
    } catch (_) {
      return null;
    }
  }
}

/// A photo ready to store or upload.
class PreparedPhoto {
  const PreparedPhoto(this.bytes, this.width, this.height);

  final Uint8List bytes;
  final int width;
  final int height;
}

/// Turns the photo upright, shrinks it to [maxSide] px on the long side,
/// removes all EXIF data (including GPS position) and saves it as JPEG
/// quality [quality]. Returns null if the bytes are not an image.
PreparedPhoto? preparePhoto(Uint8List raw, {int maxSide = 1280, int quality = 80}) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  final long = image.width > image.height ? image.width : image.height;
  if (long > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide, interpolation: img.Interpolation.average)
        : img.copyResize(image, height: maxSide, interpolation: img.Interpolation.average);
  }
  // No EXIF at all: no GPS, no camera serial, no time stamp.
  image.exif = img.ExifData();
  return PreparedPhoto(img.encodeJpg(image, quality: quality), image.width, image.height);
}

/// Runs [preparePhoto] off the UI thread.
typedef PhotoPreparer = Future<PreparedPhoto?> Function(Uint8List raw);

Future<PreparedPhoto?> preparePhotoInBackground(Uint8List raw) => Isolate.run(() => preparePhoto(raw));

/// Where prepared photos are kept on the phone.
abstract class PhotoStore {
  /// Saves [bytes] and returns the path to read it back.
  Future<String> save(String name, Uint8List bytes);
  Future<Uint8List?> read(String path);
  Future<void> delete(String path);

  /// Removes every stored photo ("Delete my data").
  Future<void> deleteAll();
}

class FilePhotoStore implements PhotoStore {
  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/growth_photos');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<String> save(String name, Uint8List bytes) async {
    final file = File('${(await _dir()).path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<Uint8List?> read(String path) async {
    final f = File(path);
    return f.existsSync() ? f.readAsBytes() : null;
  }

  @override
  Future<void> delete(String path) async {
    final f = File(path);
    if (f.existsSync()) await f.delete();
  }

  @override
  Future<void> deleteAll() async {
    final dir = await _dir();
    if (dir.existsSync()) await dir.delete(recursive: true);
  }
}

/// In-memory photos for tests.
class MemoryPhotoStore implements PhotoStore {
  final Map<String, Uint8List> files = {};

  @override
  Future<String> save(String name, Uint8List bytes) async {
    final path = 'mem://$name';
    files[path] = bytes;
    return path;
  }

  @override
  Future<Uint8List?> read(String path) async => files[path];

  @override
  Future<void> delete(String path) async => files.remove(path);

  @override
  Future<void> deleteAll() async => files.clear();
}
