import 'package:edulink/features/auth/widgets/terms_consent.dart';
import 'package:edulink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts unticked, and reads as one sentence', (tester) async {
    var ticked = false;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, setState) => TermsConsent(
            value: ticked,
            onChanged: (v) => setState(() => ticked = v),
          ),
        ),
      ),
    ));

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(
      find.text(
        "I'm 18 or over and agree to the Terms of Service and Privacy Policy.",
        findRichText: true,
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(ticked, isTrue);
  });
}
