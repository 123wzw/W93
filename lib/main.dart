import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'pages/scan_page.dart';
import 'pages/heart_rate_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '心率带 + GPS 轨迹',
      theme: ThemeData(primarySwatch: Colors.red),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('心率运动')),
      body: Center(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.bluetooth_searching),
          label: const Text('扫描并连接心率带'),
          onPressed: () async {
            final device = await Navigator.of(context).push<BluetoothDevice>(
              MaterialPageRoute(builder: (_) => const ScanPage()),
            );
            if (device != null && mounted) {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => HeartRatePage(device: device),
              ));
            }
          },
        ),
      ),
    );
  }
}
