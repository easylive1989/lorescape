import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:context_app/features/analytics/providers.dart';
import 'package:context_app/features/settings/data/local_settings_preferences_repository.dart';
import 'package:context_app/features/settings/domain/models/language.dart';
import 'package:context_app/features/settings/domain/repositories/settings_preferences_repository.dart';
import 'package:context_app/features/settings/presentation/controllers/switch_preference.dart';
import 'package:context_app/features/settings/presentation/controllers/language_provider.dart';

// ============================================================================
// Repositories
// ============================================================================

/// Persistence for settings (theme mode, etc). Override in tests with a
/// fake to keep them off SharedPreferences.
final settingsPreferencesRepositoryProvider =
    Provider<SettingsPreferencesRepository>((ref) {
      return LocalSettingsPreferencesRepository();
    });

// ============================================================================
// App Info Providers
// ============================================================================

/// Provider for app information (version, build number, etc.)
final appInfoProvider = FutureProvider<PackageInfo>((ref) async {
  return PackageInfo.fromPlatform();
});

/// Provider for formatted app version string
final appVersionStringProvider = FutureProvider<String>((ref) async {
  final packageInfo = await ref.watch(appInfoProvider.future);
  return 'Lorescape ${packageInfo.version} (${packageInfo.buildNumber})';
});

// ============================================================================
// Language Providers
// ============================================================================

/// 當前語言 Provider
final currentLanguageProvider = NotifierProvider<LanguageNotifier, Language>(
  LanguageNotifier.new,
);

// ============================================================================
// Preferences
// ============================================================================

/// 只用 Wi-Fi 傳照片。預設開著：出國時行動網路很貴。
final wifiOnlyUploadProvider = NotifierProvider<SwitchPreference, bool>(
  () => SwitchPreference('photos_wifi_only', initial: true),
);

/// 每晚提醒看今天拍的照片。
final photoReminderEnabledProvider = NotifierProvider<SwitchPreference, bool>(
  () => SwitchPreference('photo_reminder', initial: false),
);

/// 有沒有自己選過語言；沒有就是跟著手機。鍵名是 easy_localization 存的那個。
final followsSystemLanguageProvider = Provider.autoDispose<bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider).valueOrNull;
  return prefs?.getString('locale') == null;
});
