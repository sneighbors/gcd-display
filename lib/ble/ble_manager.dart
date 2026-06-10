import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ble_protocol.dart';
import '../models/gcd_state.dart';

/// Manages the full BLE lifecycle: scan → connect → subscribe → send.
///
/// First-time use: scans for any device advertising a name that starts with
/// [bleDeviceNamePrefix] ("GCD-"), populates [foundDevices], and waits for the user to call
/// [connectToDevice]. The chosen device MAC is saved to SharedPreferences.
///
/// Subsequent launches: auto-connects to the saved MAC as soon as it is seen.
///
/// Call [forgetPairedDevice] to clear the saved MAC and re-enter first-time flow.
class BleManager extends ChangeNotifier {
  final GcdState _state;

  BleManager(this._state) {
    _loadPairedMac();
  }

  BluetoothDevice?           _device;
  BluetoothCharacteristic?   _rxChar;
  BluetoothCharacteristic?   _txChar;

  bool    _scanning    = false;
  bool    _connecting  = false;
  String  _statusMsg   = 'Disconnected';
  String? _pairedMac;
  List<BluetoothDevice> _foundDevices = [];

  bool   get scanning     => _scanning;
  bool   get connecting   => _connecting;
  String get statusMsg    => _statusMsg;
  bool   get isConnected  => _device != null && _state.connected;
  String? get pairedMac   => _pairedMac;
  List<BluetoothDevice> get foundDevices => List.unmodifiable(_foundDevices);

  StreamSubscription<List<ScanResult>>?        _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;

  // ── Paired-device persistence ───────────────────────────────────────────────

  Future<void> _loadPairedMac() async {
    final prefs = await SharedPreferences.getInstance();
    _pairedMac = prefs.getString('paired_mac');
    notifyListeners();
  }

  Future<void> _savePairedMac(String mac) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('paired_mac', mac);
    _pairedMac = mac;
  }

  Future<void> forgetPairedDevice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('paired_mac');
    _pairedMac = null;
    _foundDevices = [];
    _statusMsg = 'Disconnected';
    notifyListeners();
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<void> startScan() async {
    if (_scanning) return;
    _scanning     = true;
    _foundDevices = [];
    _statusMsg    = _pairedMac != null ? 'Scanning for $_pairedMac…' : 'Scanning for carts…';
    notifyListeners();

    await FlutterBluePlus.stopScan();
    _scanSub?.cancel();

    _scanSub = FlutterBluePlus.scanResults.listen((results) {
      final gcdResults = results.where(
          (r) => r.device.advName.startsWith(bleDeviceNamePrefix) ||
                 r.advertisementData.serviceUuids
                     .any((u) => u.toString().toLowerCase() == gcdServiceUuid));

      if (_pairedMac != null) {
        for (final r in gcdResults) {
          if (r.device.remoteId.str == _pairedMac && !_connecting && !isConnected) {
            _onDeviceFound(r.device);
            return;
          }
        }
      } else {
        final devices = gcdResults.map((r) => r.device).toList();
        if (devices.length != _foundDevices.length) {
          _foundDevices = devices;
          notifyListeners();
        }
      }
    });

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));

    await Future.delayed(const Duration(seconds: 16));
    if (!isConnected) {
      _scanning = false;
      if (_foundDevices.isNotEmpty) {
        _statusMsg = 'Select your cart below';
      } else {
        _statusMsg = 'Not found — tap to retry';
      }
      notifyListeners();
    }
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    await _savePairedMac(device.remoteId.str);
    _onDeviceFound(device);
  }

  Future<void> disconnect() async {
    await _device?.disconnect();
    _cleanup();
  }

  Future<void> sendCommand(int cmdType, [String payload = '{}']) async {
    if (_rxChar == null) return;
    final frame = buildFrame(cmdType, payload);
    await _rxChar!.write(frame, withoutResponse: true);
  }

  // ── Internal ───────────────────────────────────────────────────────────────

  void _onDeviceFound(BluetoothDevice device) async {
    if (_connecting || isConnected) return;
    _scanning   = false;
    _connecting = true;
    _statusMsg  = 'Connecting to ${device.advName}…';
    notifyListeners();

    await FlutterBluePlus.stopScan();
    _scanSub?.cancel();

    try {
      _device = device;
      await device.connect(timeout: const Duration(seconds: 10));

      _connSub = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _state.setConnected(false);
          _cleanup();
          notifyListeners();
        }
      });

      final services = await device.discoverServices();
      for (final svc in services) {
        if (svc.uuid.toString().toLowerCase() != gcdServiceUuid) continue;
        for (final char in svc.characteristics) {
          final uuid = char.uuid.toString().toLowerCase();
          if (uuid == gcdTxUuid) _txChar = char;
          if (uuid == gcdRxUuid) _rxChar = char;
        }
      }

      if (_txChar == null || _rxChar == null) {
        throw Exception('GCD characteristics not found');
      }

      await _txChar!.setNotifyValue(true);
      _txChar!.onValueReceived.listen(_onNotification);

      _connecting = false;
      _statusMsg  = 'Connected';
      _state.setConnected(true);

      await sendCommand(cmdReqState);
      await Future.delayed(const Duration(milliseconds: 200));
      await sendCommand(cmdReqChat);

      notifyListeners();
    } catch (e) {
      _statusMsg  = 'Connect failed';
      _connecting = false;
      _cleanup();
      notifyListeners();
    }
  }

  void _onNotification(List<int> data) {
    final result = parseFrame(data);
    if (result == null) return;
    final (msgType, json) = result;
    _state.applyMessage(msgType, json);
  }

  void _cleanup() {
    _connSub?.cancel();
    _connSub = null;
    _device  = null;
    _rxChar  = null;
    _txChar  = null;
    _scanning   = false;
    _connecting = false;
    _statusMsg  = 'Disconnected';
  }

  @override
  void dispose() {
    _scanSub?.cancel();
    _connSub?.cancel();
    super.dispose();
  }
}
