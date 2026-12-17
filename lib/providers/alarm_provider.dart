import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:travel_alarm/models/alarm_model.dart';
import 'package:travel_alarm/services/background_tracker.dart';
import 'package:travel_alarm/services/geo_search_service.dart';
import 'package:travel_alarm/services/location_service.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
class AlarmProvider extends ChangeNotifier {
  AlarmModel? _activeAlarm;
  double? _currentDistanceKm;
  double? _currentLat;
  double? _currentLng;
  bool _isTracking = false;
  bool _alarmTriggered = false;
  String _statusMessage = 'Set a destination to get started';

  AlarmModel? get activeAlarm => _activeAlarm;
  double? get currentDistanceKm => _currentDistanceKm;
  double? get currentLat => _currentLat;
  double? get currentLng => _currentLng;
  bool get isTracking => _isTracking;
  bool get alarmTriggered => _alarmTriggered;
  String get statusMessage => _statusMessage;

  List<SearchResult> _recentDestinations = [];
  List<SearchResult> get recentDestinations => _recentDestinations;

  AlarmProvider() {
    _listenToBackgroundService();
    loadRecentDestinations();
  }

  void _listenToBackgroundService() {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
    final service = FlutterBackgroundService();

    // Receive live distance updates from background isolate
    service.on(kBgEventUpdate).listen((data) {
      if (data == null) return;
      _currentDistanceKm = (data['distanceKm'] as num?)?.toDouble();
      _currentLat = (data['lat'] as num?)?.toDouble();
      _currentLng = (data['lng'] as num?)?.toDouble();
      final text = data['distanceText'] as String? ?? '';
      _statusMessage = '📍 $text';
      notifyListeners();
    });

    // Receive alarm triggered event from background isolate
    service.on(kBgEventAlarmTriggered).listen((data) {
      if (data == null) return;
      _alarmTriggered = true;
      _isTracking = false;
      _statusMessage = '🔔 Alarm triggered! You are near ${data['name']}';
      notifyListeners();
    });
  }

  /// Start tracking with a selected alarm destination.
  Future<void> startTracking(AlarmModel alarm) async {
    final prefs = await SharedPreferences.getInstance();
    final newAlarm = alarm.copyWith(
      id: const Uuid().v4(),
      isActive: true,
      isTriggered: false,
    );

    _activeAlarm = newAlarm;
    _isTracking = true;
    _alarmTriggered = false;
    _currentDistanceKm = null;
    _statusMessage = 'Connecting to GPS...';
    notifyListeners();

    // Persist alarm for background isolate to read
    await prefs.setString('active_alarm', newAlarm.toJson());
    await prefs.setBool('alarm_triggered', false);

    // Start background service if not already running
    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();

    if (!isRunning) {
      await service.startService();
      // Give the service a moment to start before sending event
      await Future.delayed(const Duration(milliseconds: 500));
    }

    service.invoke(kBgEventAlarmSet, newAlarm.toMap());
  }

  /// Stop the active tracking session.
  Future<void> stopTracking() async {
    _isTracking = false;
    _activeAlarm = null;
    _currentDistanceKm = null;
    _alarmTriggered = false;
    _statusMessage = 'Tracking stopped';
    notifyListeners();

    final service = FlutterBackgroundService();
    service.invoke(kBgEventStop);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_alarm');
    await prefs.remove('alarm_triggered');
  }

  /// Dismiss the triggered alarm (reset state).
  Future<void> dismissAlarm() async {
    await stopTracking();
  }

  // ── Recent Destinations Cache ──────────────────────────────────────────────
  Future<void> loadRecentDestinations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList('recent_destinations') ?? [];
      _recentDestinations = jsonList.map((item) {
        final map = jsonDecode(item) as Map<String, dynamic>;
        return SearchResult(
          displayName: map['displayName'] ?? '',
          shortName: map['shortName'] ?? '',
          latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
          longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
        );
      }).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> addRecentDestination(SearchResult result) async {
    _recentDestinations.removeWhere((item) =>
        item.latitude == result.latitude && item.longitude == result.longitude);
    _recentDestinations.insert(0, result);
    if (_recentDestinations.length > 5) {
      _recentDestinations = _recentDestinations.sublist(0, 5);
    }
    final prefs = await SharedPreferences.getInstance();
    final jsonList = _recentDestinations.map((item) {
      return jsonEncode({
        'displayName': item.displayName,
        'shortName': item.shortName,
        'latitude': item.latitude,
        'longitude': item.longitude,
      });
    }).toList();
    await prefs.setStringList('recent_destinations', jsonList);
    notifyListeners();
  }

  Future<void> clearRecentDestinations() async {
    _recentDestinations = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('recent_destinations');
    notifyListeners();
  }

  /// Check if the background service is currently running.
  Future<bool> isServiceRunning() async {
    return FlutterBackgroundService().isRunning();
  }

  /// Request location and notification permissions.
  Future<bool> requestAllPermissions() async {
    final notifStatus = await Permission.notification.request();
    if (notifStatus.isDenied) {
      _statusMessage = '⚠️ Notification permission is required for alarm to ring.';
      notifyListeners();
    }

    final locationOk = await LocationService.requestPermissions();
    if (!locationOk) return false;

    await LocationService.requestAlwaysPermission();
        // Ask OS to exempt background tracking from battery throttling (Vivo/Xiaomi/etc.)
    if (await Permission.ignoreBatteryOptimizations.isDenied) {
      await Permission.ignoreBatteryOptimizations.request();
    }
    return true;
  }
}