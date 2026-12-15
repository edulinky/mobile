import 'package:edulink/features/auth/screens/splash_screen.dart';
import 'package:edulink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Offset> _pump(WidgetTester tester, {required bool showActions}) async {
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: SplashScreen(key: ValueKey(showActions), showActions: showActions),
  ));
  await tester.pumpAndSettle();
  return tester.getCenter(find.byIcon(Icons.layers_rounded));
}

void main() {
  testWidgets('no buttons until it is known that nobody is signed in',
      (tester) async {
    final waiting = await _pump(tester, showActions: false);
    expect(find.text('Get Started').hitTestable(), findsNothing);

    final signedOut = await _pump(tester, showActions: true);
    expect(find.text('Get Started').hitTestable(), findsOneWidget);
    expect(signedOut, waiting, reason: 'the logo must not jump');
  });
}
