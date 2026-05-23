import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import '../services/ble_scanner.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final BleScanner _scanner = BleScanner();
  final List<ScanResult> _devices = [];

  @override
  void initState() {
    super.initState();
    _scanner.scanResults.listen((results) {
      setState(() {
        for (final r in results) {
          if (!_devices.any((d) => d.device.id == r.device.id)) {
            _devices.add(r);
          }
        }
      });
    });
    _scanner.start();
  }

  @override
  void dispose() {
    _scanner.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('扫描心率带'),
        actions: [
          StreamBuilder<bool>(
            stream: _scanner.isScanning,
            builder: (_, snapshot) {
              final scanning = snapshot.data ?? false;
              return IconButton(
                icon: Icon(scanning ? Icons.stop : Icons.refresh),
                onPressed: () {
                  if (scanning) {
                    _scanner.stop();
                  } else {
                    setState(() => _devices.clear());
                    _scanner.start();
                  }
                },
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<BluetoothAdapterState>(
        stream: _scanner.adapterState,
        builder: (_, snapshot) {
          final state = snapshot.data;
          if (state != BluetoothAdapterState.on) {
            return const Center(child: Text('请打开蓝牙'));
          }
          if (_devices.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView.builder(
            itemCount: _devices.length,
            itemBuilder: (_, i) {
              final d = _devices[i];
              return ListTile(
                title: Text(d.device.name.isEmpty ? '未知设备' : d.device.name),
                subtitle: Text(d.device.id.toString()),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pop(d.device),
              );
            },
          );
        },
      ),
    );
  }
}
