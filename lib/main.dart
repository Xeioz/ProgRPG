import 'dart:async';
import 'widgets/pixel/realm_intro.dart';
import 'widgets/pixel/rpg_web_stage.dart';
import 'widgets/pixel/sprite_atlas.dart';
import 'dart:io';
import 'services/app_sounds.dart';
import 'services/app_session.dart';
import 'services/diagnostics.dart';
import 'services/device_files.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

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

  // Initialize SQLite factory for Web (IndexedDB WASM) and Desktop (FFI)
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWebNoWebWorker;
  } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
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

  await AppSounds.initialize();
  try {
    await PixelSprites.preload();
  } catch (_) {/* Artwork must not block local progress. */}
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
          ChangeNotifierProvider<TaskProvider>(
            create: (ctx) => TaskProvider(
              ctx.read<DatabaseService>(),
              ctx.read<GamificationProvider>(),
            ),
          ),
          ChangeNotifierProvider<TimerProvider>(
              create: (ctx) => TimerProvider(
                  ctx.read<DatabaseService>(), ctx.read<GamificationProvider>(),
                  questChanged: ctx.read<TaskProvider>().refreshLinkedTask)),
          ChangeNotifierProxyProvider<DatabaseService, DashboardProvider>(
            create: (ctx) => DashboardProvider(ctx.read<DatabaseService>()),
            update: (_, db, dash) => dash ?? DashboardProvider(db),
          ),
        ],
        child: Consumer<GamificationProvider>(
          builder: (_, gam, __) => MaterialApp(
            title: 'ProgRPG',
            debugShowCheckedModeBanner: false,
            theme: PixelTheme.themeFor(gam.equippedTheme),
            builder: (_, child) => RpgWebStage(
              palette: gam.palette,
              child: child!,
            ),
            home: const _AppRoot(),
          ),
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
  bool _introDone = false;
  Timer? _introTimer;
  @override
  void dispose() {
    _introTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _introTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _introDone = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().tryAutoLogin();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Show retro splash while initializing
    if (auth.isInitializing || (!_introDone && auth.errorMessage == null)) {
      return const RealmIntro();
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
