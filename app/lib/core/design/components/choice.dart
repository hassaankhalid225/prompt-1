import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A list to pick one thing from, with a search when it is long. Returns the
/// key of what was picked.
class ChoiceDialog<T extends Object> extends StatefulWidget {
  const ChoiceDialog({
    required this.title,
    required this.options,
    super.key,
    this.searchLabel,
    this.nothing,
  });

  final String title;
  final Map<T, String> options;

  /// Null for a short list.
  final String? searchLabel;

  /// Shown when the search finds nothing.
  final String? nothing;

  @override
  State<ChoiceDialog<T>> createState() => _ChoiceDialogState<T>();
}

class _ChoiceDialogState<T extends Object> extends State<ChoiceDialog<T>> {
  String _typed = '';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final search = widget.searchLabel;
    // The names of time zones have "_" where a person types a space.
    String plain(String text) => text.toLowerCase().replaceAll('_', ' ');
    final typed = plain(_typed.trim());
    final rows = [
      for (final option in widget.options.entries)
        if (plain(option.value).contains(typed)) option,
    ];
    Widget row(MapEntry<T, String> option) => MenuRow(
      label: option.value,
      onPressed: () => Navigator.pop(context, option.key),
    );
    return TapishDialog(
      title: widget.title,
      actions: [
        TapishButton(
          label: s.goBack,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          if (search == null)
            ...rows.map(row)
          else ...[
            TapishField(
              label: search,
              hint: search,
              showLabel: false,
              icon: TapishIcons.search,
              onChanged: (typed) => setState(() => _typed = typed),
            ),
            SizedBox(
              height: 280,
              child: rows.isEmpty
                  ? Align(
                      alignment: AlignmentDirectional.topStart,
                      child: Text(widget.nothing!, style: TapishType.body),
                    )
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (_, i) => row(rows[i]),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A field whose value is picked from a list.
class ChoiceField<T extends Object> extends StatelessWidget {
  const ChoiceField({
    required this.label,
    required this.value,
    required this.options,
    required this.onPicked,
    super.key,
    this.searchLabel,
    this.nothing,
    this.unset,
    this.help,
  });

  final String label;

  /// Null shows [unset], or "Not set".
  final T? value;
  final Map<T, String> options;

  /// Null when it cannot be changed now.
  final ValueChanged<T>? onPicked;
  final String? searchLabel;
  final String? nothing;
  final String? unset;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = options[value] ?? unset ?? Strings.of(context).notSet;
    final picked = onPicked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s1h,
      children: [
        ExcludeSemantics(
          child: Text(label, style: TapishType.label.copyWith(color: c.ink)),
        ),
        Pressable(
          label: '$label, $shown',
          excludeChild: true,
          onPressed: picked == null
              ? null
              : () async {
                  final key = await showTapishDialog<T>(
                    context,
                    (_) => ChoiceDialog(
                      title: label,
                      options: options,
                      searchLabel: searchLabel,
                      nothing: nothing,
                    ),
                  );
                  if (key != null && key != value) picked(key);
                },
          builder: (context, state) => Container(
            constraints: const BoxConstraints(minHeight: TapishSize.touch),
            padding: const EdgeInsets.symmetric(
              horizontal: TapishSpace.s3,
              vertical: TapishSpace.s2,
            ),
            decoration: BoxDecoration(
              color: state.disabled
                  ? c.disabledFill
                  : Color.alphaBlend(stateLayer(c, state), c.surfaceRaised),
              border: Border.all(
                color: state.disabled ? c.disabledRule : c.ruleStrong,
              ),
              borderRadius: BorderRadius.circular(TapishRadius.md),
            ),
            child: Row(
              spacing: TapishSpace.s2,
              children: [
                Expanded(
                  child: Text(
                    shown,
                    style: TapishType.body.copyWith(
                      color: state.disabled ? c.inkDisabled : c.ink,
                    ),
                  ),
                ),
                TapishIcon(
                  TapishIcons.chevronDown,
                  color: state.disabled ? c.inkDisabled : c.ink2,
                ),
              ],
            ),
          ),
        ),
        if (help != null)
          Text(help!, style: TapishType.caption.copyWith(color: c.ink3)),
      ],
    );
  }
}
