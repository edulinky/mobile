import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/extensions/l10n_extension.dart';
import '../../../core/purchases/purchase_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_controller.dart';
import '../../premium/screens/premium_screen.dart' show kPrivacyUrl, kTermsUrl;

/// The Account-section actions shared by all three settings screens, so each
/// one exists exactly once (like `confirmSignOut`).

const kSupportEmail = 'support@edulinky.com';

Future<void> openPrivacyPolicy(BuildContext context) =>
    _open(context, Uri.parse(kPrivacyUrl));

Future<void> openTerms(BuildContext context) =>
    _open(context, Uri.parse(kTermsUrl));

Future<void> openSupport(BuildContext context) =>
    _open(context, Uri(scheme: 'mailto', path: kSupportEmail));

Future<void> _open(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  final error = context.l10n.errOpenLink;
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication)
      .catchError((_) => false);
  if (!ok) messenger.showSnackBar(SnackBar(content: Text(error)));
}

/// Deletes the account, after confirming. Required in-app by App Store
/// Guideline 5.1.1(v).
///
/// As with sign-out there is no navigation here: once the account is gone,
/// `authStateProvider` emits null and the router sends the user to `/`.
Future<void> confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.deleteAccountTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.deleteAccountBody),
          const SizedBox(height: 12),
          // A store subscription outlives the account — the user would keep
          // being charged for an account that no longer exists.
          Text(l10n.deleteAccountSubscriptionNote,
              style: const TextStyle(fontSize: 13, color: AppColors.text2)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.deleteAccountConfirmBtn,
              style: const TextStyle(
                  color: AppColors.error, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox(
                width: 22, height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(width: 16),
            Expanded(child: Text(l10n.deletingAccount)),
          ],
        ),
      ),
    ),
  );

  final repo = ref.read(authRepositoryProvider);
  final bool deleted;
  try {
    deleted = await repo.deleteAccount();
  } catch (e) {
    debugPrint('[settings] deleteAccount failed: $e');
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(l10n.errDeleteAccount)));
    return;
  }
  navigator.pop();
  if (!deleted) return; // cancelled the Apple sheet

  // The Auth user, and the push tokens on its user doc, are already gone
  // server-side; this clears local state so the next person on the phone
  // starts clean.
  await PurchaseService.signOut();
  await repo.signOut();
}
