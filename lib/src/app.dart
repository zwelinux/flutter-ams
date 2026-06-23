import 'dart:async';

import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'models/app_session.dart';
import 'screens/admin_home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/staff_home_screen.dart';
import 'services/api_client.dart';

class AttendanceApp extends StatefulWidget {
  const AttendanceApp({super.key});

  @override
  State<AttendanceApp> createState() => _AttendanceAppState();
}

class _AttendanceAppState extends State<AttendanceApp> {
  late final ApiClient _apiClient;
  AppSession? _session;
  bool _showSplash = true;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient(baseUrl: AppConfig.apiBaseUrl);
    _splashTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _showSplash = false;
      });
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  void _handleLogin(AppSession session) {
    setState(() {
      _session = session;
    });
  }

  void _handleLogout() {
    setState(() {
      _session = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AMS Frontend',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E6B56),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F2EA),
        useMaterial3: true,
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: const Color(0xFF112A23),
              displayColor: const Color(0xFF112A23),
            ),
      ),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_showSplash) {
      return const SplashScreen();
    }
    if (_session == null) {
      return LoginScreen(onLogin: _handleLogin);
    }
    if (_session!.role == UserRole.staff) {
      return StaffHomeScreen(
        session: _session!,
        apiClient: _apiClient,
        onLogout: _handleLogout,
      );
    }
    return AdminHomeScreen(
      session: _session!,
      apiClient: _apiClient,
      onLogout: _handleLogout,
    );
  }
}
