import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pixel/pixel_widgets.dart';
import 'realm_loading_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with SingleTickerProviderStateMixin {
  final _formKey         = GlobalKey<FormState>();
  final _nameCtrl        = TextEditingController();
  final _emailCtrl       = TextEditingController();
  final _passCtrl        = TextEditingController();
  final _confirmCtrl     = TextEditingController();
  bool _obscure          = true;

  late AnimationController _blinkCtrl;

  @override
  void initState() {
    super.initState();
    _blinkCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose();
    _blinkCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      _nameCtrl.text.trim(),
      _emailCtrl.text.trim(),
      _passCtrl.text,
      _confirmCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RealmLoadingScreen()),
        (_) => false,
      );
    } else if (auth.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: PixelColors.crimson,
        content: Text(auth.errorMessage!, style: PixelFonts.label(size: 9)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: PixelColors.bgCardDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: PixelColors.bevelLight),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('GUILD REGISTRATION',
            style: PixelFonts.label(size: 9, color: PixelColors.gold)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              // Header
              const Text('📜', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 10),
              Text('FORGE GUILD LICENSE',
                  style: PixelFonts.title(size: 12, color: PixelColors.gold),
                  textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text('Create your hero identity to begin the journey',
                  style: PixelFonts.body(size: 15, color: PixelColors.textMuted),
                  textAlign: TextAlign.center),

              const SizedBox(height: 24),

              PixelCard(
                goldBorder: true,
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Name
                      Text('HERO NAME / ADVENTURER TITLE',
                          style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                      const SizedBox(height: 6),
                      _PixelField(
                        controller: _nameCtrl,
                        hint: 'e.g. Habit Knight',
                        validator: (v) => (v == null || v.isEmpty) ? 'Enter your hero name' : null,
                      ),

                      const SizedBox(height: 14),

                      // Email
                      Text('GUILD EMAIL',
                          style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                      const SizedBox(height: 6),
                      _PixelField(
                        controller: _emailCtrl,
                        hint: 'player@realm.gg',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@')) ? 'Enter valid email' : null,
                      ),

                      const SizedBox(height: 14),

                      // Password
                      Text('SECRET PASSCODE',
                          style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                      const SizedBox(height: 6),
                      _PixelField(
                        controller: _passCtrl,
                        hint: '••••••••',
                        obscureText: _obscure,
                        suffixIcon: GestureDetector(
                          onTap: () => setState(() => _obscure = !_obscure),
                          child: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility,
                            color: PixelColors.textMuted, size: 18,
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
                      ),

                      const SizedBox(height: 14),

                      // Confirm Password
                      Text('CONFIRM PASSCODE',
                          style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                      const SizedBox(height: 6),
                      _PixelField(
                        controller: _confirmCtrl,
                        hint: '••••••••',
                        obscureText: _obscure,
                        validator: (v) => v != _passCtrl.text ? 'Passwords do not match' : null,
                      ),

                      const SizedBox(height: 24),

                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        child: PixelButton(
                          label: 'FORGE GUILD LICENSE',
                          color: PixelColors.gold,
                          textColor: PixelColors.bgCanvas,
                          fontSize: 9,
                          isLoading: auth.isLoading,
                          icon: const Text('📜', style: TextStyle(fontSize: 14)),
                          onPressed: auth.isLoading ? null : _submit,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
              AnimatedBuilder(
                animation: _blinkCtrl,
                builder: (_, __) => Opacity(
                  opacity: 0.4 + 0.6 * _blinkCtrl.value,
                  child: Text('YOUR LEGEND BEGINS HERE',
                      style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
                      textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PixelField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _PixelField({
    required this.controller,
    required this.hint,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      style: GoogleFonts.vt323(fontSize: 18, color: PixelColors.textBright),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.vt323(fontSize: 18, color: PixelColors.textMuted),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: PixelColors.bgCanvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: PixelColors.bevelDark, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: PixelColors.bevelDark, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: PixelColors.bevelGold, width: 2),
        ),
        errorStyle: GoogleFonts.vt323(fontSize: 14, color: PixelColors.crimsonBright),
      ),
      validator: validator,
    );
  }
}
