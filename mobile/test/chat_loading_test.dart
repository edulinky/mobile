import 'package:edulink/features/auth/providers/auth_controller.dart';
import 'package:edulink/features/matches/data/matches_repository.dart';
import 'package:edulink/features/matches/models/chat_models.dart';
import 'package:edulink/features/messages/screens/chat_screen.dart';
import 'package:edulink/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMatches extends MatchesRepository {
  _FakeMatches(this.thread);

  final ChatThread thread;

  @override
  Stream<ChatThread> watchMessages(String matchId) => Stream.value(thread);

  @override
  Future<void> markRead(String matchId) async {}
}

Future<void> _pump(WidgetTester tester, {required bool fromCache}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      currentUidProvider.overrideWithValue('me'),
      matchesRepositoryProvider.overrideWithValue(
          _FakeMatches(ChatThread(messages: const [], fromCache: fromCache))),
    ],
    child: const MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ChatScreen(
        matchId: 'm1',
        otherName: 'Anna',
        otherAvatarUrl: '',
        otherUid: 'u2',
      ),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  testWidgets('an empty saved copy is still loading, not an empty chat',
      (tester) async {
    await _pump(tester, fromCache: true);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.forum_outlined), findsNothing);
  });

  testWidgets('"say hello" once the server confirms there is nothing',
      (tester) async {
    await _pump(tester, fromCache: false);
    expect(find.byIcon(Icons.forum_outlined), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
