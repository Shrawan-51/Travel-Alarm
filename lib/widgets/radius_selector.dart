import 'package:flutter/material.dart';

class RadiusSelector extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const RadiusSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  String _formatRadius(double km) {
    if (km < 1) return '${(km * 1000).toStringAsFixed(0)} m';
    return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withAlpha(51),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Alarm Radius',
                style: TextStyle(
                  color: Colors.white.withAlpha(200),
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatRadius(value),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFF6C63FF),
              inactiveTrackColor: const Color(0xFF6C63FF).withAlpha(40),
              thumbColor: Colors.white,
              overlayColor: const Color(0xFF6C63FF).withAlpha(40),
              thumbShape:
                  const RoundSliderThumbShape(enabledThumbRadius: 10),
              trackHeight: 4,
            ),
            child: Slider(
              value: value,
              min: 0.5,
              max: 50.0,
              divisions: 99,
              onChanged: onChanged,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('500 m',
                  style: TextStyle(
                      color: Colors.white.withAlpha(80), fontSize: 11)),
              Text('50 km',
                  style: TextStyle(
                      color: Colors.white.withAlpha(80), fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}