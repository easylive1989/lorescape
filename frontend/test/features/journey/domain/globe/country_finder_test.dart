import 'dart:io';

import 'package:context_app/features/journey/domain/globe/country_finder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final finder = CountryFinder.parse(
    File(CountryFinder.assetPath).readAsStringSync(),
  );

  for (final (name, latitude, longitude, code) in [
    ('Taipei', 25.03, 121.56, 'TWN'),
    ('Kyoto', 35.01, 135.77, 'JPN'),
    ('Maseru, inside South Africa', -29.4, 27.6, 'LSO'),
    ('Pretoria', -25.75, 28.19, 'ZAF'),
    ('Lisbon by the sea', 38.70, -9.17, 'PRT'),
  ]) {
    test('given $name, when its country is looked up, then it is $code', () {
      expect(finder.find(latitude, longitude), code);
    });
  }

  test('given the open sea, when its country is looked up, '
      'then there is none', () {
    expect(finder.find(0, -30), isNull);
  });
}
