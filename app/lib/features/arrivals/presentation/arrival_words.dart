import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String wayProblem(Strings s, SyncFailure failure) => switch (failure) {
  WayRefused(why: 'plan') => s.wayPlan,
  WayRefused(why: 'most') => s.wayMost,
  WayRefused(why: 'name_and_email') => s.formNeedsBoth,
  WayRefused(why: 'options' || 'label') => s.formFieldBad,
  WayRefused(why: 'text') => s.formTextBad,
  WayRefused(why: 'link') => s.httpsBad,
  WayRefused(why: 'email') => s.emailInvalid,
  WayRefused(why: 'again') => s.senderAgain,
  WayRefused(why: 'day') => s.importDay,
  WayRefused(why: 'late') => s.importLate,
  NoConnection() => s.wayOffline,
  _ => s.somethingWrong,
};

String fieldKindWord(Strings s, FieldKind kind) => switch (kind) {
  FieldKind.name => s.nameWord,
  FieldKind.email => s.email,
  FieldKind.phone => s.askPhone,
  FieldKind.company => s.company,
  FieldKind.website => s.askWebsite,
  FieldKind.service => s.askService,
  FieldKind.budget => s.askBudget,
  FieldKind.timeline => s.askTimeline,
  FieldKind.message => s.askMessage,
  FieldKind.text => s.askShort,
  FieldKind.long => s.askLong,
  FieldKind.choice => s.askChoice,
  FieldKind.choices => s.askChoices,
  FieldKind.number => s.askNumber,
  FieldKind.date => s.askDate,
  FieldKind.tick => s.askTick,
};

String formStateWord(Strings s, FormStatus state) => switch (state) {
  FormStatus.draft => s.formDraft,
  FormStatus.live => s.formLive,
  FormStatus.paused => s.formPaused,
};

String heldWhy(Strings s, HeldItem item) => switch (item.reason) {
  HeldReason.sender => s.heldSender,
  HeldReason.marketplace => s.heldMarketplace(item.site ?? item.sender),
  HeldReason.gmail => s.heldGmail,
  HeldReason.spam => s.heldSpam,
  HeldReason.busy => s.heldBusy,
};

String mailResult(Strings s, String result) => switch (result) {
  'added' => s.mailAdded,
  'held' => s.mailHeld,
  'automatic' => s.mailAutomatic,
  'empty' => s.mailEmpty,
  'spam' => s.mailSpam,
  'full' => s.mailFull,
  _ => s.mailDeleted,
};

String hookResult(Strings s, String result) => switch (result) {
  'created' => s.mailAdded,
  'duplicate_request' => s.hookTwice,
  'test_ok' => s.hookTest,
  'unauthorized' => s.hookUnsignedRefused,
  'signature_reused' => s.hookReused,
  'invalid' => s.hookInvalid,
  'endpoint_off' => s.hookWasOff,
  'plan_required' => s.hookNoPlan,
  'too_large' => s.hookLarge,
  _ => s.hookBadJson,
};

/// A notice about leads that arrived.
String leadNotice(Strings s, String words) {
  final at = words.indexOf(':');
  final (what, rest) = at < 0
      ? (words, '')
      : (words.substring(0, at), words.substring(at + 1));
  return switch (what) {
    'new' => s.noticeNewLead(rest),
    'hot' => s.noticeHotLead(rest),
    'board' => s.noticeBoard(rest),
    'held' => s.noticeHeld(rest),
    'mails' => s.noticeMails,
    'forms' => s.noticeForms,
    _ => words,
  };
}

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showTapishSnack(context, Strings.of(context).copied);
}

/// Runs a change of the ways and says so when it did not work.
Future<bool> tryWay(BuildContext context, Future<void> change) async {
  try {
    await change;
    return true;
  } on SyncFailure catch (failure) {
    if (context.mounted) {
      showTapishSnack(context, wayProblem(Strings.of(context), failure));
    }
    return false;
  }
}

/// "The plan does not have this", with the way to the plans.
class PlanBanner extends StatelessWidget {
  const PlanBanner(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => TapishBanner(
    title: title,
    icon: TapishIcons.lock,
    action: TapishButton(
      label: Strings.of(context).planSee,
      kind: ButtonKind.secondary,
      onPressed: () => context.go(Routes.plans),
    ),
  );
}

/// The page of one way: it asks the server, and says when that fails.
class WayPage extends ConsumerWidget {
  const WayPage({
    required this.title,
    required this.builder,
    super.key,
    this.text,
    this.backTo = Routes.capture,
    this.backLabel,
    this.maxWidth = 640,
  });

  final String title;
  final String? text;
  final String backTo;
  final String? backLabel;
  final double maxWidth;
  final List<Widget> Function(LeadWays ways) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final found = ref.watch(waysProvider);
    return SettingsPage(
      title: title,
      text: text,
      backTo: backTo,
      backLabel: backLabel ?? (backTo == Routes.capture ? s.wayBack : null),
      maxWidth: maxWidth,
      children: switch (found) {
        AsyncValue(:final value?) => builder(value),
        AsyncError() => [
          StateMessage(
            title: s.couldNotLoad,
            action: s.tryAgain,
            onAction: () => ref.invalidate(waysProvider),
          ),
        ],
        _ => [ListSkeleton(label: s.startLoading)],
      },
    );
  }
}

/// A value that is made to be copied, such as an address.
class CopyLine extends StatelessWidget {
  const CopyLine({required this.label, required this.text, super.key});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: TapishSpace.s2,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TapishType.caption.copyWith(color: c.ink2)),
              SelectableText(
                text,
                style: TapishType.body.copyWith(color: c.ink),
              ),
            ],
          ),
        ),
        TapishIconButton(
          icon: TapishIcons.copy,
          label: Strings.of(context).copyValue(label),
          onPressed: () => copyText(context, text),
        ),
      ],
    );
  }
}

/// Something to paste into a program.
class CodeBlock extends StatelessWidget {
  const CodeBlock(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s2,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(TapishSpace.s3),
          decoration: BoxDecoration(
            color: c.bg2,
            borderRadius: BorderRadius.circular(TapishRadius.md),
          ),
          child: SelectableText(
            text,
            style: TapishType.caption.copyWith(color: c.ink),
          ),
        ),
        TapishButton(
          label: s.hookCopyExample,
          icon: TapishIcons.copy,
          kind: ButtonKind.ghost,
          onPressed: () => copyText(context, text),
        ),
      ],
    );
  }
}

/// A budget range as visitors and the owner read it.
String budgetRange(Strings s, Formats f, BudgetRange range, String currency) =>
    rangeWords(f, range, currency, upTo: s.rangeUpTo, orMore: s.rangeOrMore);

/// Asks before something that cannot be taken back.
Future<bool> confirmWay(
  BuildContext context,
  String title,
  String text,
  String action,
) async =>
    await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: title,
        text: text,
        actions: [
          TapishButton(
            label: Strings.of(context).cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: action,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ) ??
    false;
