import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import '../providers/alarm_provider.dart';

class AlarmActiveCard extends StatelessWidget {
  final AlarmProvider provider;
  final Animation<double> pulseAnimation;

  const AlarmActiveCard({
    super.key,
    required this.provider,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final triggered = provider.alarmTriggered;
    final alarm = provider.activeAlarm;
    final distKm = provider.currentDistanceKm;

    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: triggered ? pulseAnimation.value : 1.0,
          child: child,
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: triggered
                ? [const Color(0xFFFF6B6B), const Color(0xFFFF8E53)]
                : [const Color(0xFF1A1A2E), const Color(0xFF16213E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: triggered
                ? const Color(0xFFFF6B6B).withAlpha(150)
                : const Color(0xFF6C63FF).withAlpha(80),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: triggered
                  ? const Color(0xFFFF6B6B).withAlpha(80)
                  : const Color(0xFF6C63FF).withAlpha(40),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: triggered
                    ? Colors.white.withAlpha(30)
                    : const Color(0xFF6C63FF).withAlpha(40),
                shape: BoxShape.circle,
              ),
              child: Icon(
                triggered
                    ? Icons.notifications_active_rounded
                    : Icons.radar_rounded,
                size: 36,
                color: triggered ? Colors.white : const Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              triggered ? '🔔 Destination Reached!' : 'Tracking Active',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            if (alarm != null)
              Text(
                alarm.name,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withAlpha(180),
                  fontWeight: FontWeight.w500,
                ),
              ),
            const SizedBox(height: 20),
            if (!triggered && distKm != null) ...[
              _DistanceIndicator(distKm: distKm, radiusKm: alarm?.radiusKm ?? 5),
              const SizedBox(height: 20),
            ],
            if (!triggered && distKm == null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: const Color(0xFF6C63FF).withAlpha(180),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    provider.statusMessage,
                    style: TextStyle(
                        color: Colors.white.withAlpha(150), fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                if (triggered) ...[
                  Expanded(
                    child: _ActionButton(
                      label: 'Dismiss',
                      icon: Icons.check_circle_outline_rounded,
                      color: Colors.white,
                      textColor: const Color(0xFFFF6B6B),
                      onTap: () {
                        FlutterRingtonePlayer().stop();
                        provider.dismissAlarm();
                      },
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: _ActionButton(
                      label: 'Stop Tracking',
                      icon: Icons.stop_circle_outlined,
                      color: Colors.white.withAlpha(25),
                      textColor: Colors.white,
                      onTap: () => provider.stopTracking(),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DistanceIndicator extends StatelessWidget {
  final double distKm;
  final double radiusKm;

  const _DistanceIndicator({required this.distKm, required this.radiusKm});

  @override
  Widget build(BuildContext context) {
    final maxDist = distKm > 200 ? distKm : 200.0;
    final progress = (1.0 - (distKm / maxDist)).clamp(0.0, 1.0);

    final distText = distKm < 1
        ? '${(distKm * 1000).toStringAsFixed(0)} m'
        : '${distKm.toStringAsFixed(1)} km';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              distText,
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'away',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withAlpha(150),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.white.withAlpha(30),
            valueColor: AlwaysStoppedAnimation<Color>(
              Color.lerp(
                  const Color(0xFF6C63FF), const Color(0xFF3ECFCF), progress)!,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Alarm rings within ${radiusKm < 1 ? "${(radiusKm * 1000).toStringAsFixed(0)} m" : "${radiusKm.toStringAsFixed(1)} km"}',
          style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 11),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}