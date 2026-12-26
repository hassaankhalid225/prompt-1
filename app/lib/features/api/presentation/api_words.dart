import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/api/data/my_api.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/team/presentation/managers_only.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String apiProblem(Strings s, SyncFailure failure) => switch (failure) {
  ApiRefused(why: 'plan') => s.wayPlan,
  ApiRefused(why: 'name') => s.apiKeyName,
  ApiRefused(why: 'most') => s.wayMost,
  ApiRefused(why: 'https') => s.apiHookHttps,
  ApiRefused(why: 'port') => s.apiHookPort,
  ApiRefused(why: 'address') => s.apiHookBadAddress,
  ApiRefused(why: 'same') => s.apiHookSame,
  ApiRefused(why: 'events') => s.apiHookNoEvent,
  ApiRefused(why: 'busy') => s.apiHookBusy,
  ApiRefused(why: 'off') => s.apiHookOffNow,
  ApiRefused(why: 'gone') => s.apiHookGone,
  NoConnection() => s.wayOffline,
  _ => s.somethingWrong,
};

/// Runs a change and says so when it did not work.
Future<T?> tryApi<T extends Object>(
  BuildContext context,
  Future<T> change,
) async {
  try {
    return await change;
  } on SyncFailure catch (failure) {
    if (context.mounted) {
      showTapishSnack(context, apiProblem(Strings.of(context), failure));
    }
    return null;
  }
}

String rightWord(Strings s, KeyRight right) => switch (right) {
  KeyRight.read => s.apiMayRead,
  KeyRight.leads => s.apiMayLeads,
  KeyRight.clients => s.apiMayClients,
};

String rightHelp(Strings s, KeyRight right) => switch (right) {
  KeyRight.read => s.apiMayReadHelp,
  KeyRight.leads => s.apiMayLeadsHelp,
  KeyRight.clients => s.apiMayClientsHelp,
};

String keyStateWord(Strings s, KeyState state) => switch (state) {
  KeyState.active => s.apiActive,
  KeyState.paused => s.apiPausedPlan,
  KeyState.expired => s.apiExpired,
  KeyState.revoked => s.apiRevoked,
};

String endpointStateWord(Strings s, EndpointState state) => switch (state) {
  EndpointState.on => s.onWord,
  EndpointState.off => s.offWord,
  EndpointState.failing => s.apiHookFailing,
  EndpointState.check => s.apiHookCheck,
};

String eventWord(Strings s, String event) => switch (event) {
  'lead.created' => s.apiEventLeadNew,
  'lead.scored' => s.apiEventLeadScored,
  'lead.stage_changed' => s.apiEventLeadMoved,
  'proposal.sent' => s.apiEventProposalSent,
  'proposal.viewed' => s.apiEventProposalSeen,
  'proposal.accepted' => s.apiEventProposalYes,
  'proposal.declined' => s.apiEventProposalNo,
  'contract.signed' => s.apiEventSigned,
  'invoice.sent' => s.apiEventInvoiceSent,
  'invoice.viewed' => s.apiEventInvoiceSeen,
  'invoice.paid' => s.apiEventInvoicePaid,
  'invoice.overdue' => s.apiEventInvoiceLate,
  'payment.recorded' => s.apiEventPayment,
  'booking.created' => s.apiEventBooking,
  'client.created' => s.apiEventClient,
  'automation.ran' => s.apiEventAutomation,
  'test.ping' => s.apiEventTest,
  _ => event,
};

/// What became of a message.
String deliveryWord(Strings s, Formats f, Delivery d, DateTime now) =>
    switch (d.state) {
      DeliveryState.delivered => s.apiLogArrived,
      DeliveryState.failed => s.apiLogFailed,
      DeliveryState.waiting =>
        d.tries == 0 || d.nextAt == null
            ? s.apiLogWaiting
            : s.apiLogNext(momentWords(s, f, d.nextAt!.toLocal(), now)),
    };

/// Why there was no answer, or its number.
String answerWord(Strings s, Delivery d) => switch (d) {
  Delivery(:final code?) => s.apiLogCode('$code'),
  Delivery(problem: 'private') => s.apiLogPrivate,
  Delivery(problem: 'timeout') => s.apiLogLate,
  _ => s.apiLogNobody,
};

/// Shows a value that is given only once.
Future<void> showOnce(
  BuildContext context, {
  required String title,
  required String label,
  required String value,
}) => showTapishDialog<void>(
  context,
  (context) => TapishDialog(
    title: title,
    text: Strings.of(context).apiOnceText,
    actions: [
      TapishButton(
        label: Strings.of(context).apiOnceDone,
        onPressed: () => Navigator.pop(context),
      ),
    ],
    child: CopyLine(label: label, text: value),
  ),
);

/// A page about keys and endpoints: it asks the server, and says when that
/// fails.
class ApiPage extends ConsumerWidget {
  const ApiPage({
    required this.title,
    required this.builder,
    super.key,
    this.text,
    this.backTo = Routes.settings,
    this.backLabel,
  });

  final String title;
  final String? text;
  final String backTo;
  final String? backLabel;
  final List<Widget> Function(ApiSetup setup) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return ManagersOnly(
      SettingsPage(
        title: title,
        text: text,
        backTo: backTo,
        backLabel: backLabel,
        maxWidth: 640,
        children: switch (ref.watch(apiProvider)) {
          AsyncValue(:final value?) => builder(value),
          AsyncError() => [
            StateMessage(
              title: s.couldNotLoad,
              action: s.tryAgain,
              onAction: () => ref.invalidate(apiProvider),
            ),
          ],
          _ => [ListSkeleton(label: s.startLoading)],
        },
      ),
    );
  }
}

/// A small word about the state of a thing.
class StateWord extends StatelessWidget {
  const StateWord(this.text, {required this.good, super.key});

  final String text;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(
      text,
      style: TapishType.label.copyWith(color: good ? c.ink2 : c.crimson),
    );
  }
}
