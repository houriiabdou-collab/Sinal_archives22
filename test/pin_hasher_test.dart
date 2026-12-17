import 'package:flutter_test/flutter_test.dart';
import 'package:sinal_archives/security/pin_hasher.dart';

String hex(List<int> b) =>
    b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('PBKDF2-HMAC-SHA256 : 1 iteration', () {
    expect(hex(PinHasher.pbkdf2Bytes('password', 'salt', 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
  });

  test('PBKDF2-HMAC-SHA256 : 4096 iterations', () {
    expect(hex(PinHasher.pbkdf2Bytes('password', 'salt', 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
  });

  test('same compare deux textes', () {
    expect(PinHasher.same('abc', 'abc'), isTrue);
    expect(PinHasher.same('abc', 'abd'), isFalse);
    expect(PinHasher.same('abc', 'ab'), isFalse);
  });

  test('randomDigits donne seulement des chiffres', () {
    final s = PinHasher.randomDigits(16);
    expect(s.length, 16);
    expect(RegExp(r'^[0-9]+$').hasMatch(s), isTrue);
  });

  test('ancien et nouveau format sont differents', () {
    final a = PinHasher.hash('1234', '99', PinHasher.legacyVersion);
    final b = PinHasher.hash('1234', '99', PinHasher.currentVersion);
    expect(a == b, isFalse);
  });
}
