import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// How visitors see a form. Nothing in it can be used; a screen reader hears
/// it as one picture with its fields.
class FormPreview extends StatelessWidget {
  const FormPreview({
    required this.text,
    required this.fields,
    required this.business,
    required this.ai,
    super.key,
  });

  final String Function(String key) text;
  final List<AskedField> fields;
  final String business;
  final bool ai;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final soft = TapishType.bodySm.copyWith(color: c.ink2);
    return Semantics(
      label: s.previewOf([for (final field in fields) field.label].join(', ')),
      container: true,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: TapishCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s3,
              children: [
                Text(
                  text('heading'),
                  style: TapishType.title.copyWith(color: c.ink),
                ),
                if (text('intro').isNotEmpty)
                  Text(
                    text('intro'),
                    style: TapishType.body.copyWith(color: c.ink),
                  ),
                for (final field in fields) _field(context, s, f, field),
                if (text('news').isNotEmpty)
                  TapishCheck(
                    label: text('news'),
                    value: false,
                    onChanged: (_) {},
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(label: text('button'), onPressed: () {}),
                ),
                Text(s.formNotice(business), style: soft),
                if (ai) Text(s.formNoticeAi, style: soft),
                if (text('note').isNotEmpty) Text(text('note'), style: soft),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(BuildContext context, Strings s, Formats f, AskedField field) {
    final c = context.colors;
    final name = field.required ? field.label : s.optionalField(field.label);
    if (field.kind == FieldKind.tick) {
      return TapishCheck(label: name, value: false, onChanged: (_) {});
    }
    final box = BoxDecoration(
      color: c.surfaceRaised,
      border: Border.all(color: c.ruleStrong),
      borderRadius: BorderRadius.circular(TapishRadius.md),
    );
    final inside = TapishType.body.copyWith(color: c.ink3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s1,
      children: [
        Text(name, style: TapishType.label.copyWith(color: c.ink)),
        if (field.help.isNotEmpty)
          Text(field.help, style: TapishType.caption.copyWith(color: c.ink2)),
        if (field.kind == FieldKind.choices)
          for (final option in field.options)
            TapishCheck(label: option, value: false, onChanged: (_) {})
        else
          Container(
            constraints: BoxConstraints(
              minHeight:
                  const {FieldKind.message, FieldKind.long}.contains(field.kind)
                  ? 96
                  : TapishSize.field,
            ),
            padding: const EdgeInsets.all(TapishSpace.s3),
            decoration: box,
            child: Text(switch (field) {
              AskedField(kind: FieldKind.budget, :final ranges)
                  when ranges.isNotEmpty =>
                budgetRange(s, f, ranges.first, field.currency!),
              AskedField(:final options) when options.isNotEmpty =>
                options.first,
              _ => '',
            }, style: inside),
          ),
      ],
    );
  }
}
