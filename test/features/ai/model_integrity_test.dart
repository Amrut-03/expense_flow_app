// Integrity check run on the downloaded on-device model before it is loaded:
// a file that is missing, the wrong size, or hashes differently must be
// rejected. Uses real temp files; no network.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:expense_flow_app/features/ai/data/gemma/model_integrity.dart';
import 'package:flutter_test/flutter_test.dart';

/// SHA-256 of the ASCII string "abc" (FIPS 180-2 test vector).
const _abcSha =
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';

/// SHA-256 of the empty input.
const _emptySha =
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('model_integrity_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String write(String name, List<int> bytes) {
    final f = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return f.path;
  }

  group('sha256OfFile', () {
    test('matches the known digest of "abc"', () async {
      final path = write('abc.bin', ascii.encode('abc'));
      expect(await sha256OfFile(path), _abcSha);
    });

    test('matches the known digest of an empty file', () async {
      final path = write('empty.bin', const []);
      expect(await sha256OfFile(path), _emptySha);
    });
  });

  group('verifyModelFile', () {
    test('accepts the right size and hash', () async {
      final path = write('m.task', ascii.encode('abc'));
      expect(
        await verifyModelFile(path, sizeBytes: 3, sha256Hex: _abcSha),
        isTrue,
      );
    });

    test('accepts the expected hash in upper case', () async {
      final path = write('m.task', ascii.encode('abc'));
      expect(
        await verifyModelFile(
          path,
          sizeBytes: 3,
          sha256Hex: _abcSha.toUpperCase(),
        ),
        isTrue,
      );
    });

    test('rejects a file of the wrong size', () async {
      final path = write('m.task', ascii.encode('abcd'));
      expect(
        await verifyModelFile(path, sizeBytes: 3, sha256Hex: _abcSha),
        isFalse,
      );
    });

    test('rejects a truncated download (shorter than expected)', () async {
      final path = write('m.task', ascii.encode('ab'));
      expect(
        await verifyModelFile(path, sizeBytes: 3, sha256Hex: _abcSha),
        isFalse,
      );
    });

    test('rejects right-size content that hashes differently', () async {
      final path = write('m.task', ascii.encode('abd'));
      expect(
        await verifyModelFile(path, sizeBytes: 3, sha256Hex: _abcSha),
        isFalse,
      );
    });

    test('rejects a missing file', () async {
      expect(
        await verifyModelFile(
          '${dir.path}/not_there.task',
          sizeBytes: 3,
          sha256Hex: _abcSha,
        ),
        isFalse,
      );
    });

    test('rejects an empty expected hash', () async {
      final path = write('m.task', ascii.encode('abc'));
      expect(await verifyModelFile(path, sizeBytes: 3, sha256Hex: ''), isFalse);
    });

    test('hashes a multi-megabyte file read in chunks', () async {
      // 5 MiB + 7 bytes, so the stream ends on a partial chunk.
      const size = 5 * 1024 * 1024 + 7;
      final bytes = Uint8List(size);
      for (var i = 0; i < size; i++) {
        bytes[i] = (i * 31 + 7) & 0xff;
      }
      final path = write('big.task', bytes);
      // Hashed in one go in memory, independently of the chunked file read.
      final expected = sha256.convert(bytes).toString();
      expect(await sha256OfFile(path), expected);

      expect(
        await verifyModelFile(path, sizeBytes: size, sha256Hex: expected),
        isTrue,
      );

      // One flipped byte in the middle must be caught.
      bytes[size ~/ 2] ^= 0x01;
      File(path).writeAsBytesSync(bytes);
      expect(
        await verifyModelFile(path, sizeBytes: size, sha256Hex: expected),
        isFalse,
      );
    });
  });

  test('ModelIntegrityException carries its message', () {
    const e = ModelIntegrityException('did not match');
    expect(e.message, 'did not match');
    expect(e.toString(), contains('did not match'));
  });

  group('verifyModelFileOnce', () {
    late String path;
    late File marker;

    setUp(() {
      path = write('m.task', ascii.encode('abc'));
      marker = File(verifiedMarkerPath(path));
    });

    Future<bool> once({
      int size = 3,
      String sha = _abcSha,
      bool force = false,
    }) => verifyModelFileOnce(
      path,
      sizeBytes: size,
      sha256Hex: sha,
      force: force,
    );

    test('marker sits next to the model', () {
      expect(verifiedMarkerPath('/a/b/m.task'), '/a/b/m.task.sha256');
    });

    test('first check hashes and writes the marker', () async {
      expect(marker.existsSync(), isFalse);
      expect(await once(), isTrue);
      expect(marker.readAsStringSync().trim(), _abcSha);
    });

    test('marker is written in lower case for an upper-case pin', () async {
      expect(await once(sha: _abcSha.toUpperCase()), isTrue);
      expect(marker.readAsStringSync().trim(), _abcSha);
      // And a later upper-case check accepts the lower-case marker.
      File(path).writeAsStringSync('abd'); // same size, wrong content
      expect(await once(sha: _abcSha.toUpperCase()), isTrue);
    });

    test('with a marker it does not hash again; force does', () async {
      expect(await once(), isTrue);

      // Same size, different content: only a re-hash would notice.
      File(path).writeAsStringSync('abd');
      expect(await once(), isTrue, reason: 'marker trusted, no re-hash');

      expect(await once(force: true), isFalse);
      expect(marker.existsSync(), isFalse, reason: 'failed check drops it');

      // Without the marker, the next plain check hashes and fails too.
      expect(await once(), isFalse);
    });

    test('a valid marker does not save a file of the wrong size', () async {
      expect(await once(), isTrue);
      File(path).writeAsStringSync('abcd');
      expect(await once(), isFalse);
      expect(marker.existsSync(), isFalse);
    });

    test('a stale marker for another hash forces a re-hash', () async {
      marker.writeAsStringSync('0' * 64);
      // Wrong content under a marker for a different pin: hashed, rejected.
      File(path).writeAsStringSync('abd');
      expect(await once(), isFalse);
      expect(marker.existsSync(), isFalse);

      // Right content under a stale marker: hashed, accepted, marker updated.
      File(path).writeAsStringSync('abc');
      marker.writeAsStringSync('0' * 64);
      expect(await once(), isTrue);
      expect(marker.readAsStringSync().trim(), _abcSha);
    });

    test('a missing file fails even with a valid marker', () async {
      marker.writeAsStringSync(_abcSha);
      File(path).deleteSync();
      expect(await once(), isFalse);
      expect(marker.existsSync(), isFalse);
    });

    test(
      'a marker that cannot be written still returns the hash result',
      () async {
        // A directory where the marker file should go: writes fail.
        Directory(verifiedMarkerPath(path)).createSync();

        expect(await once(), isTrue);
        expect(
          FileSystemEntity.typeSync(verifiedMarkerPath(path)),
          FileSystemEntityType.directory,
        );

        File(path).writeAsStringSync('abd');
        expect(await once(), isFalse);
      },
    );
  });
}
