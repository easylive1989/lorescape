import 'dart:async';

import 'package:context_app/features/explore/domain/errors/location_error.dart';
import 'package:context_app/features/explore/domain/models/place_location.dart';
import 'package:context_app/features/explore/domain/services/location_service.dart';
import 'package:geolocator/geolocator.dart';

class GeolocatorService implements LocationService {
  static const Duration _timeLimit = Duration(seconds: 15);

  /// 太舊的位置不能用：會把現在這一站記到之前待過的地方。
  static const Duration _lastKnownMaxAge = Duration(minutes: 5);

  @override
  Future<PlaceLocation> getCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationError.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw LocationError.permissionDenied;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw LocationError.permissionDeniedForever;
    }

    final position = await _currentPosition();
    return PlaceLocation(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  /// 室內或山谷裡可能一直定位不到，等不到就用最後一次知道的位置。
  Future<Position> _currentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: _timeLimit),
      );
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null ||
          DateTime.now().difference(last.timestamp) > _lastKnownMaxAge) {
        rethrow;
      }
      return last;
    }
  }

  @override
  Future<bool> requestPermission() async {
    final permission = await Geolocator.requestPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}
