import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:travel_alarm/models/alarm_model.dart';
import 'package:travel_alarm/services/location_service.dart';

// SharedPreferences keys
const String _kActiveAlarmKey    = 'active_alarm';
const String _kAlarmTriggeredKey = 'alarm_triggered';

// Background <-> UI event channel names
const String kBgEventUpdate         = 'update';
const String kBgEventStop           = 'stop_service';
const String kBgEventAlarmSet       = 'alarm_set';
const String kBgEventAlarmTriggered = 'alarm_triggered_event';

// Android notification IDs
const int _kTrackingNotifId = 1001;
const int _kAlarmNotifId    = 1002;

const _trackingNotifDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    'travel_alarm_tracking_v2',
    'Location Tracking',
    channelDescription: 'Live distance to destination while tracking',
    importance: Importance.low,
    priority: Priority.low,
    ongoing: true,
    autoCancel: false,
  ),
);

const _alarmNotifDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    'travel_alarm_ring_v2',
    'Alarm',
    channelDescription: 'Fires when your destination radius is breached',
    importance: Importance.max,
    priority: Priority.max,
    ongoing: false,
    autoCancel: true,
    fullScreenIntent: true,
    playSound: true,
  ),
);

Future<FlutterLocalNotificationsPlugin> _buildNotifPlugin() async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  return plugin;
}

Future<void> initBackgroundService() async {
  final notifPlugin = await _buildNotifPlugin();

  final androidPlugin = notifPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  await androidPlugin?.createNotificationChannel(
    const AndroidNotificationChannel(
      'travel_alarm_tracking_v2',
      'Location Tracking',
      description: 'Shows current distance to destination while tracking',
      importance: Importance.low,
    ),
  );

  await androidPlugin?.createNotificationChannel(
    const AndroidNotificationChannel(
      'travel_alarm_ring_v2',
      'Alarm',
      description: 'Alarm when destination is reached',
      importance: Importance.max,
      playSound: true,
    ),
  );

  await FlutterBackgroundService().configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onBackgroundServiceStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'travel_alarm_tracking_v2',
      initialNotificationTitle: 'Travel Alarm Active',
      initialNotificationContent: 'Calculating distance...',
      foregroundServiceNotificationId: _kTrackingNotifId,
      foregroundServiceTypes: [AndroidForegroundType.location],
    ),
    iosConfiguration: IosConfiguration(autoStart: false),
  );
}

@pragma('vm:entry-point')
void onBackgroundServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final notifPlugin = await _buildNotifPlugin();

  service.on(kBgEventStop).listen((_) async {
    await FlutterRingtonePlayer().stop();
    service.stopSelf();
  });

  service.on(kBgEventAlarmSet).listen((data) async {
    if (data == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kActiveAlarmKey, jsonEncode(data));
    await prefs.setBool(_kAlarmTriggeredKey, false);
  });

  Timer.periodic(const Duration(seconds: 10), (timer) async {
    final prefs     = await SharedPreferences.getInstance();
    final alarmJson = prefs.getString(_kActiveAlarmKey);
    if (alarmJson == null) return;

    if (prefs.getBool(_kAlarmTriggeredKey) ?? false) {
      timer.cancel();
      return;
    }

    AlarmModel alarm;
    try {
      alarm = AlarmModel.fromMap(jsonDecode(alarmJson) as Map<String, dynamic>);
    } catch (_) {
      return;
    }

    final position = await LocationService.getCurrentPosition();
    if (position == null) {
      await _showNotif(notifPlugin, _kTrackingNotifId, '📍 Travel Alarm Active',
          'Waiting for GPS signal...', _trackingNotifDetails);
      return;
    }

    final distKm = LocationService.calculateDistanceKm(
      position.latitude, position.longitude,
      alarm.latitude,    alarm.longitude,
    );

    final distText = distKm < 1
        ? '${(distKm * 1000).toStringAsFixed(0)} m to ${alarm.name}'
        : '${distKm.toStringAsFixed(1)} km to ${alarm.name}';

    service.invoke(kBgEventUpdate, {
      'distanceKm':   distKm,
      'distanceText': distText,
      'lat': position.latitude,
      'lng': position.longitude,
    });

    await _showNotif(notifPlugin, _kTrackingNotifId,
        '📍 Travel Alarm Active', distText, _trackingNotifDetails);

    if (distKm <= alarm.radiusKm) {
      await prefs.setBool(_kAlarmTriggeredKey, true);

      await _showNotif(
        notifPlugin, _kAlarmNotifId,
        '🔔 Destination Reached!',
        'You are within ${alarm.radiusKm} km of ${alarm.name}!',
        _alarmNotifDetails,
      );

      await FlutterRingtonePlayer().playAlarm(
        volume: 1.0,
        looping: true,
        asAlarm: true,
      );

      service.invoke(kBgEventAlarmTriggered, {
        'name': alarm.name,
        'distanceKm': distKm,
      });

      timer.cancel();
    }
  });
}

Future<void> _showNotif(
  FlutterLocalNotificationsPlugin plugin,
  int id,
  String title,
  String body,
  NotificationDetails details,
) async {
  await plugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: details,
  );
}