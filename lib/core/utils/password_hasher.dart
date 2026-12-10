// 2026-12-10: new file. Turns a password into a salted PBKDF2 hash.
import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

class PasswordHasher {
  // Repeating the hash many times makes guessing slow.
  // OWASP suggests 600,000; we use 100,000 so login stays quick on an emulator.
  static const iterations = 100000;

  // 16 secure random bytes, stored as text
  static String newSalt() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  // compute() runs the slow work off the UI thread on Android (not on web)
  static Future<String> hash(String password, String salt, int rounds) =>
      compute(_derive, (password, salt, rounds));
}

Future<String> _derive((String, String, int) input) async {
  final (password, salt, rounds) = input;
  final algorithm = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: 256);
  final key = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)), nonce: base64Decode(salt));
  return base64Encode(await key.extractBytes());
}