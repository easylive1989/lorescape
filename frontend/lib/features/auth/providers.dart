import 'package:context_app/app/config/api_config.dart';
import 'package:context_app/features/auth/data/supabase_auth_service.dart';
import 'package:context_app/features/auth/domain/models/auth_user.dart';
import 'package:context_app/features/auth/domain/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Feature 公開介面：登入面板給需要帳號的地方共用。
export 'presentation/sign_in_panel.dart';

/// Default auth service (Supabase + Google/Apple). Override in tests.
final authServiceProvider = Provider<AuthService>((ref) {
  return SupabaseAuthService(apiConfig: ref.watch(apiConfigProvider));
});

/// Stream of the currently authenticated user. Emits `null` when signed out.
final authStateProvider = StreamProvider<AuthUser?>((ref) {
  final service = ref.watch(authServiceProvider);
  // Seed with the current synchronous value so subscribers don't flicker
  // between loading and signed-in on hot restart.
  return service.authStateChanges().distinct();
});

/// Synchronous accessor for the current user, derived from [authStateProvider].
/// Falls back to [AuthService.currentUser] before the first stream event.
final currentUserProvider = Provider<AuthUser?>((ref) {
  final stream = ref.watch(authStateProvider);
  return stream.maybeWhen(
    data: (user) => user,
    orElse: () => ref.watch(authServiceProvider).currentUser,
  );
});

/// 登入過的正式帳號；沒登入或只有匿名身分時為 null。
final signedInUserProvider = Provider<AuthUser?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user == null || user.isAnonymous ? null : user;
});

/// Convenience flag exposing whether a user is signed in.
final isSignedInProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider) != null;
});
