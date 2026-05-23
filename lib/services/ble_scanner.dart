import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleScanner {
  final List<ScanResult> devices = [];
  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;
  Stream<BluetoothAdapterState> get adapterState => FlutterBluePlus.adapterState;

  Future start() async {
    devices.clear();
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
  }

  Future stop() async {
    await FlutterBluePlus.stopScan();
  }
}
