import 'package:flutter_test/flutter_test.dart';
import 'package:w_calc/app/update_check.dart';

void main() {
  group('compareVersions', () {
    test('numeric parts', () {
      expect(compareVersions('0.14.0-beta', '0.13.2-beta'), greaterThan(0));
      expect(compareVersions('0.13.10', '0.13.9'), greaterThan(0));
      expect(compareVersions('1.0.0', '1.0.0'), 0);
      expect(compareVersions('0.9.0', '1.0.0'), lessThan(0));
    });
    test('a release is newer than its pre-release', () {
      expect(compareVersions('1.0.0', '1.0.0-beta'), greaterThan(0));
      expect(compareVersions('1.0.0-beta', '1.0.0-alpha'), greaterThan(0));
    });
    test('unparsable versions never count as newer', () {
      expect(compareVersions('development build', '0.1.0'), lessThan(0));
      expect(compareVersions('0.1.0', 'development build'), 0);
    });
  });

  group('UpdateCheck', () {
    test('available only when the published version is newer', () {
      final u = UpdateCheck(current: '0.13.2-beta');
      expect(u.available, isFalse);
      u.debugSetLatest('0.13.2-beta');
      expect(u.available, isFalse);
      u.debugSetLatest('0.14.0-beta');
      expect(u.available, isTrue);
    });
    test('development builds never show an update', () {
      final u = UpdateCheck(current: 'development build')
        ..debugSetLatest('9.9.9');
      expect(u.available, isFalse);
    });
    test('parses version.json', () {
      expect(parseLatest('{"version":"0.14.0-beta"}'), '0.14.0-beta');
      expect(parseLatest('nonsense'), isNull);
      expect(parseLatest('{"version":3}'), isNull);
    });
  });
}
