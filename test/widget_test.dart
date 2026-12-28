import 'package:flutter_test/flutter_test.dart';
import 'package:matematikavcisi/config.dart';
import 'package:matematikavcisi/native_services.dart';

void main() {
  test('sürüm karşılaştırma', () {
    expect(isNewerVersion('1.1.0', '1.0.5'), isTrue);
    expect(isNewerVersion('1.10', '1.9.2'), isTrue);
    expect(isNewerVersion('1.1', '1.1.0'), isFalse);
    expect(isNewerVersion('1.0.5', '1.1.0'), isFalse);
  });

  test('iki mağazada da yedi konu var', () {
    const topics = {'dort', 'tam', 'kesir', 'ondalik', 'us', 'kok', 'mix'};
    expect(AppConfig.androidLeaderboards.keys.toSet(), topics);
    expect(AppConfig.iosLeaderboards.keys.toSet(), topics);
  });
}
