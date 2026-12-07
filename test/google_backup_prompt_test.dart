import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/auth/screens/account_screen.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuthProbe {
  bool signedIn = false;
  final events = StreamController<bool>.broadcast();

  void signIn() {
    signedIn = true;
    events.add(true);
  }
}

const _login = Key('google_backup_prompt_login');
const _ignore = Key('google_backup_prompt_ignore');
const _completed = 'noor_google_backup_prompt_completed';
const _due = 'noor_google_backup_prompt_next_at';

Future<SharedPreferences> _start(WidgetTester tester, _AuthProbe auth) async {
  final past = DateTime.now().subtract(const Duration(days: 1));
  SharedPreferences.setMockInitialValues({
    'lang': 'en',
    'prayer_notification_prompt_accepted': true,
    'adhkar_notification_prompt_accepted': true,
    _due: past.millisecondsSinceEpoch,
  });
  final preferences = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(preferences),
        googleBackupAuthProvider.overrideWithValue((
          isSignedIn: () => auth.signedIn,
          changes: auth.events.stream,
        )),
      ],
      child: const MaterialApp(home: MainShell()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return preferences;
}

void main() {
  testWidgets('signing in dismisses the visible popup and clears reminders', (
    tester,
  ) async {
    final auth = _AuthProbe();
    addTearDown(auth.events.close);
    final prefs = await _start(tester, auth);
    expect(find.byKey(_login), findsOneWidget);
    auth.signIn();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(_login), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
    expect(prefs.getBool(_completed), isTrue);
    expect(prefs.containsKey(_due), isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(_login), findsNothing);
  });

  testWidgets('resuming during Google login never schedules another popup', (
    tester,
  ) async {
    final auth = _AuthProbe();
    addTearDown(auth.events.close);
    final prefs = await _start(tester, auth);
    await tester.tap(find.byKey(_login));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.byType(AccountScreen), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(_login), findsNothing);
    auth.signIn();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.byKey(_login), findsNothing);
    expect(prefs.getBool(_completed), isTrue);
  });

  testWidgets('already signed-in app does not open an overdue popup', (
    tester,
  ) async {
    final auth = _AuthProbe()..signedIn = true;
    addTearDown(auth.events.close);
    final prefs = await _start(tester, auth);
    expect(find.byKey(_login), findsNothing);
    expect(prefs.getBool(_completed), isTrue);
    expect(prefs.containsKey(_due), isFalse);
  });

  testWidgets('ignoring while still signed out retains a future reminder', (
    tester,
  ) async {
    final auth = _AuthProbe();
    addTearDown(auth.events.close);
    final prefs = await _start(tester, auth);
    await tester.tap(find.byKey(_ignore));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(_login), findsNothing);
    expect(prefs.getBool(_completed), isNot(true));
    expect(
      prefs.getInt(_due),
      greaterThan(DateTime.now().millisecondsSinceEpoch),
    );
  });
}
