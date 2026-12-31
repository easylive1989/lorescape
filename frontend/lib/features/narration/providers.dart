import 'package:context_app/app/config/api_config.dart';
import 'package:context_app/features/explore/domain/models/place.dart';
import 'package:context_app/features/journey/providers.dart';
import 'package:context_app/features/narration/data/narration_api_client.dart';
import 'package:context_app/features/narration/data/narration_api_service.dart';
import 'package:context_app/features/narration/data/story_hook_api_service.dart';
import 'package:context_app/features/narration/data/tts_service.dart'
    as tts_impl;
import 'package:context_app/features/narration/domain/services/narration_service.dart';
import 'package:context_app/features/narration/domain/services/story_hook_service.dart';
import 'package:context_app/features/narration/domain/services/tts_service.dart';
import 'package:context_app/features/narration/domain/use_cases/create_narration_use_case.dart';
import 'package:context_app/features/narration/presentation/controllers/narration_generation_controller.dart';
import 'package:context_app/features/narration/presentation/controllers/narration_state.dart';
import 'package:context_app/features/narration/presentation/controllers/player_controller.dart';
import 'package:context_app/features/narration/presentation/controllers/story_hook_controller.dart';
import 'package:context_app/features/settings/domain/models/language.dart';
import 'package:context_app/features/subscription/providers.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Feature 公開介面：narration player 狀態型別供 analytics observer 使用。
export 'presentation/controllers/narration_state.dart';

/// 共享的 narration HTTP client。讀取 BACKEND_BASE_URL 設定。
///
/// 每次請求附上目前 Supabase session 的 access token，後端據此辨識使用者
/// （含匿名使用者）。尚未建立 session 時 token 為 null，header 會省略。
final narrationApiClientProvider = Provider<NarrationApiClient>((ref) {
  final config = ref.watch(apiConfigProvider);
  return NarrationApiClient(
    baseUrl: config.backendBaseUrl,
    accessToken: () async =>
        Supabase.instance.client.auth.currentSession?.accessToken,
  );
});

final narrationServiceProvider = Provider<NarrationService>((ref) {
  return NarrationApiService(ref.watch(narrationApiClientProvider));
});

/// 產生故事鉤子用的 service；不計入 narration 每日額度。
final storyHookServiceProvider = Provider<StoryHookService>((ref) {
  return StoryHookApiService(ref.watch(narrationApiClientProvider));
});

/// TtsService Provider — 提供 TTS 語音合成服務。
final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = tts_impl.FlutterTtsService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// StartNarrationUseCase Provider
final startNarrationUseCaseProvider = Provider<CreateNarrationUseCase>((ref) {
  final narrationService = ref.watch(narrationServiceProvider);
  return CreateNarrationUseCase(narrationService);
});

/// NarrationGenerationController Provider — 管理導覽生成的狀態。
final narrationGenerationControllerProvider =
    AutoDisposeNotifierProviderFamily<
      NarrationGenerationController,
      NarrationGenerationState,
      String
    >(NarrationGenerationController.new);

/// PlayerController Provider — 管理播放器狀態。
final playerControllerProvider =
    AutoDisposeNotifierProvider<PlayerController, NarrationState>(
      PlayerController.new,
    );

/// 故事鉤子 controller 的引數包裝。
///
/// `Place` 沒有實作值相等，因此這裡只比較 `placeId + languageCode`，
/// 讓同一景點 + 同一語言共用一個 controller 實例。
class StoryHookArgs {
  final Place place;
  final Language language;
  const StoryHookArgs({required this.place, required this.language});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StoryHookArgs &&
          other.place.id == place.id &&
          other.language.code == language.code;

  @override
  int get hashCode => Object.hash(place.id, language.code);
}

/// 故事鉤子 controller — 依景點與語言載入 2-3 個歷史故事鉤子。
///
/// 使用 family 讓不同景點互不影響；autoDispose 確保離開頁面釋放資源。
final storyHookControllerProvider =
    AutoDisposeNotifierProviderFamily<
      StoryHookController,
      StoryHookState,
      StoryHookArgs
    >(StoryHookController.new);

/// 今天還能不能免費聽一個新的故事；訂閱中不受限制，回傳 null。
///
/// 只是給使用者看的提示，真正的額度由 backend 把關。
final hasFreeStoryTodayProvider = Provider.autoDispose<bool?>((ref) {
  if (ref.watch(isPremiumProvider)) return null;
  final stories = ref.watch(myJourneyProvider).valueOrNull;
  if (stories == null) return null;
  final now = DateTime.now();
  return !stories.any((story) => DateUtils.isSameDay(story.createdAt, now));
});

/// 朗讀速度的倍數。這次開 App 期間記住，不另外存。
final playbackSpeedProvider = StateProvider<double>((ref) => 1);
