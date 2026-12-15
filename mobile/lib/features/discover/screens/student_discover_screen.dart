import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/teacher_card_model.dart';
import '../providers/swipe_controller.dart';
import '../widgets/deck_empty_state.dart';
import '../widgets/deck_visibility.dart';
import '../widgets/like_sent_snack.dart';
import '../widgets/match_overlay.dart';
import '../widgets/only_passed_note.dart';
import '../widgets/swipe_card.dart';
import '../widgets/quota_banner.dart';
import '../../../core/widgets/bottom_nav.dart';
import '../../notifications/widgets/activity_bell.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/extensions/l10n_extension.dart';

class StudentDiscoverScreen extends ConsumerWidget {
  const StudentDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(teacherDeckProvider);
    final controller = ref.read(teacherDeckProvider.notifier);

    // A rejected swipe (quota exhausted) surfaces here — the card was already
    // put back by the controller, so this is the only thing left to say.
    ref.listen<String?>(teacherDeckProvider.select((s) => s.error), (_, error) {
      if (error == null) return;
      final message = error == kDeckGenericError ? l10n.errorGeneric : error;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      controller.clearError();
    });

    Future<void> swipe(TeacherCardModel card, bool liked) async {
      final pending = await controller.swipe(card, liked: liked);
      if (pending && context.mounted) showLikeSentSnack(context);
    }

    // Connect and Pass on the profile come back as the answer for its card.
    Future<void> openProfile(TeacherCardModel card) async {
      final liked = await context.push<bool>('/profile/${card.uid}');
      if (liked != null) await swipe(card, liked);
    }

    final cards = state.cards;
    return Scaffold(
      backgroundColor: AppColors.skyBg,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _topBar(context, l10n, state),
                if (state.onlyPassed && cards.isNotEmpty)
                  const OnlyPassedNote(),
                Expanded(
                  child: DeckVisibility(
                    onShown: controller.reloadIfFinished,
                    child: _swipeArea(
                        context, ref, l10n, state, swipe, openProfile),
                  ),
                ),
                _actionButtons(context, cards, swipe, openProfile),
                const BottomNav(currentIndex: 0),
              ],
            ),
          ),
          if (state.matchedWith != null)
            MatchOverlay(
              name: state.matchedWith!.name,
              avatarUrl: state.matchedWith!.avatarUrl,
              onSendMessage: () {
                final matched = state.matchedWith!;
                final matchId = state.matchId;
                controller.dismissMatch();
                context.push('/student/chat', extra: {
                  'matchId': matchId ?? '',
                  'otherName': matched.name,
                  'otherAvatarUrl': matched.avatarUrl,
                  'otherUid': matched.uid,
                });
              },
              onKeepSwiping: controller.dismissMatch,
            ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, dynamic l10n, SwipeState<TeacherCardModel> state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(l10n.discoverTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800, color: AppColors.text)),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              if (state.quota.isLoaded && !state.quota.unlimited)
                QuotaBanner(
                  remaining: state.quota.remaining,
                  total: state.quota.primary.limit + state.quota.discovery.limit,
                ),
              const SizedBox(width: 10),
              const ActivityBell(role: NavRole.student),
            ],
          ),
        ],
      ),
    );
  }

  Widget _swipeArea(
    BuildContext context,
    WidgetRef ref,
    dynamic l10n,
    SwipeState<TeacherCardModel> state,
    void Function(TeacherCardModel, bool) swipe,
    void Function(TeacherCardModel) openProfile,
  ) {
    if (state.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final cards = state.cards;
    if (cards.isEmpty) {
      return DeckEmptyState(
        radiusKm: state.radiusKm,
        canSearchWider: state.canSearchWider,
        onRefresh: () => ref.read(teacherDeckProvider.notifier).refresh(),
        onSearchWider: () =>
            ref.read(teacherDeckProvider.notifier).searchWider(),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Render back-to-front so the top card (index 0) paints last.
          for (int i = (cards.length - 1).clamp(0, 2); i >= 0; i--)
            SwipeCard(
              key: ValueKey(cards[i].uid),
              teacher: cards[i],
              isTop: i == 0,
              stackOffset: i,
              onSwiped: (liked) => swipe(cards[i], liked),
              onBlocked: () => ref
                  .read(teacherDeckProvider.notifier)
                  .removeCard(cards[i].uid),
              onTap: () => openProfile(cards[i]),
            ),
        ],
      ),
    );
  }

  Widget _actionButtons(
    BuildContext context,
    List<TeacherCardModel> cards,
    void Function(TeacherCardModel, bool) swipe,
    void Function(TeacherCardModel) openProfile,
  ) {
    final top = cards.isEmpty ? null : cards.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 0, 40, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ActionButton(
            icon: Icons.close_rounded,
            color: AppColors.error,
            size: 52,
            onTap: top == null ? null : () => swipe(top, false),
          ),
          _ActionButton(
            icon: Icons.info_outline_rounded,
            color: AppColors.skyDark,
            size: 40,
            onTap: top == null
                ? null
                : () => openProfile(top),
          ),
          _ActionButton(
            icon: Icons.thumb_up_rounded,
            color: Colors.green,
            size: 52,
            onTap: top == null ? null : () => swipe(top, true),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.color, required this.size, this.onTap});

  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Icon(icon, color: color, size: size * 0.5),
      ),
    );
  }
}
