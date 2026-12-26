import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/calendar/data/calendar.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Where visitors find a form. Null when the app does not know its site.
String? formAddress(WidgetRef ref, LeadForm form) {
  final site = ref.watch(demoProvider) ? 'https://demo.example' : siteAddress();
  return site == null ? null : '$site/f/${form.key}';
}

/// The fields of a new form.
Json newForm(Strings s, String business) => {
  'heading': s.formHeadingNew(business),
  'button': s.formButtonNew,
  'thanks_title': s.formThanksNew,
  'thanks': s.formThanksTextNew,
  'fields': [
    for (final (id, kind, label) in [
      ('name', FieldKind.name, s.nameWord),
      ('email', FieldKind.email, s.email),
      ('message', FieldKind.message, s.askMessage),
    ])
      {'id': id, 'kind': kind.name, 'label': label, 'required': true},
  ],
};

/// FORM-01.
class FormsScreen extends ConsumerStatefulWidget {
  const FormsScreen({super.key});

  @override
  ConsumerState<FormsScreen> createState() => _FormsScreenState();
}

class _FormsScreenState extends ConsumerState<FormsScreen> {
  bool _busy = false;

  Future<void> _new() async {
    final s = Strings.of(context);
    final workspace = ref.read(myWorkspaceProvider).requireValue;
    setState(() => _busy = true);
    try {
      final made = await ref
          .read(waysProvider.notifier)
          .form(
            'new',
            data: {'name': s.formNameNew, 'draft': newForm(s, workspace.name)},
          );
      if (mounted) context.go(Routes.leadForm(made.id));
    } on SyncFailure catch (failure) {
      if (mounted) showTapishSnack(context, wayProblem(s, failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final manages = ref.watch(myWorkspaceProvider).value?.manages ?? true;
    return WayPage(
      title: s.waysForms,
      text: s.formsText,
      builder: (ways) {
        final full = ways.plan == PlanName.free && ways.forms.isNotEmpty;
        return [
          for (final form in ways.forms)
            _FormCard(form, manages: manages, formats: f),
          if (full && manages)
            PlanBanner(s.formsPlan)
          else if (manages)
            OnlineButton(label: s.formNew, busy: _busy, onPressed: _new)
          else if (ways.forms.isEmpty)
            StateMessage(icon: TapishIcons.form, title: s.formsNone),
        ];
      },
    );
  }
}

class _FormCard extends ConsumerWidget {
  const _FormCard(this.form, {required this.manages, required this.formats});

  final LeadForm form;
  final bool manages;
  final Formats formats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final address = formAddress(ref, form);
    final demo = ref.watch(demoProvider);
    final last = form.lastAt;
    return TapishCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          Text(form.name, style: TapishType.headingSm.copyWith(color: c.ink)),
          Text(
            [
              formStateWord(s, form.state),
              s.formEntries(form.entries),
              if (last != null)
                s.lastAt(
                  momentWords(s, formats, last.toLocal(), DateTime.now()),
                ),
            ].join(' · '),
            style: TapishType.bodySm.copyWith(color: c.ink2),
          ),
          if (form.published && address != null)
            CopyLine(label: s.formLink, text: address),
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              if (manages)
                TapishButton(
                  label: s.formOpen,
                  icon: TapishIcons.edit,
                  kind: ButtonKind.secondary,
                  onPressed: () => context.go(Routes.leadForm(form.id)),
                ),
              if (form.published && address != null && !demo)
                TapishButton(
                  label: s.openPage,
                  icon: TapishIcons.external,
                  kind: ButtonKind.ghost,
                  onPressed: () =>
                      ref.read(openLinkProvider)(Uri.parse(address)),
                ),
              if (manages && form.published)
                TapishButton(
                  label: form.state == FormStatus.live
                      ? s.formPause
                      : s.formResume,
                  kind: ButtonKind.ghost,
                  onPressed: () => tryWay(
                    context,
                    ref
                        .read(waysProvider.notifier)
                        .form(
                          form.state == FormStatus.live ? 'pause' : 'resume',
                          id: form.id,
                        ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
