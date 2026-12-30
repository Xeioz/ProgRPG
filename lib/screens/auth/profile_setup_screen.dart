import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pixel/pixel_widgets.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import '../../widgets/pixel/rpg_frame.dart';

class ProfileSetupScreen extends StatefulWidget {
  final bool editing;
  const ProfileSetupScreen({super.key, this.editing = false});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  @override
  void initState() {
    super.initState();
    _name.text = context.read<AuthProvider>().user?['name']?.toString() ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final saved = await context.read<AuthProvider>().saveName(_name.text);
    if (saved && mounted && widget.editing) Navigator.pop(context);
  }

  Future<void> _launchDemo() async {
    final chosenName = _name.text.trim();
    await context.read<AuthProvider>().launchDemoRealm(
          name: chosenName.isEmpty ? 'Adventurer' : chosenName,
        );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>();
    final compact = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(16) > 22;

    final formContent = Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.editing) ...[
            Center(
              child: RpgFrame(
                ornate: true,
                trim: const Color(0xffc99d63),
                background: PixelColors.bgCanvas,
                padding: const EdgeInsets.all(8),
                child: Image.asset(
                  'assets/branding/progrpg-icon.png',
                  width: compact ? 52 : 68,
                  height: compact ? 52 : 68,
                  filterQuality: FilterQuality.none,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    width: 52,
                    height: 52,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            widget.editing ? 'Your name' : 'WELCOME',
            textAlign: widget.editing ? TextAlign.start : TextAlign.center,
            style: PixelFonts.title(
              size: 18,
              color: PixelColors.gold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            widget.editing
                ? 'Choose your display name.'
                : 'Small tasks. Meaningful progress.',
            textAlign: widget.editing ? TextAlign.start : TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.editing
                ? 'Your quests, XP and avatars stay with this profile.'
                : 'Turn habits into daily quests. Complete them to earn XP and unlock avatars. Your progress stays on this device; export a backup to keep a copy.',
            textAlign: widget.editing ? TextAlign.start : TextAlign.center,
            style: const TextStyle(
              color: PixelColors.textMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your name',
              hintText: 'What should we call you?',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Please enter your name.'
                : null,
            onFieldSubmitted: (_) {
              if (!profile.isLoading) _save();
            },
          ),
          if (profile.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                profile.errorMessage!,
                style: const TextStyle(
                  color: PixelColors.crimsonBright,
                ),
              ),
            ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: profile.isLoading ? null : _save,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                profile.isLoading
                    ? 'Saving…'
                    : widget.editing
                        ? 'Save name'
                        : 'Get started',
              ),
            ),
          ),
          if (!widget.editing) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: profile.isLoading ? null : _launchDemo,
              style: OutlinedButton.styleFrom(
                foregroundColor: PixelColors.gold,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                side: const BorderSide(
                  color: PixelColors.gold,
                  width: 1.5,
                ),
              ),
              child: const Text(
                'Try Demo Realm (Lvl 22)',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Explore with sample quests, 7-day streak, focus logs, and unlocked pixel avatars.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: PixelColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );

    return Scaffold(
      appBar: widget.editing
          ? RpgAppBar.adaptive(context, title: const Text('Edit name'))
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(compact ? 14 : 22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: widget.editing
                  ? formContent
                  : PixelCard(
                      goldBorder: true,
                      padding: EdgeInsets.all(compact ? 14 : 20),
                      child: formContent,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
