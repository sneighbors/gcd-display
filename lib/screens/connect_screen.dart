import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../ble/ble_manager.dart';

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestAndScan());
  }

  Future<void> _requestAndScan() async {
    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    final denied = statuses.values.any(
        (s) => s == PermissionStatus.denied || s == PermissionStatus.permanentlyDenied);
    if (denied && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bluetooth permission required')),
      );
      return;
    }
    if (mounted) {
      await context.read<BleManager>().startScan();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ble = context.watch<BleManager>();
    final busy        = ble.scanning || ble.connecting;
    final hasSaved    = ble.pairedMac != null;
    final hasDevices  = ble.foundDevices.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF00C8FF), width: 3),
                color: const Color(0xFF161B22),
              ),
              child: const Icon(Icons.directions_car,
                  color: Color(0xFF00C8FF), size: 60),
            ),
            const SizedBox(height: 32),
            const Text('Golf Cart Display',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2)),
            const SizedBox(height: 8),
            if (hasSaved)
              Text(ble.pairedMac!,
                  style: const TextStyle(color: Colors.white38, fontSize: 14)),
            const SizedBox(height: 48),

            // ── Busy: scanning or connecting ──────────────────────────────
            if (busy) ...[
              const CircularProgressIndicator(color: Color(0xFF00C8FF)),
              const SizedBox(height: 20),
              Text(ble.statusMsg,
                  style: const TextStyle(color: Colors.white54, fontSize: 16)),

            // ── No saved MAC + devices found → let user pick ──────────────
            ] else if (!hasSaved && hasDevices) ...[
              const Text('Select your cart:',
                  style: TextStyle(color: Colors.white54, fontSize: 16)),
              const SizedBox(height: 16),
              ...ble.foundDevices.map((device) => _DeviceTile(
                    device: device,
                    onTap: () => ble.connectToDevice(device),
                  )),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _requestAndScan,
                child: const Text('Scan again',
                    style: TextStyle(color: Color(0xFF00C8FF))),
              ),

            // ── Idle / not found → show retry button ──────────────────────
            ] else ...[
              Text(ble.statusMsg,
                  style: TextStyle(
                      color: ble.statusMsg.contains('found') ||
                              ble.statusMsg.contains('failed')
                          ? Colors.redAccent
                          : Colors.white54,
                      fontSize: 16)),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _requestAndScan,
                icon: const Icon(Icons.bluetooth_searching),
                label: const Text('Scan for GCD'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00C8FF),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  textStyle: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],

            // ── Forget saved cart ─────────────────────────────────────────
            if (hasSaved) ...[
              const SizedBox(height: 32),
              TextButton(
                onPressed: () async {
                  await ble.forgetPairedDevice();
                  if (mounted) _requestAndScan();
                },
                child: const Text('Forget this cart',
                    style: TextStyle(color: Colors.white24, fontSize: 12)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final BluetoothDevice device;
  final VoidCallback    onTap;
  const _DeviceTile({required this.device, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 32),
      decoration: BoxDecoration(
        border: Border.all(
            color: const Color(0xFF00C8FF).withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF161B22),
      ),
      child: ListTile(
        leading: const Icon(Icons.bluetooth, color: Color(0xFF00C8FF)),
        title: Text(device.advName,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text(device.remoteId.str,
            style: const TextStyle(color: Colors.white38, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, color: Colors.white38),
        onTap: onTap,
      ),
    );
  }
}
