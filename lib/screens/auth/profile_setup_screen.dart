import 'package:flutter/material.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/pixel_theme.dart';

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

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>();
    return Scaffold(
      appBar: widget.editing
          ? RpgAppBar.adaptive(context, title: const Text('Edit name'))
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.editing ? 'Your name' : 'WELCOME',
                      style: PixelFonts.title(
                        size: 18,
                        color: PixelColors.gold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.editing
                          ? 'Choose your display name.'
                          : 'Small tasks. Meaningful progress.',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.editing
                          ? 'Your quests, XP and avatars stay with this profile.'
                          : 'Turn habits into daily quests. Complete them to earn XP and unlock avatars. Your progress stays on this device; export a backup to keep a copy.',
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _name,
                      maxLength: 40,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Your name',
                        hintText: 'What should we call you?',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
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
                    const SizedBox(height: 12),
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
