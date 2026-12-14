import 'dart:io';

Future<void> deleteTempFile(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } on Object {
    // The capture may already have been removed with the camera session.
  }
}
