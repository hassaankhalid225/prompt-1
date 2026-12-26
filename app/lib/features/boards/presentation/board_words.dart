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
import 'package:tapish/features/boards/data/my_boards.dart';
import 'package:tapish/features/boards/domain/boards.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/mail/presentation/mail_settings.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String boardProblem(Strings s, SyncFailure failure) => switch (failure) {
  BoardRefused(why: 'limit') => s.searchFull,
  BoardRefused(why: 'gone') => s.suggestionGone,
  BoardRefused(why: 'words') => s.searchLookBad,
  BoardRefused(why: 'boards') => s.searchBoardsBad,
  NoConnection() => s.wayOffline,
  _ => s.somethingWrong,
};

/// Runs a change and says so when it did not work.
Future<bool> tryBoard(BuildContext context, Future<void> change) async {
  try {
    await change;
    return true;
  } on SyncFailure catch (failure) {
    if (context.mounted) {
      showTapishSnack(context, boardProblem(Strings.of(context), failure));
    }
    return false;
  }
}

String payWords(Strings s, Formats f, ListingPay pay) {
  String money(int minor) => f.money(Money(minor, pay.currency));
  final amount = switch ((pay.minor, pay.maxMinor)) {
    (final low?, final high?) when low != high => s.amountRange(
      money(low),
      money(high),
    ),
    (final low?, _) =>
      pay.per == PayPeriod.hour ? money(low) : s.payFrom(money(low)),
    (_, final high) => money(high!),
  };
  return switch (pay.per) {
    PayPeriod.hour => s.anHour(amount),
    PayPeriod.day => s.payDay(amount),
    PayPeriod.week => s.payWeek(amount),
    PayPeriod.month => s.payMonth(amount),
    PayPeriod.year => s.payYear(amount),
  };
}

String everyWords(Strings s, Formats f, JobSearch search) {
  final time = f.time(DateTime(2026, 1, 1, 0, search.minutes));
  return switch (search.every) {
    SearchEvery.hour => s.searchHourly,
    SearchEvery.day => s.searchDaily(time),
    SearchEvery.week => s.searchWeekly(weekdays(s)[search.weekday - 1], time),
  };
}

/// A link that is a link for a browser too, without "nofollow".
class CreditLink extends ConsumerWidget {
  const CreditLink(this.text, this.url, {super.key});

  final String text;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    link: true,
    child: TapishButton(
      label: text,
      icon: TapishIcons.external,
      kind: ButtonKind.ghost,
      onPressed: () => openListing(context, ref, url),
    ),
  );
}

Future<void> openListing(
  BuildContext context,
  WidgetRef ref,
  String url,
) async {
  final s = Strings.of(context);
  // The demo has made-up addresses.
  if (ref.read(demoProvider)) {
    showTapishSnack(context, s.boardsDemo);
    return;
  }
  await ref.read(openLinkProvider)(Uri.parse(url));
}

/// The page of a screen about job boards: it asks the server, and says when
/// that fails or when no board is read.
class BoardPage extends ConsumerWidget {
  const BoardPage({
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
  final List<Widget> Function(JobBoards boards) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final found = ref.watch(boardsProvider);
    return SettingsPage(
      title: title,
      text: text,
      backTo: backTo,
      backLabel: backLabel ?? s.wayBack,
      maxWidth: maxWidth,
      children: switch (found) {
        AsyncValue(:final value?) when value.boards.isEmpty => [
          StateMessage(
            title: s.boardsOff,
            action: s.goBack,
            onAction: () => context.go(backTo),
          ),
        ],
        AsyncValue(:final value?) => builder(value),
        AsyncError() => [
          StateMessage(
            title: s.couldNotLoad,
            action: s.tryAgain,
            onAction: () => ref.invalidate(boardsProvider),
          ),
        ],
        _ => [ListSkeleton(label: s.startLoading)],
      },
    );
  }
}
