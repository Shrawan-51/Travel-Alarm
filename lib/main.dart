import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/alarm_provider.dart';
import 'screens/home_screen.dart';
import 'services/background_tracker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force portrait orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style for dark theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D0D1A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize background service and notification channels
  await initBackgroundService();

  runApp(const TravelAlarmApp());
}

class TravelAlarmApp extends StatelessWidget {
  const TravelAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AlarmProvider(),
      child: MaterialApp(
        title: 'Travel Alarm',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF6C63FF),
            secondary: Color(0xFF3ECFCF),
            surface: Color(0xFF1A1A2E),
          ),
          fontFamily: 'Roboto',
          scaffoldBackgroundColor: const Color(0xFF0D0D1A),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}