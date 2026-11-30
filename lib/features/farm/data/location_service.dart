import 'package:geolocator/geolocator.dart';

enum LocationFailure { serviceOff, denied, deniedForever, error }

class LocationOutcome {
  const LocationOutcome.success(double this.latitude, double this.longitude) : failure = null;
  const LocationOutcome.failed(LocationFailure this.failure)
      : latitude = null,
        longitude = null;

  final double? latitude;
  final double? longitude;
  final LocationFailure? failure;

  bool get ok => failure == null;
}

/// Phone location. The app explains why before asking (see FarmScreen).
abstract class LocationService {
  Future<LocationOutcome> current();
}

/// Uses coarse accuracy: enough for weather and the natural region, and kinder to battery and privacy.
class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationOutcome> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationOutcome.failed(LocationFailure.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationOutcome.failed(LocationFailure.deniedForever);
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.unableToDetermine) {
        return const LocationOutcome.failed(LocationFailure.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 30)),
      );
      return LocationOutcome.success(p.latitude, p.longitude);
    } catch (_) {
      return const LocationOutcome.failed(LocationFailure.error);
    }
  }
}
