import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/noor_auth_service.dart';

void main() {
  group('normalizeNoorPhoneNumber', () {
    test('converts common Bangladeshi local mobile numbers to E.164', () {
      expect(normalizeNoorPhoneNumber('01712345678'), '+8801712345678');
      expect(normalizeNoorPhoneNumber(' 01812345678 '), '+8801812345678');
      expect(normalizeNoorPhoneNumber('8801912345678'), '+8801912345678');
    });

    test('accepts international E.164 numbers', () {
      expect(normalizeNoorPhoneNumber('+14155552671'), '+14155552671');
    });

    test('rejects malformed or incomplete numbers', () {
      expect(() => normalizeNoorPhoneNumber('017123'), throwsFormatException);
      expect(() => normalizeNoorPhoneNumber('abc'), throwsFormatException);
      expect(() => normalizeNoorPhoneNumber(''), throwsFormatException);
    });
  });
}
