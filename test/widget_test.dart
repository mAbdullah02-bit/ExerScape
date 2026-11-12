import 'package:exerscape/core/app_config.dart';
import 'package:exerscape/main.dart';
import 'package:exerscape/repositories/mock/mock_auth_repository.dart';
import 'package:exerscape/repositories/mock/mock_user_data_repository.dart';
import 'package:exerscape/widgets/session/session_card.dart';
import 'package:exerscape/widgets/health/weight_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// End-to-end UI tests on the mock backend at a small phone size, so any
/// RenderFlex overflow fails the test.
void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppConfig.activeBackend = BackendMode.mock;
  });

  Future<void> pumpApp(WidgetTester tester, {bool signedIn = false}) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ExerScapeApp(
      auth: MockAuthRepository(startSignedIn: signedIn),
      data: MockUserDataRepository(),
    ));
    await tester.pumpAndSettle();
  }

  // google_fonts can't load in tests; ignore only that error.
  void ignoreFontErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('GoogleFonts')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  Future<void> tapVisible(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('signed-out user lands on login and can sign in', (t) async {
    ignoreFontErrors();
    await pumpApp(t);
    expect(find.text('Welcome back'), findsOneWidget);

    await t.enterText(
        find.byType(TextFormField).at(0), MockAuthRepository.demoEmail);
    await t.enterText(
        find.byType(TextFormField).at(1), MockAuthRepository.demoPassword);
    await tapVisible(t, find.text('Sign in'));

    expect(find.text('THIS WEEK'), findsOneWidget);
    expect(find.text('Latest workout'), findsOneWidget);
  });

  testWidgets('wrong password shows an inline error', (t) async {
    ignoreFontErrors();
    await pumpApp(t);
    await t.enterText(
        find.byType(TextFormField).at(0), MockAuthRepository.demoEmail);
    await t.enterText(find.byType(TextFormField).at(1), 'wrong-pass');
    await tapVisible(t, find.text('Sign in'));
    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('every tab and the detail screen render without overflow',
      (t) async {
    ignoreFontErrors();
    await pumpApp(t, signedIn: true);
    expect(find.text('THIS WEEK'), findsOneWidget);

    for (final tab in ['History', 'Analytics', 'Goals', 'Profile', 'Home']) {
      await t.tap(find.text(tab).last);
      await t.pumpAndSettle();
    }

    // Analytics ranges
    await t.tap(find.text('Analytics').last);
    await t.pumpAndSettle();
    for (final r in ['Month', '3 Months', 'Year', 'Week']) {
      await tapVisible(t, find.text(r).first);
    }

    // Open a workout from History
    await t.tap(find.text('History').last);
    await t.pumpAndSettle();
    await t.tap(find.byType(SessionCard).first);
    await t.pumpAndSettle();
    expect(find.text('Speed over time'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Intensity distribution'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Intensity distribution'), findsOneWidget);
  });

  testWidgets('register creates an account with default goals', (t) async {
    ignoreFontErrors();
    await pumpApp(t);
    await tapVisible(t, find.text('Sign up'));

    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'Sara');
    await t.enterText(fields.at(1), 'Khan');
    await t.enterText(fields.at(2), 'sara@example.com');
    await t.enterText(fields.at(3), 'secret1');
    await tapVisible(t, find.text('Create account').last);

    expect(find.text('Sara Khan'), findsOneWidget);
    expect(find.text('No rides yet'), findsOneWidget);

    await t.tap(find.text('Goals').last);
    await t.pumpAndSettle();
    expect(find.text('Weekly distance'), findsOneWidget);
    expect(find.text('Weekly rides'), findsOneWidget);
  });

  testWidgets('profile shows BMI and weight; logging a weight updates both',
      (t) async {
    ignoreFontErrors();
    await pumpApp(t, signedIn: true);
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();

    await t.scrollUntilVisible(find.text('Body Mass Index'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Weight'), findsWidgets);
    expect(find.text('Body Mass Index'), findsOneWidget);

    // Let the demo's "goal reached" banners auto-dismiss first.
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();

    // Log 70 kg -> BMI at 178 cm = 22.1, "Healthy"
    await tapVisible(t, find.text('Log weight'));
    await t.enterText(find.byType(TextFormField).last, '70');
    await tapVisible(t, find.text('Save').last);
    expect(find.text('70.0'), findsOneWidget);
    await t.scrollUntilVisible(find.text('22.1'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('22.1'), findsOneWidget);
    expect(find.text('Healthy'), findsOneWidget);
  });

  testWidgets('BMI calculator computes live from height and weight', (t) async {
    ignoreFontErrors();
    await pumpApp(t, signedIn: true);
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Body Mass Index'), 300,
        scrollable: find.byType(Scrollable).first);
    await tapVisible(t, find.text('Body Mass Index'));
    expect(find.text('BMI calculator'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), '180');
    await t.enterText(fields.at(1), '95');
    await t.pumpAndSettle();
    expect(find.text('29.3'), findsOneWidget);
    expect(find.text('Overweight'), findsWidgets);
  });

  testWidgets('goals show the weight goal and the weight screen opens',
      (t) async {
    ignoreFontErrors();
    await pumpApp(t, signedIn: true);
    await t.tap(find.text('Goals').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Lose weight'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Weight goal'), findsOneWidget);
    expect(find.text('Lose weight'), findsOneWidget);

    // Edit the target through the sheet.
    await tapVisible(t, find.byTooltip('Edit weight goal'));
    expect(find.text('Edit weight goal'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, '74');
    await tapVisible(t, find.text('Save').last);
    expect(find.textContaining('74.0 kg'), findsWidgets);

    // Weight history screen
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byType(WeightCard), 300,
        scrollable: find.byType(Scrollable).first);
    await tapVisible(t, find.byType(WeightCard));
    expect(find.text('All weigh-ins'), findsNothing); // below the fold
    expect(find.text('Trend'), findsOneWidget);
    expect(find.text('Current'), findsOneWidget);
  });
}
