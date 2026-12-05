import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/noor_auth_service.dart';

void main() {
  group('normalizeNoorPhoneNumber', () {
    test('converts Bangladeshi local mobile numbers to E.164 by default', () {
      expect(normalizeNoorPhoneNumber('01712345678'), '+8801712345678');
      expect(normalizeNoorPhoneNumber(' 01812345678 '), '+8801812345678');
    });

    test('uses the selected country for local national numbers', () {
      expect(
        normalizeNoorPhoneNumber('020 7946 0018', countryCode: 'GB'),
        '+442079460018',
      );
      expect(
        normalizeNoorPhoneNumber('2025550119', countryCode: 'US'),
        '+12025550119',
      );
    });

    test('accepts a full international E.164 number', () {
      expect(
        normalizeNoorPhoneNumber('+14155552671', countryCode: 'BD'),
        '+14155552671',
      );
    });

    test('rejects malformed, incomplete, or unassigned country numbers', () {
      expect(() => normalizeNoorPhoneNumber('017123'), throwsFormatException);
      expect(
        () => normalizeNoorPhoneNumber('abc', countryCode: 'GB'),
        throwsFormatException,
      );
      expect(() => normalizeNoorPhoneNumber(''), throwsFormatException);
      expect(
        () => normalizeNoorPhoneNumber('12345', countryCode: 'US'),
        throwsFormatException,
      );
    });
  });
}
