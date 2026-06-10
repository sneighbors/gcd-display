import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/gcd_state.dart';
import '../widgets/speed_gauge.dart';
import '../widgets/data_tile.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<GcdState>();

    final fuelColor = s.fuelPct < 0
        ? Colors.grey
        : s.fuelPct <= s.fuelLowPct
            ? Colors.redAccent
            : s.fuelPct < 40
                ? Colors.orange
                : const Color(0xFF00E676);

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar: GPS status + time ───────────────────────────────────
            _TopBar(s: s),
            const SizedBox(height: 8),

            // ── Speed gauge ──────────────────────────────────────────────────
            Expanded(
              flex: 5,
              child: Center(
                child: SpeedGauge(
                  speedMph: s.speed.toDouble(),
                  maxMph: 35,
                  heading: s.heading,
                ),
              ),
            ),

            // ── Data tiles row ───────────────────────────────────────────────
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: DataTile(
                        label: 'BATTERY',
                        value: s.battVolts > 0
                            ? '${s.battVolts.toStringAsFixed(1)}V'
                            : '--',
                        icon: Icons.battery_full,
                        color: s.battVolts < 11.5
                            ? Colors.redAccent
                            : const Color(0xFF00C8FF),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DataTile(
                        label: 'FUEL',
                        value: s.fuelPct < 0
                            ? 'N/A'
                            : '${s.fuelPct.toStringAsFixed(0)}%',
                        icon: Icons.local_gas_station,
                        color: fuelColor,
                        bar: s.fuelPct >= 0 ? s.fuelPct / 100 : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DataTile(
                        label: 'TEMP',
                        value: '${s.airTemp.toStringAsFixed(1)}°F',
                        icon: Icons.thermostat,
                        color: s.airTemp > 95
                            ? Colors.redAccent
                            : const Color(0xFF00C8FF),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DataTile(
                        label: 'LIGHTS',
                        value: s.headlights == 1
                            ? 'ON'
                            : s.headlights == 0
                                ? 'OFF'
                                : '--',
                        icon: s.headlights == 1
                            ? Icons.lightbulb
                            : Icons.lightbulb_outline,
                        color: s.headlights == 1
                            ? Colors.amber
                            : Colors.white38,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Trip / distance row ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatChip(
                      label: 'TRIP',
                      value: '${s.tripDist.toStringAsFixed(1)} mi'),
                  _StatChip(
                      label: 'TOTAL',
                      value: '${s.accumDist.toStringAsFixed(1)} mi'),
                  _StatChip(
                      label: 'SVC IN',
                      value: s.svcIntervalHrs > s.hrsSinceSvc
                          ? '${(s.svcIntervalHrs - s.hrsSinceSvc).toStringAsFixed(1)} hr'
                          : 'DUE'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final GcdState s;
  const _TopBar({required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF161B22),
      child: Row(
        children: [
          Icon(
            s.satsHdop.contains('NO') ? Icons.gps_off : Icons.gps_fixed,
            color: s.satsHdop.contains('NO')
                ? Colors.redAccent
                : const Color(0xFF00E676),
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(s.satsHdop,
              style:
                  const TextStyle(color: Colors.white54, fontSize: 13)),
          const Spacer(),
          Text(s.curTime,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 12),
          Text(s.curDate,
              style: const TextStyle(color: Colors.white38, fontSize: 13)),
          const SizedBox(width: 12),
          Icon(
            s.espnowConn ? Icons.link : Icons.link_off,
            color: s.espnowConn
                ? const Color(0xFF00E676)
                : Colors.white30,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white38,
                fontSize: 11,
                letterSpacing: 1)),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}
