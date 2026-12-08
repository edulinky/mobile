import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:edulink/core/constants/subjects.dart';
import 'package:edulink/core/widgets/subject_picker_field.dart';
import 'package:edulink/l10n/app_localizations.dart';

Future<TextEditingController> _pump(WidgetTester tester,
    {String initial = ''}) async {
  final ctrl = TextEditingController(text: initial);
  await tester.pumpWidget(MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SubjectPickerField(
          controller: ctrl, label: 'Subject', hint: 'e.g. Mathematics'),
    ),
  ));
  return ctrl;
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byType(SubjectPickerField));
  await tester.pumpAndSettle();
}

void main() {
  test('presets are alphabetical', () {
    final sorted = [...kSubjectPresets]..sort();
    expect(kSubjectPresets, sorted);
  });

  testWidgets('search filters the list and picking a preset fills the field',
      (tester) async {
    final ctrl = await _pump(tester);
    await _open(tester);

    await tester.enterText(find.byType(TextField), 'mat');
    await tester.pump();

    expect(find.widgetWithText(ListTile, 'Mathematics'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Physics'), findsNothing);
    // A partial query is offered as a custom subject, but only explicitly.
    expect(find.text('Use “mat”'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Mathematics'));
    await tester.pumpAndSettle();
    expect(ctrl.text, 'Mathematics');
  });

  testWidgets('a subject not in the list can be used as typed', (tester) async {
    final ctrl = await _pump(tester);
    await _open(tester);

    await tester.enterText(find.byType(TextField), 'IELTS');
    await tester.pump();
    await tester.tap(find.text('Use “IELTS”'));
    await tester.pumpAndSettle();
    expect(ctrl.text, 'IELTS');
  });

  testWidgets('typing a preset in another case saves the preset spelling',
      (tester) async {
    final ctrl = await _pump(tester);
    await _open(tester);

    await tester.enterText(find.byType(TextField), 'mathematics');
    await tester.pump();
    // An exact match is not offered again as a custom subject.
    expect(find.textContaining('Use '), findsNothing);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(ctrl.text, 'Mathematics');
  });

  testWidgets('Enter never saves a partial query', (tester) async {
    final ctrl = await _pump(tester, initial: 'Art');
    await _open(tester);

    await tester.enterText(find.byType(TextField), 'e'); // many matches
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(ctrl.text, 'Art');
  });
}
