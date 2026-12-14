import 'delete_temp_file_stub.dart'
    if (dart.library.io) 'delete_temp_file_io.dart'
    as impl;

/// Removes a temporary camera capture. No-op where the path is not a file.
Future<void> deleteTempFile(String path) => impl.deleteTempFile(path);
