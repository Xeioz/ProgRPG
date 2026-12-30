import '../../widgets/pixel/realm_intro.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/gamification_provider.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pixel/pixel_widgets.dart';
import '../dashboard_screen.dart';

/// Waits for actual local data readiness, with a recoverable failure state.
class RealmLoadingScreen extends StatefulWidget {
  const RealmLoadingScreen({super.key});
  @override
  State<RealmLoadingScreen> createState() => _RealmLoadingScreenState();
}

class _RealmLoadingScreenState extends State<RealmLoadingScreen> {
  bool _busy = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    final dashboard = context.read<DashboardProvider>();
    await dashboard.fetchDashboard();
    if (!mounted) return;
    if (dashboard.errorMessage != null) {
      setState(() => _busy = false);
      return;
    }
    try {
      await context.read<GamificationProvider>().reload();
    } on ProviderNotFoundException {
      // Isolated widget tests may mount RealmLoadingScreen with only DashboardProvider.
    } catch (_) {
      // Dashboard loaded cleanly; GamificationProvider will retry on demand.
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => const DashboardScreen(offerTutorial: true)));
  }

  @override
  Widget build(BuildContext context) => _busy
      ? const RealmIntro(status: 'Opening your quests…')
      : Scaffold(
          body: SafeArea(
              child: Center(
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            Text('ProgRPG',
                                style:
                                    PixelFonts.title(color: PixelColors.gold),
                                textAlign: TextAlign.center),
                            const SizedBox(height: 24),
                            if (_busy) const CircularProgressIndicator(),
                            const SizedBox(height: 20),
                            Semantics(
                                liveRegion: true,
                                child: Text(
                                    _busy
                                        ? 'Opening your quests…'
                                        : 'Could not load your quests. Your saved progress has not been changed.',
                                    textAlign: TextAlign.center,
                                    style: PixelFonts.body())),
                            if (!_busy) ...[
                              const SizedBox(height: 20),
                              PixelButton(label: 'Retry', onPressed: _load),
                            ],
                          ]))))));
}
