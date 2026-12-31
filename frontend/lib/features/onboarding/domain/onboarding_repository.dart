import 'package:context_app/features/onboarding/domain/models/onboarding_state.dart';

/// Persists onboarding progress so first-time flows only run once.
abstract class OnboardingRepository {
  Future<OnboardingState> load();

  Future<void> markWelcomeDone();
}
