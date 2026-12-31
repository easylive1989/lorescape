import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (tokens, brightness) in [
    (LorescapeTokens.light, Brightness.light),
    (LorescapeTokens.dark, Brightness.dark),
  ]) {
    test('given the ${brightness.name} tokens, when the theme is built, '
        'then its colours and extension follow them', () {
      final theme = buildLorescapeTheme(tokens: tokens, brightness: brightness);
      expect(theme.brightness, brightness);
      expect(theme.scaffoldBackgroundColor, tokens.paper);
      expect(theme.colorScheme.primary, tokens.clay);
      expect(theme.colorScheme.onPrimary, tokens.onClay);
      expect(theme.extension<LorescapeTokens>(), same(tokens));
    });
  }
}
