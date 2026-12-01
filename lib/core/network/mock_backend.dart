import '../../features/growth/data/growth_vision_service.dart';
import 'api_client.dart';

/// Canned answers for every Easy Farm backend endpoint the app calls, used
/// while `USE_MOCKS` is on (the default until Prompt 8 builds the backend).
MockResponses buildMockBackend() => MockResponses()..register('POST', growthVisionPath, mockGrowthVision);
