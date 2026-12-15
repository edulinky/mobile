import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/discover_repository.dart';
import '../models/student_card_model.dart';
import '../models/teacher_card_model.dart';
import '../../auth/providers/auth_controller.dart';

/// Fetches a batch of candidates.
typedef Fetch<T> = Future<Candidates<T>> Function({
  double? radiusKm,
  bool includePassed,
  bool orPassed,
});

/// Stored in [SwipeState.error] when the failure is not a server error with a
/// human message. The screen swaps it for a localised string — the controller
/// has no `BuildContext`/l10n of its own. Anything else in `error` is already a
/// user-facing server message.
const kDeckGenericError = '\u0000deck-generic';

/// A safe, user-facing message for a deck failure. Server errors (`HttpsError`)
/// arrive as [FirebaseFunctionsException] whose `message` is already the copy we
/// want; everything else — and, crucially, the raw `[code] …` / stack-trace
/// string from `'$e'` — collapses to the generic sentinel.
String friendlyDeckError(Object e) {
  if (e is FirebaseFunctionsException) {
    final m = e.message;
    if (m != null && m.trim().isNotEmpty) return m;
  }
  return kDeckGenericError;
}

@immutable
class SwipeState<T> {
  const SwipeState({
    this.cards = const [],
    this.onlyPassed = false,
    this.quota = SwipeQuota.empty,
    this.loading = true,
    this.error,
    this.matchedWith,
    this.matchId,
    this.radiusKm = 50,
    this.canSearchWider = true,
  });

  final List<T> cards;

  /// The deck holds people passed on before, because there was no one new. The
  /// screen says so, or it would look as if passing had not worked.
  final bool onlyPassed;
  final SwipeQuota quota;
  final bool loading;
  final String? error;

  /// Current search radius, shown in the empty state.
  final double radiusKm;
  final bool canSearchWider;

  /// Set when a swipe completed a mutual like — drives the match overlay.
  final T? matchedWith;
  final String? matchId;

  SwipeState<T> copyWith({
    List<T>? cards,
    bool? onlyPassed,
    SwipeQuota? quota,
    bool? loading,
    String? error,
    bool clearError = false,
    T? matchedWith,
    String? matchId,
    bool clearMatch = false,
    double? radiusKm,
    bool? canSearchWider,
  }) {
    return SwipeState<T>(
      cards: cards ?? this.cards,
      onlyPassed: onlyPassed ?? this.onlyPassed,
      quota: quota ?? this.quota,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      matchedWith: clearMatch ? null : (matchedWith ?? this.matchedWith),
      matchId: clearMatch ? null : (matchId ?? this.matchId),
      radiusKm: radiusKm ?? this.radiusKm,
      canSearchWider: canSearchWider ?? this.canSearchWider,
    );
  }
}

/// Owns a swipe deck: prefetching, optimistic removal, quota, match overlay.
///
/// Generic over the card type because the engine is identical for both decks —
/// the server decides *who* you see from your own role, so a Student swiping
/// Teachers and a Teacher swiping Students run the exact same logic.
class SwipeController<T> extends StateNotifier<SwipeState<T>> {
  SwipeController({
    required DiscoverRepository repo,
    required Fetch<T> fetch,
    required String Function(T) uidOf,
  })  : _repo = repo,
        _fetch = fetch,
        _uidOf = uidOf,
        super(SwipeState<T>()) {
    load();
  }

  final DiscoverRepository _repo;
  final Fetch<T> _fetch;
  final String Function(T) _uidOf;

  /// How far discovery looks. Widened by "Search wider" when the deck runs dry —
  /// in a small market, "nobody within 50 km" is the likeliest reason it did.
  static const _radiusSteps = <double>[50, 100, 200, 500];
  int _radiusStep = 0;

  double get radiusKm => _radiusSteps[_radiusStep];
  bool get canSearchWider => _radiusStep < _radiusSteps.length - 1;

  /// Refetch in the background once the deck runs this low.
  static const _refetchThreshold = 3;
  bool _fetching = false;

  /// Swiped this session. The server excludes these too, but a prefetch that
  /// overlaps an in-flight swipe could still see stale data — and a card coming
  /// back after you swiped it is the worst bug in a swipe deck.
  final Set<String> _swiped = {};

  /// When the deck was last loaded; see [reloadIfFinished].
  DateTime? _loadedAt;
  static const _finishedReloadAfter = Duration(minutes: 10);

  Future<void> load({bool includePassed = false}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      // Alongside, not after: the cards are what people are waiting for.
      unawaited(_refreshQuota());
      final batch = await _fetch(
        radiusKm: radiusKm,
        includePassed: includePassed,
        orPassed: true,
      );
      _loadedAt = DateTime.now();
      // Replaced while loading (another account, or a fresh deck was asked
      // for): there is nothing left to update.
      if (!mounted) return;
      // A refresh that re-shows passes must forget that we swiped them, or the
      // local guard below would filter them straight back out.
      if (includePassed || batch.onlyPassed) _swiped.clear();
      state = state.copyWith(
        cards: batch.cards,
        onlyPassed: batch.onlyPassed,
        loading: false,
        radiusKm: radiusKm,
        canSearchWider: canSearchWider,
      );
    } catch (e, st) {
      debugPrint('deck load failed: $e\n$st');
      if (!mounted) return;
      state = state.copyWith(loading: false, error: friendlyDeckError(e));
    }
  }

  /// "Refresh" at the end of the deck: re-fetch, and bring back everyone the
  /// user PASSED. People they LIKED stay gone — that like is already pending, or
  /// is a match.
  Future<void> refresh() => load(includePassed: true);

  /// Called when Discover comes back on screen. A deck that was finished a
  /// while ago is loaded again, as it is on opening the app. Not at once, or
  /// switching tabs would bring back people passed a moment earlier.
  Future<void> reloadIfFinished() async {
    final loadedAt = _loadedAt;
    if (state.loading || state.cards.isNotEmpty || loadedAt == null) return;
    if (DateTime.now().difference(loadedAt) < _finishedReloadAfter) return;
    await load();
  }

  /// Widen the search radius one step and reload.
  Future<void> searchWider() async {
    if (!canSearchWider) return;
    _radiusStep++;
    await load(includePassed: true);
  }

  /// Tops the deck up without a spinner — the user keeps swiping meanwhile.
  Future<void> _prefetch() async {
    if (_fetching) return;
    _fetching = true;
    try {
      final more = await _fetch(radiusKm: radiusKm);
      if (!mounted) return;
      final known = state.cards.map(_uidOf).toSet()..addAll(_swiped);
      final fresh = more.cards.where((c) => !known.contains(_uidOf(c))).toList();
      if (fresh.isNotEmpty) {
        state = state.copyWith(
            cards: [...state.cards, ...fresh], onlyPassed: false);
      }
    } catch (_) {
      // A failed top-up is not worth interrupting the user for; the next swipe
      // tries again.
    } finally {
      _fetching = false;
    }
  }

  /// Optimistic: the card leaves immediately and the server call runs after. If
  /// the server rejects it (quota exhausted) the card goes back — the user must
  /// not lose a profile they never actually spent a swipe on.
  ///
  /// Returns true when this was a like that is now waiting for an answer, so
  /// the screen can say so; a match has its own overlay.
  Future<bool> swipe(T card, {required bool liked}) async {
    final previous = state.cards;
    final uid = _uidOf(card);
    _swiped.add(uid);
    state = state.copyWith(
      cards: previous.where((c) => _uidOf(c) != uid).toList(),
    );

    final bool pending;
    try {
      final result = await _repo.recordSwipe(targetId: uid, liked: liked);
      pending = liked && !result.matched;
      if (!mounted) return pending;
      if (result.matched) {
        state = state.copyWith(matchedWith: card, matchId: result.matchId);
      }
    } catch (e) {
      if (!mounted) return false;
      // The swipe did not happen — put the card back and let them retry.
      _swiped.remove(uid);
      state = state.copyWith(cards: previous, error: friendlyDeckError(e));
      return false;
    }

    // Top up only AFTER the server has recorded the swipe. Prefetching
    // concurrently raced it: getCandidates would run before the swipe existed,
    // not know to exclude this person, and hand them back — so the card the user
    // just swiped reappeared, and they swiped it again.
    if (state.cards.length <= _refetchThreshold) {
      unawaited(_prefetch());
    }

    if (liked) unawaited(_refreshQuota());
    return pending;
  }

  /// The quota moved; re-read it rather than guessing which bucket was hit.
  Future<void> _refreshQuota() async {
    try {
      final quota = await _repo.getQuota();
      if (mounted) state = state.copyWith(quota: quota);
    } catch (_) {
      /* banner just stays stale */
    }
  }

  /// Pull someone out of the deck now — used when they are blocked. The server
  /// already excludes them from the next fetch, but the card they are looking at
  /// is in memory, and leaving a blocked person on screen is exactly the thing
  /// blocking is supposed to prevent.
  void removeCard(String uid) {
    _swiped.add(uid); // never re-added by a prefetch
    state = state.copyWith(
      cards: state.cards.where((c) => _uidOf(c) != uid).toList(),
    );
  }

  void dismissMatch() => state = state.copyWith(clearMatch: true);
  void clearError() => state = state.copyWith(clearError: true);
}

/// Throws away the deck of [role], so it loads again. For a notification that
/// promises someone the deck on screen was loaded too early to include.
void reloadDeck(void Function(ProviderOrFamily) invalidate, String? role) =>
    invalidate(role == 'teacher' ? studentDeckProvider : teacherDeckProvider);

/// Student's deck — teachers.
final teacherDeckProvider = StateNotifierProvider<SwipeController<TeacherCardModel>,
    SwipeState<TeacherCardModel>>((ref) {
  // A fresh deck per account — never the previous user's cards or quota.
  ref.watch(currentUidProvider);
  final repo = ref.watch(discoverRepositoryProvider);
  return SwipeController<TeacherCardModel>(
    repo: repo,
    fetch: repo.getTeacherCandidates,
    uidOf: (c) => c.uid,
  );
});

/// Teacher's deck — students.
final studentDeckProvider = StateNotifierProvider<SwipeController<StudentCardModel>,
    SwipeState<StudentCardModel>>((ref) {
  ref.watch(currentUidProvider);
  final repo = ref.watch(discoverRepositoryProvider);
  return SwipeController<StudentCardModel>(
    repo: repo,
    fetch: repo.getStudentCandidates,
    uidOf: (c) => c.uid,
  );
});
