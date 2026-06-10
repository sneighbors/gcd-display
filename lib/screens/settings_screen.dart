import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../ble/ble_manager.dart';
import '../ble/ble_protocol.dart';
import '../models/gcd_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Local shadow values — committed to GCD only on slider release
  late int    _dayBklt;
  late int    _nightBklt;
  late int    _spkrVol;
  late double _fuelLowPct;
  late int    _bkltTimeout;
  late double _tempAdj;
  late int    _svcInterval;

  bool _initialized = false;

  void _initFromState(GcdState s) {
    if (_initialized) return;
    _dayBklt     = s.dayBacklight;
    _nightBklt   = s.nightBacklight;
    _spkrVol     = s.speakerVol;
    _fuelLowPct  = s.fuelLowPct;
    _bkltTimeout = s.backlightTimeout;
    _tempAdj     = s.tempAdj;
    _svcInterval = s.svcIntervalHrs;
    _initialized = true;
  }

  Future<void> _set(String key, dynamic value) async {
    final ble = context.read<BleManager>();
    await ble.sendCommand(cmdSet, jsonEncode({'key': key, 'value': value}));
  }

  @override
  Widget build(BuildContext context) {
    final s   = context.watch<GcdState>();
    final ble = context.read<BleManager>();
    _initFromState(s);

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        title: const Text('Settings', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white54),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(title: 'Display', children: [
            _SliderTile(
              label: 'Day Brightness',
              value: _dayBklt.toDouble(),
              min: 0, max: 15, divisions: 15,
              display: '$_dayBklt',
              enabled: ble.isConnected,
              onChanged: (v) => setState(() => _dayBklt = v.round()),
              onChangeEnd: (v) => _set('day_backlight', v.round()),
            ),
            _SliderTile(
              label: 'Night Brightness',
              value: _nightBklt.toDouble(),
              min: 0, max: 15, divisions: 15,
              display: '$_nightBklt',
              enabled: ble.isConnected,
              onChanged: (v) => setState(() => _nightBklt = v.round()),
              onChangeEnd: (v) => _set('night_backlight', v.round()),
            ),
            _SliderTile(
              label: 'Backlight Timeout',
              value: _bkltTimeout.toDouble(),
              min: 0, max: 30, divisions: 30,
              display: _bkltTimeout == 0 ? 'Off' : '$_bkltTimeout min',
              enabled: ble.isConnected,
              onChanged: (v) => setState(() => _bkltTimeout = v.round()),
              onChangeEnd: (v) => _set('backlight_timeout', v.round()),
            ),
          ]),
          _Section(title: 'Audio', children: [
            _SliderTile(
              label: 'Speaker Volume',
              value: _spkrVol.toDouble(),
              min: 0, max: 100, divisions: 20,
              display: '$_spkrVol%',
              enabled: ble.isConnected,
              onChanged: (v) => setState(() => _spkrVol = v.round()),
              onChangeEnd: (v) => _set('speaker_volume', v.round()),
            ),
          ]),
          _Section(title: 'Fuel & Temperature', children: [
            _SliderTile(
              label: 'Fuel Low Alert',
              value: _fuelLowPct,
              min: 5, max: 50, divisions: 45,
              display: '${_fuelLowPct.toStringAsFixed(0)}%',
              enabled: ble.isConnected,
              onChanged: (v) => setState(() => _fuelLowPct = v),
              onChangeEnd: (v) => _set('fuel_low_percent', v),
            ),
            _SliderTile(
              label: 'Temp Adjustment',
              value: _tempAdj,
              min: -10, max: 10, divisions: 40,
              display: '${_tempAdj > 0 ? '+' : ''}${_tempAdj.toStringAsFixed(1)}°F',
              enabled: ble.isConnected,
              onChanged: (v) => setState(() => _tempAdj = (v * 2).round() / 2),
              onChangeEnd: (v) => _set('temperature_adj', v),
            ),
          ]),
          _Section(title: 'Service', children: [
            _SliderTile(
              label: 'Service Interval',
              value: _svcInterval.toDouble(),
              min: 10, max: 500, divisions: 49,
              display: '$_svcInterval hr',
              enabled: ble.isConnected,
              onChanged: (v) =>
                  setState(() => _svcInterval = (v / 10).round() * 10),
              onChangeEnd: (v) =>
                  _set('svc_interval_hrs', (v / 10).round() * 10),
            ),
          ]),
          _Section(title: 'GCI Pairing', children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Paired GCI: ${s.espnowGciMac}',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _OutlineButton(
                          label: 'Pair GCI',
                          icon: Icons.link,
                          color: const Color(0xFF00E676),
                          enabled: ble.isConnected,
                          onTap: () => ble.sendCommand(cmdPairGci),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _OutlineButton(
                          label: 'Unpair',
                          icon: Icons.link_off,
                          color: Colors.redAccent,
                          enabled: ble.isConnected &&
                              s.espnowGciMac != 'NONE',
                          onTap: () => ble.sendCommand(cmdUnpairGci),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ]),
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

class _SliderTile extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String display;
  final bool enabled;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  const _SliderTile({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.display,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(label,
                style:
                    const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
          Expanded(
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              activeColor: enabled
                  ? const Color(0xFF00C8FF)
                  : Colors.white24,
              inactiveColor: Colors.white12,
              onChanged: enabled ? onChanged : null,
              onChangeEnd: enabled ? onChangeEnd : null,
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(display,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;
  const _OutlineButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: enabled ? onTap : null,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: enabled ? color : Colors.white30,
        side: BorderSide(
            color: enabled ? color.withValues(alpha: 0.5) : Colors.white12),
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );
  }
}
