import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/auth/screens/account_screen.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  testWidgets('old backup reminders do not reopen sign-in', (tester) async {
    SharedPreferences.setMockInitialValues({
      'lang': 'en',
      'prayer_notification_prompt_accepted': true,
      'adhkar_notification_prompt_accepted': true,
      'noor_google_backup_prompt_next_at': 1,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: MainShell()),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AccountScreen), findsNothing);
    expect(find.byKey(const Key('google_backup_prompt_login')), findsNothing);
    expect(find.byKey(const Key('google_backup_prompt_ignore')), findsNothing);
  });
}
