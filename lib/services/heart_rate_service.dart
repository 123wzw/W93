import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../utils/heart_rate_parser.dart';

class HeartRateService {
  static const Guid serviceUuid = Guid('0000180D-0000-1000-8000-00805F9B34FB');
  static const Guid characteristicUuid = Guid('00002A37-0000-1000-8000-00805F9B34FB');

  BluetoothDevice? _device;
  BluetoothCharacteristic? _characteristic;
  StreamSubscription? _deviceStateSubscription;
  StreamSubscription? _characteristicSubscription;
  bool _autoReconnectEnabled = false;
  bool _isConnecting = false;
  int _reconnectAttempts = 0;
  static const int maxReconnectAttempts = 5;

  final StreamController<int> _bpmController = StreamController<int>.broadcast();
  final StreamController<bool> _connectionStateController = StreamController<bool>.broadcast();
  
  Stream<int> get bpmStream => _bpmController.stream;
  Stream<bool> get connectionStateStream => _connectionStateController.stream;

  bool get isConnected => _device != null && _device!.isConnected;

  Future connect(BluetoothDevice device, {bool autoReconnect = true}) async {
    if (_isConnecting) return;
    _isConnecting = true;
    _autoReconnectEnabled = autoReconnect;
    _reconnectAttempts = 0;
    _device = device;

    try {
      await _device!.connect(
        autoConnect: autoReconnect,
        timeout: const Duration(seconds: 15),
      );
      _connectionStateController.add(true);
      await _discoverAndSubscribe();
      _listenToDeviceState();
    } catch (e) {
      _connectionStateController.add(false);
      if (_autoReconnectEnabled) {
        _scheduleReconnect();
      }
      rethrow;
    } finally {
      _isConnecting = false;
    }
  }

  Future _discoverAndSubscribe() async {
    if (_device == null) return;
    
    final services = await _device!.discoverServices();
    for (final service in services) {
      if (service.uuid == serviceUuid) {
        for (final characteristic in service.characteristics) {
          if (characteristic.uuid == characteristicUuid) {
            _characteristic = characteristic;
            await _characteristic!.setNotifyValue(true);
            _subscribeToCharacteristic();
            return;
          }
        }
      }
    }
    throw Exception('未找到心率特征值');
  }

  void _subscribeToCharacteristic() {
    _characteristicSubscription?.cancel();
    _characteristicSubscription = _characteristic?.value.listen((data) {
      _reconnectAttempts = 0;
      final bpm = HeartRateParser.parse(data);
      if (bpm > 0) {
        _bpmController.add(bpm);
      }
    }, onError: (error) {
      if (_autoReconnectEnabled) {
        _scheduleReconnect();
      }
    }, onDone: () {
      if (_autoReconnectEnabled && isConnected) {
        _scheduleReconnect();
      }
    });
  }

  void _listenToDeviceState() {
    _deviceStateSubscription?.cancel();
    _deviceStateSubscription = _device?.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected) {
        _connectionStateController.add(false);
        if (_autoReconnectEnabled) {
          _scheduleReconnect();
        }
      } else if (state == BluetoothConnectionState.connected) {
        _connectionStateController.add(true);
      }
    });
  }

  void _scheduleReconnect() async {
    if (_reconnectAttempts >= maxReconnectAttempts) {
      _bpmController.addError(Exception('已达到最大重连次数'));
      return;
    }
    
    _reconnectAttempts++;
    final delay = Duration(seconds: (2 * _reconnectAttempts).clamp(2, 30));
    
    await Future.delayed(delay);
    
    if (_device != null && !_isConnecting) {
      try {
        await connect(_device!, autoReconnect: _autoReconnectEnabled);
      } catch (_) {
        if (_autoReconnectEnabled) {
          _scheduleReconnect();
        }
      }
    }
  }

  Future disconnect() async {
    _autoReconnectEnabled = false;
    _characteristicSubscription?.cancel();
    _deviceStateSubscription?.cancel();
    
    if (_device != null) {
      try {
        await _device!.disconnect();
      } catch (_) {}
    }
    
    _characteristic = null;
    _device = null;
    _connectionStateController.add(false);
  }

  void dispose() {
    disconnect();
    _bpmController.close();
    _connectionStateController.close();
  }
}
