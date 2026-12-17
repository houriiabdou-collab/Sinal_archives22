import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

class PinHasher {
  PinHasher._();

  static const int iterations = 60000;
  static const String legacyVersion = 'v1';
  static const String currentVersion = 'v2';

  static String randomDigits(int n) {
    final r = Random.secure();
    return List.generate(n, (_) => r.nextInt(10)).join();
  }

  /// Ancien format (v1) : garde pour migrer les PIN existants.
  static String legacyHash(String text, String salt) {
    List<int> bytes = utf8.encode('$salt$text');
    for (var i = 0; i < 10000; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return base64Encode(bytes);
  }

  /// PBKDF2-HMAC-SHA256, sortie de 32 octets.
  static List<int> pbkdf2Bytes(String text, String salt, int rounds) {
    final hmac = Hmac(sha256, utf8.encode(text));
    final saltBytes = utf8.encode(salt);
    final block = Uint8List(saltBytes.length + 4);
    block.setRange(0, saltBytes.length, saltBytes);
    block[saltBytes.length + 3] = 1;
    var u = hmac.convert(block).bytes;
    final result = List<int>.from(u);
    for (var i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }

  static String hash(String text, String salt, String version) {
    if (version == currentVersion) {
      return base64Encode(pbkdf2Bytes(text, salt, iterations));
    }
    return legacyHash(text, salt);
  }

  /// Calcul dans un isolate pour ne pas figer l'ecran.
  static Future<String> hashAsync(
          String text, String salt, String version) =>
      compute(_hashTask, [text, salt, version]);

  static bool same(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

String _hashTask(List<String> a) => PinHasher.hash(a[0], a[1], a[2]);
