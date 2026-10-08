import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pixel/pixel_widgets.dart';
import 'register_screen.dart';
import 'realm_loading_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _formKey        = GlobalKey<FormState>();
  final _emailCtrl      = TextEditingController();
  final _passwordCtrl   = TextEditingController();
  bool _obscure         = true;

  late AnimationController _floatController;
  late Animation<double>   _floatAnim;
  late AnimationController _blinkController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: 0, end: 8)
        .animate(CurvedAnimation(parent: _floatController, curve: Curves.easeInOut));

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _floatController.dispose();
    _blinkController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_emailCtrl.text.trim(), _passwordCtrl.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const RealmLoadingScreen()),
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),

              // ── Star decoration ─────────────────────────────────────────
              Text('* * * * *', style: PixelFonts.label(size: 9, color: PixelColors.bevelGold)),
              const SizedBox(height: 12),

              // ── Game Title ───────────────────────────────────────────────
              Text('⚔  PIXEL RPG  🛡',
                  style: PixelFonts.title(size: 16, color: PixelColors.gold),
                  textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text('HABIT PROGRESSION',
                  style: PixelFonts.label(size: 8, color: PixelColors.bevelLight),
                  textAlign: TextAlign.center),

              const SizedBox(height: 20),

              // ── Floating Hero Emblem ────────────────────────────────────
              AnimatedBuilder(
                animation: _floatAnim,
                builder: (_, __) => Transform.translate(
                  offset: Offset(0, -_floatAnim.value),
                  child: _buildEmblem(),
                ),
              ),

              const SizedBox(height: 20),

              // ── Auth Card ────────────────────────────────────────────────
              PixelCard(
                goldBorder: true,
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Text(
                          '🏰 ADVENTURER GUILD LOGIN',
                          style: PixelFonts.label(size: 8, color: PixelColors.gold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Email
                      Text('GUILD EMAIL', style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                      const SizedBox(height: 6),
                      _PixelTextField(
                        controller: _emailCtrl,
                        hint: 'player@realm.gg',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@')) ? 'Enter valid email' : null,
                      ),

                      const SizedBox(height: 16),

                      // Password
                      Text('SECRET CIPHER', style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                      const SizedBox(height: 6),
                      _PixelTextField(
                        controller: _passwordCtrl,
                        hint: '••••••••',
                        obscureText: _obscure,
                        suffixIcon: GestureDetector(
                          onTap: () => setState(() => _obscure = !_obscure),
                          child: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility,
                            color: PixelColors.textMuted,
                            size: 18,
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
                      ),

                      const SizedBox(height: 24),

                      // Login Button
                      SizedBox(
                        width: double.infinity,
                        child: PixelButton(
                          label: 'START QUEST',
                          color: PixelColors.emerald,
                          fontSize: 10,
                          isLoading: auth.isLoading,
                          icon: const Text('⚔', style: TextStyle(fontSize: 14)),
                          onPressed: auth.isLoading ? null : _submit,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Register link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('📜 New Hero? ',
                              style: PixelFonts.label(size: 7, color: PixelColors.textMuted)),
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const RegisterScreen()),
                            ),
                            child: Text(
                              'REGISTER',
                              style: PixelFonts.label(size: 7, color: PixelColors.gold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Footer blinking text ────────────────────────────────────
              AnimatedBuilder(
                animation: _blinkController,
                builder: (_, __) => Opacity(
                  opacity: 0.4 + 0.6 * _blinkController.value,
                  child: Text(
                    'PRESS START TO TRACK HABITS',
                    style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmblem() {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        color: PixelColors.bgCardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PixelColors.bevelGold, width: 3),
        boxShadow: [
          BoxShadow(color: PixelColors.gold.withValues(alpha: 0.45), blurRadius: 20, spreadRadius: 2),
        ],
      ),
      child: const Center(
        child: Text('⚔', style: TextStyle(fontSize: 42)),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Internal pixel-styled text field
// ──────────────────────────────────────────────────────────────────────────────
class _PixelTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscureText;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;

  const _PixelTextField({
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
