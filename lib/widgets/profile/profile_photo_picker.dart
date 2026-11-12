import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Picks a profile photo from the gallery or camera, already resized on the
/// device to a small JPEG so it can be stored with the account.
class ProfilePhotoPicker {
  ProfilePhotoPicker._();

  static const double maxSide = 384;
  static const int quality = 80;

  /// Firestore documents are capped at 1 MiB; keep well below it
  /// (must match the limit in firestore.rules).
  static const int maxBytes = 700 * 1024;

  /// Returns null when the user cancels.
  /// Throws [PhotoTooLargeException] if the result is still too big.
  static Future<Uint8List?> pick({required bool camera}) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: quality,
      preferredCameraDevice: CameraDevice.front,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) throw const PhotoTooLargeException();
    return bytes;
  }
}

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
  @override
  String toString() => 'That image is too large. Please choose another photo.';
}
