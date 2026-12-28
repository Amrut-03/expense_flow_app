import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

/// Thrown when a downloaded model file doesn't match its pinned size or
/// SHA-256. The file is removed before this is thrown.
class ModelIntegrityException implements Exception {
  const ModelIntegrityException(this.message);

  final String message;

  @override
  String toString() => 'ModelIntegrityException: $message';
}

/// Whether the file at [path] is exactly [sizeBytes] long and hashes to
/// [sha256Hex]. The size is checked first (cheap); the ~550 MB hash runs in
/// a background isolate so the UI keeps drawing.
Future<bool> verifyModelFile(
  String path, {
  required int sizeBytes,
  required String sha256Hex,
}) async {
  final file = File(path);
  if (!await file.exists()) return false;
  if (await file.length() != sizeBytes) return false;
  final actual = await Isolate.run(() => sha256OfFile(path));
  return actual == sha256Hex.toLowerCase();
}

/// Lowercase hex SHA-256 of the file at [path], read in chunks.
Future<String> sha256OfFile(String path) async {
  final digest = await sha256.bind(File(path).openRead()).first;
  return digest.toString();
}

/// Path of the marker that records a passed check for the model at [path].
String verifiedMarkerPath(String path) => '$path.sha256';

/// Like [verifyModelFile], but remembers a passed check in a marker file
/// next to the model, so later loads only re-check the size instead of
/// hashing ~550 MB on every launch. [force] ignores (and replaces) the
/// marker, for a freshly downloaded file. A failed check deletes the marker.
Future<bool> verifyModelFileOnce(
  String path, {
  required int sizeBytes,
  required String sha256Hex,
  bool force = false,
}) async {
  final expected = sha256Hex.toLowerCase();
  final marker = File(verifiedMarkerPath(path));
  final file = File(path);

  if (!force &&
      await file.exists() &&
      await file.length() == sizeBytes &&
      await marker.exists() &&
      (await marker.readAsString()).trim() == expected) {
    return true;
  }

  final ok = await verifyModelFile(
    path,
    sizeBytes: sizeBytes,
    sha256Hex: expected,
  );
  try {
    if (ok) {
      await marker.writeAsString(expected, flush: true);
    } else if (await marker.exists()) {
      await marker.delete();
    }
  } catch (_) {
    // A missing marker only means the next load hashes again.
  }
  return ok;
}
