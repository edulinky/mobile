import 'package:flutter/material.dart';
import '../constants/subjects.dart';
import '../extensions/l10n_extension.dart';
import '../theme/app_theme.dart';

/// A single-subject field: tap to open a searchable list of the presets, or
/// type your own.
///
/// The presets exist because a subject is **matched as a string** across users —
/// a teacher only sees job cards in the subjects they teach, so an institution
/// that types "Maths" where the teachers all wrote "Mathematics" reaches nobody
/// and never finds out why. The list makes the common spelling the easy one:
/// whatever you type, matching presets are listed first, and your own spelling
/// is offered last ("Use …").
///
/// That last row is the long tail (IELTS, Music Theory, a local curriculum
/// subject) — a form that refuses the real answer is worse than one that risks
/// a typo.
///
/// The [controller] stays the single source of truth — the caller reads
/// `controller.text` exactly as it did when this was a bare TextFormField.
class SubjectPickerField extends StatelessWidget {
  const SubjectPickerField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _SubjectSearchSheet(current: controller.text.trim()),
    );
    if (picked != null) controller.text = picked;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final text = value.text.trim();
        return InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(14),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Icons.menu_book_outlined),
              suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
            ),
            child: Text(
              text.isEmpty ? (hint ?? '') : text,
              style: TextStyle(
                fontSize: 16,
                color: text.isEmpty ? AppColors.text3 : AppColors.text,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SubjectSearchSheet extends StatefulWidget {
  const _SubjectSearchSheet({required this.current});

  final String current;

  @override
  State<_SubjectSearchSheet> createState() => _SubjectSearchSheetState();
}

class _SubjectSearchSheetState extends State<_SubjectSearchSheet> {
  final _queryCtrl = TextEditingController();

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  /// The preset spelled like [text], ignoring case — so typing "mathematics"
  /// saves "Mathematics", not a second spelling of the same subject.
  String? _presetFor(String text) {
    final t = text.toLowerCase();
    for (final s in kSubjectPresets) {
      if (s.toLowerCase() == t) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final query = _queryCtrl.text.trim();
    final q = query.toLowerCase();
    final matches = [
      for (final s in kSubjectPresets)
        if (s.toLowerCase().contains(q)) s,
    ];
    final exact = _presetFor(query);

    return SizedBox(
      // Tall enough to show the list above the keyboard.
      height: MediaQuery.of(context).size.height * 0.75,
      child: Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _queryCtrl,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: l10n.subjectSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
                onChanged: (_) => setState(() {}),
                // Enter takes an exact or only match. It never saves a partial
                // query like "Math" as a new subject — that has to be chosen
                // on purpose from the "Use …" row.
                onSubmitted: (_) {
                  final pick =
                      exact ?? (matches.length == 1 ? matches.first : null);
                  if (pick != null) Navigator.of(context).pop(pick);
                },
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  for (final s in matches)
                    ListTile(
                      title: Text(s),
                      trailing: s == widget.current
                          ? const Icon(Icons.check_rounded,
                              color: AppColors.skyDark)
                          : null,
                      onTap: () => Navigator.of(context).pop(s),
                    ),
                  if (query.isNotEmpty && exact == null)
                    ListTile(
                      leading: const Icon(Icons.add_rounded,
                          color: AppColors.skyDark),
                      title: Text(l10n.subjectUseCustom(query)),
                      onTap: () => Navigator.of(context).pop(query),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
