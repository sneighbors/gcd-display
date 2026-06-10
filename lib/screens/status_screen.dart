import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ble/ble_manager.dart';
import '../ble/ble_protocol.dart';
import '../models/gcd_state.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s   = context.watch<GcdState>();
    final ble = context.read<BleManager>();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        title: const Text('Status', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white54),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: ble.isConnected
                ? () => ble.sendCommand(cmdReqState)
                : null,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(title: 'Device', children: [
            _Row('GCD Version', s.gcdVersion.isEmpty ? '--' : s.gcdVersion),
            _Row('GCI Version', s.gciVersion.isEmpty ? '--' : s.gciVersion),
            _Row('MAC Address', s.cydMac.isEmpty ? '--' : s.cydMac),
          ]),
          _Section(title: 'Connectivity', children: [
            _Row('ESP-NOW', s.espnowStatus.isEmpty ? '--' : s.espnowStatus,
                color: s.espnowConn
                    ? const Color(0xFF00E676)
                    : Colors.redAccent),
            _Row('GCI MAC', s.espnowGciMac),
            _Row('Meshtastic', s.meshConnected.isEmpty ? '--' : s.meshConnected),
          ]),
          _Section(title: 'Distances', children: [
            _Row('Trip', '${s.tripDist.toStringAsFixed(2)} mi'),
            _Row('Total', '${s.accumDist.toStringAsFixed(2)} mi'),
            _Row('Hrs Since Svc', '${s.hrsSinceSvc.toStringAsFixed(1)} hr'),
          ]),
          const SizedBox(height: 8),
          _DangerZone(ble: ble),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: Text(title.toUpperCase(),
              style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                  letterSpacing: 2)),
        ),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF161B22),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _Row(this.label, this.value, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
          Text(value,
              style: TextStyle(
                  color: color ?? Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _DangerZone extends StatelessWidget {
  final BleManager ble;
  const _DangerZone({required this.ble});

  Future<void> _confirm(BuildContext context, String action,
      Future<void> Function() fn) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: Text(action,
            style: const TextStyle(color: Colors.white)),
        content: Text('Are you sure you want to $action?',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white38))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action,
                  style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok == true) await fn();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text('ACTIONS',
              style: TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                  letterSpacing: 2)),
        ),
        _ActionButton(
          label: 'Reset Trip',
          icon: Icons.restart_alt,
          color: Colors.orange,
          enabled: ble.isConnected,
          onTap: () => _confirm(context, 'Reset Trip',
              () => ble.sendCommand(cmdTripReset)),
        ),
        const SizedBox(height: 8),
        _ActionButton(
          label: 'Reset Service Clock',
          icon: Icons.build,
          color: Colors.orange,
          enabled: ble.isConnected,
          onTap: () => _confirm(context, 'Reset Service Clock',
              () => ble.sendCommand(cmdSvcReset)),
        ),
        const SizedBox(height: 8),
        _ActionButton(
          label: 'Reboot Meshtastic Radio',
          icon: Icons.router,
          color: Colors.redAccent,
          enabled: ble.isConnected,
          onTap: () => _confirm(context, 'Reboot Meshtastic',
              () => ble.sendCommand(cmdRebootMesh)),
        ),
        const SizedBox(height: 8),
        _ActionButton(
          label: 'Reboot GCD',
          icon: Icons.power_settings_new,
          color: Colors.redAccent,
          enabled: ble.isConnected,
          onTap: () => _confirm(context, 'Reboot GCD',
              () => ble.sendCommand(cmdRebootGcd)),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: enabled ? color.withValues(alpha: 0.4) : Colors.white12),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: enabled ? color : Colors.white24, size: 20),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: enabled ? Colors.white : Colors.white30,
                    fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
