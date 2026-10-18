import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/services/diagnostics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('diagnostics preserve error category but exclude private SQL arguments', () async {
    SharedPreferences.setMockInitialValues({});
    final code = await Diagnostics.record(
      StateError('database is locked SELECT * WHERE name = private-person'),
      StackTrace.fromString('#0 example (package:progress_tracker/main.dart:1)\n#1 C:/private/path'),
    );
    expect(code, 'STORAGE_BUSY');
    expect(Diagnostics.latest, contains('main.dart:1'));
    expect(Diagnostics.latest, isNot(contains('private-person')));
    expect(Diagnostics.latest, isNot(contains('C:/private')));
    expect((await SharedPreferences.getInstance()).getString('last_startup_diagnostic'), Diagnostics.latest);
    expect(Diagnostics.describe(MissingPluginException()), 'STORAGE_PLUGIN');
  });
}
