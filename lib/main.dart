import 'dart:io';
import 'services/app_session.dart';
import 'services/diagnostics.dart';
import 'services/device_files.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'providers/auth_provider.dart';
import 'providers/goal_provider.dart';
import 'providers/task_provider.dart';
import 'providers/timer_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/gamification_provider.dart';
import 'theme/pixel_theme.dart';
import 'screens/auth/profile_setup_screen.dart';
import 'screens/auth/realm_loading_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite FFI database factory for desktop platforms (Windows / macOS / Linux)
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final notificationService = NotificationService();
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    try {
      await notificationService.init();
    } catch (_) {
      /* Reminders must not block local progress. */
    }
  }

  runApp(const PixelRPGApp());
}

class PixelRPGApp extends StatelessWidget {
  const PixelRPGApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: appSession,
      builder: (_, revision, __) => MultiProvider(
        key: ValueKey(revision),
        providers: [
          Provider<DatabaseService>(create: (_) => DatabaseService.instance),
          ChangeNotifierProxyProvider<DatabaseService, AuthProvider>(
            create: (ctx) => AuthProvider(ctx.read<DatabaseService>()),
            update: (_, db, auth) => auth ?? AuthProvider(db),
          ),
          ChangeNotifierProxyProvider<DatabaseService, GoalProvider>(
            create: (ctx) => GoalProvider(ctx.read<DatabaseService>()),
            update: (_, db, goals) => goals ?? GoalProvider(db),
          ),
          ChangeNotifierProxyProvider<DatabaseService, GamificationProvider>(
            create: (ctx) => GamificationProvider(ctx.read<DatabaseService>()),
            update: (_, db, gam) => gam ?? GamificationProvider(db),
          ),
          ChangeNotifierProvider<TimerProvider>(
              create: (ctx) => TimerProvider(ctx.read<DatabaseService>(),
                  ctx.read<GamificationProvider>())),
          ChangeNotifierProvider<TaskProvider>(
            create: (ctx) => TaskProvider(
              ctx.read<DatabaseService>(),
              ctx.read<GamificationProvider>(),
            ),
          ),
          ChangeNotifierProxyProvider<DatabaseService, DashboardProvider>(
            create: (ctx) => DashboardProvider(ctx.read<DatabaseService>()),
            update: (_, db, dash) => dash ?? DashboardProvider(db),
          ),
        ],
        child: MaterialApp(
          title: 'Pixel RPG — Habit Tracker',
          debugShowCheckedModeBanner: false,
          theme: PixelTheme.theme,
          home: const _AppRoot(),
        ),
      ),
    );
  }
}

/// Restores the device profile, or asks for a name on first launch.
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().tryAutoLogin();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Show retro splash while initializing
    if (auth.isInitializing) {
      return _PixelSplash();
    }

    // Existing local profiles enter the realm with their saved progress.
    if (auth.isAuthenticated) {
      return const RealmLoadingScreen();
    }

    if (auth.errorMessage != null) {
      return Scaffold(
        body: SafeArea(
            child: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(auth.errorMessage!),
                  const SizedBox(height: 16),
                  const Text(
                      'Your saved data has not been reset. If retry does not help, copy diagnostics and share them with support.'),
                  TextButton(
                    onPressed: auth.tryAutoLogin,
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Diagnostics.copy(await DeviceFiles.version());
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Diagnostics copied.')));
                      }
                    },
                    child: const Text('Copy diagnostics'),
                  ),
                ],
              )),
        )),
      );
    }
    return const ProfileSetupScreen();
  }
}

// ── Pixel-styled initial splash screen (very brief, just while DB wakes up) ──
class _PixelSplash extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚔', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(
              'PIXEL RPG',
              style: PixelFonts.title(size: 16, color: PixelColors.gold),
            ),
            const SizedBox(height: 8),
            Text(
              'HABIT REALM',
              style: PixelFonts.label(size: 14, color: PixelColors.bevelLight),
            ),
            const SizedBox(height: 40),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: PixelColors.gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
