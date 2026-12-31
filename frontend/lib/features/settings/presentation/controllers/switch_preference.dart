import 'package:context_app/features/analytics/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 存在手機上的開關。
class SwitchPreference extends Notifier<bool> {
  SwitchPreference(this._key, {required this.initial});

  final String _key;

  /// 使用者還沒動過時的值。
  final bool initial;

  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).valueOrNull?.getBool(_key) ??
      initial;

  Future<void> set(bool value) async {
    state = value;
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_key, value);
  }
}
