import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, t) in [
    ('light', LorescapeTokens.light),
    ('dark', LorescapeTokens.dark),
  ]) {
    test('given the $name tokens, when text sits on its surface, '
        'then every pair keeps a 4.5:1 contrast', () {
      final pairs = <String, (Color, Color)>{
        for (final (bgName, bg) in [
          ('paper', t.paper),
          ('paperRaised', t.paperRaised),
          ('paperSunk', t.paperSunk),
        ]) ...{
          'ink/$bgName': (t.ink, bg),
          'ink2/$bgName': (t.ink2, bg),
          'ink3/$bgName': (t.ink3, bg),
          'clay/$bgName': (t.clay, bg),
        },
        'onClay/clay': (t.onClay, t.clay),
        'clay/claySoft': (t.clay, t.claySoft),
        'ink/claySoft': (t.ink, t.claySoft),
        'onRecord/record': (t.onRecord, t.record),
        'onDark/inkBg': (t.onDark, t.inkBg),
        'onDark2/inkBg': (t.onDark2, t.inkBg),
        'accentOnDark/inkBg': (t.accentOnDark, t.inkBg),
        'onAccentOnDark/accentOnDark': (t.onAccentOnDark, t.accentOnDark),
      };
      final tooLow = {
        for (final MapEntry(:key, :value) in pairs.entries)
          if (_contrast(value.$1, value.$2) < 4.5)
            key: _contrast(value.$1, value.$2),
      };
      expect(tooLow, isEmpty);
    });
  }

  test('given both token sets, when lerping, '
      'then t=0 and t=1 land on the two ends', () {
    const light = LorescapeTokens.light;
    const dark = LorescapeTokens.dark;
    expect(light.lerp(dark, 0).clay, light.clay);
    expect(light.lerp(dark, 1).clay, dark.clay);
    expect(light.lerp(dark, 1).record, dark.record);
  });
}
