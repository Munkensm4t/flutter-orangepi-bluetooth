import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:typed_data';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bluetooth Orange Pi',
      home: BluetoothOrangePiPage(),
    );
  }
}

class BluetoothOrangePiPage extends StatefulWidget {
  @override
  State<BluetoothOrangePiPage> createState() => _BluetoothOrangePiPageState();
}

class _BluetoothOrangePiPageState extends State<BluetoothOrangePiPage> {
  BluetoothConnection? _connection;
  bool _connected = false;
  bool _isConnecting = false;

  final String targetMacAddress = "D9:5C:D0:F1:4A:9C"; // Ganti MAC Orange Pi kamu

  Future<void> _enableBluetoothAndConnect() async {
    // 1. Minta izin
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.location.request();

    // 2. Nyalakan Bluetooth kalau belum aktif
    final btState = await FlutterBluetoothSerial.instance.state;
    if (btState != BluetoothState.STATE_ON) {
      bool? turnedOn = await FlutterBluetoothSerial.instance.requestEnable();
      if (turnedOn != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bluetooth tidak diaktifkan")),
        );
        return;
      }
    }

    // 3. Koneksi ke Orange Pi
    setState(() {
      _isConnecting = true;
    });

    try {
      _connection = await BluetoothConnection.toAddress(targetMacAddress);
      print('Terhubung ke Orange Pi');
      setState(() {
        _connected = true;
        _isConnecting = false;
      });

      _connection!.input!.listen((Uint8List data) {
        print('Data masuk: ${String.fromCharCodes(data)}');
      }).onDone(() {
        print('Koneksi terputus');
        setState(() {
          _connected = false;
        });
      });
    } catch (e) {
      print('Gagal terhubung: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal terhubung: $e")),
      );
      setState(() {
        _isConnecting = false;
      });
    }
  }

  void _sendMessage(String message) {
    if (_connection != null && _connection!.isConnected) {
      _connection!.output.add(Uint8List.fromList(message.codeUnits));
      _connection!.output.allSent;
    }
  }

  @override
  void dispose() {
    _connection?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Orange Pi Bluetooth")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _isConnecting
                ? const CircularProgressIndicator()
                : ElevatedButton(
              onPressed: _enableBluetoothAndConnect,
              child: const Text("Nyalakan Bluetooth & Hubungkan"),
            ),
            const SizedBox(height: 20),
            if (_connected)
              ElevatedButton(
                onPressed: () => _sendMessage("Hello Orange Pi\n"),
                child: const Text("Kirim Pesan"),
              ),
            if (_connected)
              const Text(
                "Status: Terhubung",
                style: TextStyle(color: Colors.green),
              ),
            if (!_connected && !_isConnecting)
              const Text(
                "Status: Tidak Terhubung",
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
      ),
    );
  }
}
