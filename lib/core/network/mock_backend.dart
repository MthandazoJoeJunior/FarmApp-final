import '../../features/growth/data/growth_vision_service.dart';
import '../../features/health/data/health_service.dart';
import '../../features/health/data/mock_health_backend.dart';
import 'api_client.dart';

/// Canned answers for every Easy Farm backend endpoint the app calls, used
/// while `USE_MOCKS` is on (the default until Prompt 8 builds the backend).
MockResponses buildMockBackend() => MockResponses()
  ..register('POST', growthVisionPath, mockGrowthVision)
  ..register('POST', healthVisionPath, mockHealthVision)
  ..register('POST', healthFeedbackPath, mockOk)
  ..register('POST', healthUnmappedPath, mockOk);
