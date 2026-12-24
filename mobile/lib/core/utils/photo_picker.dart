import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Lets the user pick a photo. Returns null when they cancel.
Future<Uint8List?> pickPhoto() async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    return await file?.readAsBytes();
  } on PlatformException catch (e) {
    debugPrint('Photo picker failed: $e');
    return null;
  }
}
