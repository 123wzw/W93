import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class FirebaseUploadService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<String> startSession({
    required String deviceId,
    required String deviceName,
  }) async {
    final ref = _db.collection('workout_sessions').doc();
    await ref.set({
      'deviceId': deviceId,
      'deviceName': deviceName,
      'startTime': FieldValue.serverTimestamp(),
      'status': 'running',
    });
    return ref.id;
  }

  Future finishSession(String sessionId) async {
    await _db.collection('workout_sessions').doc(sessionId).update({
      'endTime': FieldValue.serverTimestamp(),
      'status': 'finished',
    });
  }

  Future addPoint({
    required String sessionId,
    required int bpm,
    required LatLng position,
  }) async {
    await _db
        .collection('workout_sessions')
        .doc(sessionId)
        .collection('points')
        .add({
      'timestamp': FieldValue.serverTimestamp(),
      'bpm': bpm,
      'latitude': position.latitude,
      'longitude': position.longitude,
    });
  }
}
