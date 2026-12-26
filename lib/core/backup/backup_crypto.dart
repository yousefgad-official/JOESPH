import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// The encrypted container for a JOESPH backup.
///
/// Layout, little endian where it matters:
///   8 bytes  magic "JOESPHBK"
///   1 byte   format version (1)
///   4 bytes  PBKDF2 iterations
///   16 bytes salt
///   12 bytes nonce
///   rest     AES-256-GCM ciphertext with its 16 byte tag appended
///
/// The password is the user's. Nothing about it is stored: only the salt and
/// the iteration count are, which is what a restore needs to derive the same
/// key again.
class BackupEnvelope {
  const BackupEnvelope({required this.bytes, required this.iterations});

  final Uint8List bytes;
  final int iterations;
}

/// What went wrong with a backup file, so the screen can say something the
/// user can act on instead of blaming the password every time.
enum BackupProblem { wrongPassword, corrupt, newerFormat, database, unknown }

class BackupFormatException implements Exception {
  BackupFormatException(this.message, [this.problem = BackupProblem.unknown]);
  final String message;
  final BackupProblem problem;

  @override
  String toString() => message;
}

const _magic = [0x4A, 0x4F, 0x45, 0x53, 0x50, 0x48, 0x42, 0x4B]; // JOESPHBK
const _formatVersion = 1;

/// The work factor range this version accepts from a backup file.
const int minIterations = 1000;
const int maxIterations = 5000000;

/// 150k iterations of PBKDF2-HMAC-SHA256. Slow enough to matter on a phone,
/// fast enough that a restore does not feel broken.
const defaultIterations = 150000;

Uint8List _pbkdf2(String password, Uint8List salt, int iterations, int length) {
  final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(Pbkdf2Parameters(salt, iterations, length));
  return derivator.process(Uint8List.fromList(utf8.encode(password)));
}

Uint8List encryptBackup({
  required Uint8List payload,
  required String password,
  int iterations = defaultIterations,
  Random? random,
}) {
  if (password.isEmpty) {
    throw BackupFormatException('A backup needs a password.');
  }
  final rng = random ?? Random.secure();
  final salt = Uint8List.fromList(List<int>.generate(16, (_) => rng.nextInt(256)));
  final nonce = Uint8List.fromList(List<int>.generate(12, (_) => rng.nextInt(256)));
  final key = _pbkdf2(password, salt, iterations, 32);

  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      true,
      AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)),
    );
  final ciphertext = cipher.process(payload);

  final out = BytesBuilder();
  out.add(_magic);
  out.addByte(_formatVersion);
  out.add(Uint8List(4)..buffer.asByteData().setUint32(0, iterations, Endian.little));
  out.add(salt);
  out.add(nonce);
  out.add(ciphertext);
  return out.toBytes();
}

/// Opens a backup with [password]. Throws [BackupFormatException] when the file
/// is not a JOESPH backup, and a plain [InvalidCipherTextException] message
/// when the password is wrong.
Uint8List decryptBackup(Uint8List bytes, String password) {
  if (bytes.length < _magic.length + 1 + 4 + 16 + 12 + 16) {
    throw BackupFormatException(
      'That file is too small to be a backup.',
      BackupProblem.corrupt,
    );
  }
  for (var i = 0; i < _magic.length; i++) {
    if (bytes[i] != _magic[i]) {
      throw BackupFormatException(
      'That is not a JOESPH backup file.',
      BackupProblem.corrupt,
    );
    }
  }
  final version = bytes[_magic.length];
  if (version != _formatVersion) {
    throw BackupFormatException(
      'This backup was made by a newer version of the app (format $version).',
      BackupProblem.newerFormat,
    );
  }
  var offset = _magic.length + 1;
  final iterations =
      ByteData.sublistView(bytes, offset, offset + 4).getUint32(0, Endian.little);
  // The work factor comes from the file, so it is bounded before it is used:
  // a file claiming four billion iterations would otherwise freeze the app
  // while PBKDF2 runs.
  if (iterations < minIterations || iterations > maxIterations) {
    throw BackupFormatException(
      'This backup asks for an unsupported amount of work ($iterations).',
    );
  }
  offset += 4;
  final salt = Uint8List.sublistView(bytes, offset, offset + 16);
  offset += 16;
  final nonce = Uint8List.sublistView(bytes, offset, offset + 12);
  offset += 12;
  final ciphertext = Uint8List.sublistView(bytes, offset);

  final key = _pbkdf2(password, salt, iterations, 32);
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      false,
      AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)),
    );
  return cipher.process(ciphertext);
}

/// What the header of a backup says, without needing the password.
({int iterations}) readBackupHeader(Uint8List bytes) {
  if (bytes.length < _magic.length + 5) {
    throw BackupFormatException(
      'That file is too small to be a backup.',
      BackupProblem.corrupt,
    );
  }
  for (var i = 0; i < _magic.length; i++) {
    if (bytes[i] != _magic[i]) {
      throw BackupFormatException(
      'That is not a JOESPH backup file.',
      BackupProblem.corrupt,
    );
    }
  }
  final offset = _magic.length + 1;
  final iterations =
      ByteData.sublistView(bytes, offset, offset + 4).getUint32(0, Endian.little);
  return (iterations: iterations);
}
