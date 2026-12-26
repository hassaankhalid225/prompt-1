import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The terms and the privacy policy on the website. Nothing while they are not
/// in force.
class LegalLinks extends ConsumerWidget {
  const LegalLinks({super.key, this.note});

  /// What a person agrees to by the button near these links.
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final site = ref.watch(legalSiteProvider);
    if (site == null) return const SizedBox.shrink();
    final s = Strings.of(context);
    Widget link(String label, String page) => TapishButton(
      label: label,
      kind: ButtonKind.ghost,
      onPressed: () => ref.read(openLinkProvider)(site.resolve(page)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (note != null)
          Text(
            note!,
            style: TapishType.caption.copyWith(color: context.colors.ink2),
          ),
        Wrap(
          children: [
            link(s.legalTerms, '/terms'),
            link(s.legalPrivacy, '/privacy'),
          ],
        ),
      ],
    );
  }
}
