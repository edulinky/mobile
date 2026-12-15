import 'dart:async';
import 'package:edulink/features/discover/data/discover_repository.dart';
import 'package:edulink/features/discover/providers/swipe_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo extends DiscoverRepository {
  _FakeRepo({this.matched = false, this.quota});

  final bool matched;
  final Future<SwipeQuota>? quota;

  @override
  Future<SwipeQuota> getQuota() async => quota ?? SwipeQuota.empty;

  @override
  Future<SwipeResult> recordSwipe({
    required String targetId,
    required bool liked,
  }) async =>
      SwipeResult(matched: matched && liked, matchId: matched ? 'm1' : null);
}

SwipeController<String> _controller(Future<List<String>> cards,
        {bool matched = false}) =>
    SwipeController<String>(
      repo: _FakeRepo(matched: matched),
      fetch: ({
        double? radiusKm,
        bool includePassed = false,
        bool orPassed = false,
      }) async =>
          Candidates(await cards),
      uidOf: (c) => c,
    );

void main() {
  test('a deck replaced while loading finishes quietly', () async {
    final cards = Completer<List<String>>();
    final controller = _controller(cards.future);
    final loading = controller.load();
    controller.dispose();
    cards.complete(['a']);
    await expectLater(loading, completes);
  });

  test('the cards show without waiting for the swipe count', () async {
    final quota = Completer<SwipeQuota>();
    final controller = SwipeController<String>(
      repo: _FakeRepo(quota: quota.future),
      fetch: ({
        double? radiusKm,
        bool includePassed = false,
        bool orPassed = false,
      }) async =>
          const Candidates(['a']),
      uidOf: (c) => c,
    );
    await pumpEventQueue();
    expect(controller.state.loading, isFalse);
    expect(controller.state.cards, ['a']);
    expect(controller.state.quota.isLoaded, isFalse);
  });

  test('opens on passed people when there is no one new, but not mid-session',
      () async {
    final asked = <bool>[];
    final controller = SwipeController<String>(
      repo: _FakeRepo(),
      fetch: ({
        double? radiusKm,
        bool includePassed = false,
        bool orPassed = false,
      }) async {
        asked.add(orPassed);
        return orPassed
            ? const Candidates(['a'], onlyPassed: true)
            : const Candidates([]);
      },
      uidOf: (c) => c,
    );
    await pumpEventQueue();
    expect(controller.state.cards, ['a']);
    expect(controller.state.onlyPassed, isTrue);

    // Passing the last one ends the deck; the top-up must not bring them back.
    await controller.swipe('a', liked: false);
    await pumpEventQueue();
    expect(controller.state.cards, isEmpty);
    expect(asked, [true, false]);

    // Nor does coming straight back to the tab.
    await controller.reloadIfFinished();
    expect(controller.state.cards, isEmpty);
  });

  test('only a like without a match is left waiting for an answer', () async {
    final cards = Future.value(['a', 'b', 'c']);
    final waiting = _controller(cards);
    expect(await waiting.swipe('a', liked: true), isTrue);
    expect(await waiting.swipe('b', liked: false), isFalse);

    final mutual = _controller(cards, matched: true);
    expect(await mutual.swipe('a', liked: true), isFalse);
    expect(mutual.state.matchedWith, 'a');
  });
}
