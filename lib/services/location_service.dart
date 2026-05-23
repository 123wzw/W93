import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationService {
  final List<LatLng> _trackPoints = [];
  final StreamController<List<LatLng>> _trackController =
      StreamController<List<LatLng>>.broadcast();
  final StreamController<bool> _locationEnabledController =
      StreamController<bool>.broadcast();

  StreamSubscription<Position>? _subscription;
  Stream<List<LatLng>> get trackStream => _trackController.stream;
  Stream<bool> get locationEnabledStream => _locationEnabledController.stream;
  List<LatLng> get trackPoints => List.unmodifiable(_trackPoints);
  LatLng? get currentPoint =>
      _trackPoints.isEmpty ? null : _trackPoints.last;

  double get distanceMeters {
    double total = 0;
    for (int i = 1; i < _trackPoints.length; i++) {
      total += Geolocator.distanceBetween(
        _trackPoints[i - 1].latitude,
        _trackPoints[i - 1].longitude,
        _trackPoints[i].latitude,
        _trackPoints[i].longitude,
      );
    }
    return total;
  }

  Future<bool> ensurePermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _locationEnabledController.add(false);
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    
    if (permission == LocationPermission.deniedForever) {
      _locationEnabledController.add(false);
      return false;
    }

    if (permission == LocationPermission.whileInUse) {
      permission = await Geolocator.requestPermission();
    }

    final hasPermission = permission == LocationPermission.always;
    _locationEnabledController.add(hasPermission);
    return hasPermission;
  }

  Future start() async {
    if (_subscription != null) return;
    
    _trackPoints.clear();
    
    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 5,
      timeLimit: const Duration(hours: 12),
    );

    _subscription = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((Position position) {
      _trackPoints.add(LatLng(position.latitude, position.longitude));
      _trackController.add(List.unmodifiable(_trackPoints));
    }, onError: (error) {
      _locationEnabledController.add(false);
    });
  }

  Future stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  void dispose() {
    stop();
    _trackController.close();
    _locationEnabledController.close();
  }
}
