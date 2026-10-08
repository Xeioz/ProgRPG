import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/screens/auth/profile_setup_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';

class TestProfile extends AuthProvider {
  TestProfile() : super(DatabaseService());
  Map<String, dynamic>? saved;
  @override
  Map<String, dynamic>? get user => saved;
  @override
  Future<bool> saveName(String name) async {
    saved = {'id': 1, 'name': name.trim()};
    notifyListeners();
    return true;
  }
}

void main() {
  testWidgets('name-only setup validates and saves a local profile', (
    tester,
  ) async {
    final profile = TestProfile();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: profile,
        child: MaterialApp(
          theme: PixelTheme.theme,
          home: const ProfileSetupScreen(),
        ),
      ),
    );
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Password'), findsNothing);
    await tester.tap(find.text('Get started'));
    await tester.pump();
    expect(find.text('Please enter your name.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Darren');
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(profile.user?['name'], 'Darren');
    await tester.pumpWidget(const SizedBox.shrink());
    profile.dispose();
  });
}
