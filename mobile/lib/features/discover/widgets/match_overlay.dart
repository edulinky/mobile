import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/l10n_extension.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/status_bar.dart';
import '../../../core/widgets/avatar_image.dart';
import '../../profile/data/profile_repository.dart';

/// "You're connected!" — shown over either deck when a like completes a match.
class MatchOverlay extends ConsumerWidget {
  const MatchOverlay({
    super.key,
    required this.name,
    required this.avatarUrl,
    required this.onSendMessage,
    required this.onKeepSwiping,
  });

  /// The other person.
  final String name;
  final String avatarUrl;
  final VoidCallback onSendMessage;
  final VoidCallback onKeepSwiping;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // My own photo — the prototype hard-coded a stock stranger here.
    final myPhoto = ref.watch(myProfileProvider).valueOrNull?.photoUrl ?? '';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: StatusBar.lightIcons,
      child: Container(
        color: Colors.black.withValues(alpha: 0.85),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                const Spacer(flex: 2),
                const Icon(Icons.handshake_rounded, size: 56, color: AppColors.sky),
                const SizedBox(height: 20),
                Text(l10n.itsAMatch,
                    style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Text(l10n.matchSubtitle(name),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 16)),
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _avatar(myPhoto),
                    const SizedBox(width: 16),
                    const Icon(Icons.handshake_rounded, size: 32, color: AppColors.sky),
                    const SizedBox(width: 16),
                    _avatar(avatarUrl),
                  ],
                ),
                const Spacer(flex: 2),
                ElevatedButton(
                  onPressed: onSendMessage,
                  child: Text(l10n.sendMessage),
                ),
                const SizedBox(height: 12),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                  onPressed: onKeepSwiping,
                  child: Text(l10n.keepSwiping),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatar(String url) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.sky, width: 3),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 12)],
      ),
      child: ClipOval(
        child: SizedBox(
          width: 96,
          height: 96,
          // Handles the empty-url case; a user may have no photo.
          child: AvatarImage(url: url, iconSize: 40),
        ),
      ),
    );
  }
}
