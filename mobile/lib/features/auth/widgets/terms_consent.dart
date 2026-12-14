import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/extensions/l10n_extension.dart';
import '../../../core/theme/app_theme.dart';
import '../../settings/widgets/account_actions.dart';

/// "I'm 18 or over and agree to the Terms of Service and Privacy Policy."
///
/// Starts unticked: consent has to be an action, not a default. Tapping the
/// text ticks the box too, except on the two links, which open the documents.
class TermsConsent extends StatefulWidget {
  const TermsConsent({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<TermsConsent> createState() => _TermsConsentState();
}

class _TermsConsentState extends State<TermsConsent> {
  late final _terms = TapGestureRecognizer()
    ..onTap = () => openTerms(context);
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => openPrivacyPolicy(context);

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  /// Turns the two document names inside the translated sentence into links, so
  /// a translation can put them in any order.
  List<InlineSpan> _spans() {
    final l10n = context.l10n;
    final links = {l10n.termsOfService: _terms, l10n.privacyPolicy: _privacy};
    final sentence = l10n.termsConsent(l10n.termsOfService, l10n.privacyPolicy);
    final spans = <InlineSpan>[];
    sentence.splitMapJoin(
      RegExp(links.keys.map(RegExp.escape).join('|')),
      onMatch: (m) {
        spans.add(TextSpan(
          text: m[0],
          recognizer: links[m[0]],
          style: const TextStyle(
              color: AppColors.skyDeeper, fontWeight: FontWeight.w600),
        ));
        return '';
      },
      onNonMatch: (text) {
        spans.add(TextSpan(text: text));
        return '';
      },
    );
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => widget.onChanged(!widget.value),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Checkbox(
            value: widget.value,
            onChanged: (v) => widget.onChanged(v ?? false),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text.rich(
                TextSpan(children: _spans()),
                style: const TextStyle(
                    fontSize: 13.5, height: 1.4, color: AppColors.text2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
