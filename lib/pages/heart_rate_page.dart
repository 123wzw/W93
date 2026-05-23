import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/heart_rate_service.dart';
import '../services/location_service.dart';
import '../services/firebase_upload_service.dart';

class HeartRatePage extends StatefulWidget {
  final BluetoothDevice device;
  const HeartRatePage({super.key, required this.device});

  @override
  State<HeartRatePage> createState() => _HeartRatePageState();
}

class _HeartRatePageState extends State<HeartRatePage>
    with WidgetsBindingObserver {
  final HeartRateService _hrService = HeartRateService();
  final LocationService _location = LocationService();
  final FirebaseUploadService _uploader = FirebaseUploadService();

  GoogleMapController? _mapController;
  int _bpm = 0;
  String? _sessionId;
  bool _tracking = false;
  bool _isConnected = false;
  bool _isBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    _hrService.bpmStream.listen((v) => setState(() => _bpm = v));
    _hrService.connectionStateStream.listen((connected) {
      setState(() => _isConnected = connected);
    });
    
    _location.trackStream.listen((_) {
      if (mounted) setState(() {});
      _tryUpload();
    });
    
    _connect();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _isBackground = state == AppLifecycleState.paused;
    
    if (state == AppLifecycleState.resumed && !_isConnected && _tracking) {
      _connect();
    }
  }

  Future _connect() async {
    try {
      await _hrService.connect(widget.device, autoReconnect: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已连接心率带')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('连接失败：$e')),
        );
      }
    }
  }

  Future _startTracking() async {
    final ok = await _location.ensurePermission();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未获得后台定位权限')),
        );
      }
      return;
    }
    
    _sessionId = await _uploader.startSession(
      deviceId: widget.device.id.toString(),
      deviceName: widget.device.name,
    );
    
    await _location.start();
    if (mounted) {
      setState(() => _tracking = true);
    }
  }

  Future _stopTracking() async {
    await _location.stop();
    if (_sessionId != null) {
      await _uploader.finishSession(_sessionId!);
      _sessionId = null;
    }
    if (mounted) {
      setState(() => _tracking = false);
    }
  }

  Future _tryUpload() async {
    if (!_tracking || _sessionId == null) return;
    final point = _location.currentPoint;
    if (point == null || _bpm <= 0) return;
    
    try {
      await _uploader.addPoint(
        sessionId: _sessionId!,
        bpm: _bpm,
        position: point,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final current = _location.currentPoint;
    final initialCamera = current == null
        ? const CameraPosition(target: LatLng(39.9, 116.4), zoom: 14)
        : CameraPosition(target: current, zoom: 17);

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.device.name} - BPM'),
        actions: [
          IconButton(
            icon: Icon(_tracking ? Icons.stop : Icons.play_arrow),
            onPressed: _tracking ? _stopTracking : _startTracking,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            color: _isConnected ? Colors.redAccent : Colors.grey,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Row(
                      children: [
                        const Text('BPM', style: TextStyle(color: Colors.white)),
                        const SizedBox(width: 8),
                        _isConnected 
                            ? const Icon(Icons.bluetooth_connected, color: Colors.green)
                            : const Icon(Icons.bluetooth_disabled, color: Colors.red),
                      ],
                    ),
                    Text(
                      '$_bpm',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text('距离(米)', style: TextStyle(color: Colors.white)),
                    Text(
                      _location.distanceMeters.toStringAsFixed(0),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_isBackground && _tracking)
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.orange,
              child: const Center(
                child: Text('应用在后台运行中...', style: TextStyle(color: Colors.white)),
              ),
            ),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: initialCamera,
              myLocationEnabled: true,
              onMapCreated: (c) => _mapController = c,
              polylines: {
                Polyline(
                  polylineId: const PolylineId('track'),
                  color: Colors.red,
                  width: 6,
                  points: _location.trackPoints,
                ),
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTracking();
    _hrService.dispose();
    _location.dispose();
    super.dispose();
  }
}
