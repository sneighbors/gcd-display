import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/gcd_state.dart';

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  static const Map<String, IconData> _glyphIcon = {
    '0': Icons.wb_sunny,
    '1': Icons.wb_cloudy,
    '2': Icons.cloud,
    '3': Icons.grain,
    '4': Icons.thunderstorm,
    '5': Icons.ac_unit,
  };

  @override
  Widget build(BuildContext context) {
    final s = context.watch<GcdState>();

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        title: const Text('Weather',
            style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white54),
      ),
      body: s.wxCurTemp.isEmpty
          ? const Center(
              child: Text('No weather data yet',
                  style: TextStyle(color: Colors.white38, fontSize: 16)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current conditions card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: const Color(0xFF00C8FF).withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        const Text('CURRENT',
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 12,
                                letterSpacing: 2)),
                        const SizedBox(height: 8),
                        Text(s.wxCurTemp,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 56,
                                fontWeight: FontWeight.w200)),
                        const SizedBox(height: 4),
                        Text(
                          'Updated: ${s.wxRcvTime}',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  if (s.forecast.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text('FORECAST',
                        style: TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                            letterSpacing: 2)),
                    const SizedBox(height: 12),
                    Row(
                      children: s.forecast
                          .map((f) => Expanded(child: _ForecastCard(f: f)))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  final ForecastPeriod f;
  const _ForecastCard({required this.f});

  @override
  Widget build(BuildContext context) {
    final icon = WeatherScreen._glyphIcon[f.glyph] ?? Icons.cloud;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Text(f.hour,
              style: const TextStyle(
                  color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 8),
          Icon(icon, color: const Color(0xFF00C8FF), size: 28),
          const SizedBox(height: 8),
          Text(f.temp,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('${f.precip}"',
              style: const TextStyle(
                  color: Colors.blueAccent, fontSize: 11)),
        ],
      ),
    );
  }
}
