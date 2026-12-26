import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/app_version.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/search/presentation/keys_dialog.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/support/domain/article.dart';
import 'package:tapish/features/support/domain/articles.g.dart';
import 'package:tapish/features/support/presentation/legal_links.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

String _groupWord(Strings s, ArticleGroup group) => switch (group) {
  ArticleGroup.start => s.helpGroupStart,
  ArticleGroup.leads => s.helpGroupLeads,
  ArticleGroup.proposals => s.helpGroupProposals,
  ArticleGroup.followups => s.helpGroupFollowups,
  ArticleGroup.autopilot => s.levelAutopilot,
  ArticleGroup.money => s.helpGroupMoney,
  ArticleGroup.account => s.helpGroupAccount,
};

/// HELP-01: the articles, a search over them and the way to a person.
class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final _words = TextEditingController();

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final helped = ref.watch(supportServerProvider) != null;
    final typed = _words.text.trim();
    final searching = typed.length > 1;
    final found = findArticles(helpArticles, typed);
    Widget row(HelpArticle article) => MenuRow(
      label: article.title,
      onPressed: () => context.go(Routes.article(article.id)),
    );
    final write = TapishButton(
      label: s.messagePerson,
      icon: TapishIcons.mail,
      expand: true,
      kind: ButtonKind.secondary,
      onPressed: () => context.go(Routes.helpWrite),
    );
    return SettingsPage(
      title: s.helpTitle,
      children: [
        TapishField(
          label: s.helpSearch,
          controller: _words,
          onChanged: (_) => setState(() {}),
        ),
        if (searching) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              found.isEmpty
                  ? s.helpNoArticle(typed)
                  : s.helpFound(found.length),
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          ),
          if (found.isEmpty)
            Text(
              helped ? s.helpNoArticleText : s.helpNoArticleDemo,
              style: TapishType.body.copyWith(color: c.ink),
            ),
          Column(children: [for (final article in found) row(article)]),
          if (found.isEmpty && helped) write,
        ] else ...[
          for (final group in ArticleGroup.values)
            SettingsSection(
              title: _groupWord(s, group),
              children: [
                Column(
                  children: [
                    for (final article in helpArticles)
                      if (article.group == group) row(article),
                  ],
                ),
              ],
            ),
          if (helped)
            SettingsSection(
              title: s.helpStuck,
              text: s.helpText,
              children: [write],
            ),
          Column(
            children: [
              MenuRow(label: s.keysTitle, onPressed: () => showKeys(context)),
              MenuRow(
                label: s.licences,
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: s.appName,
                  applicationVersion: appVersion,
                ),
              ),
            ],
          ),
          const LegalLinks(),
          Text(
            s.versionLine(appVersion),
            style: TapishType.caption.copyWith(color: c.ink2),
          ),
        ],
      ],
    );
  }
}

/// Screens that the demo does not have.
const Set<String> _notInDemo = {
  Routes.security,
  Routes.data,
  Routes.sync,
  Routes.team,
  Routes.billing,
};

/// HELP-02: one article.
class ArticleScreen extends ConsumerStatefulWidget {
  const ArticleScreen(this.id, {super.key});

  final String id;

  @override
  ConsumerState<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends ConsumerState<ArticleScreen> {
  bool _good = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final article = helpArticles.where((a) => a.id == widget.id).firstOrNull;
    if (article == null) {
      return SettingsPage(
        title: s.helpTitle,
        backTo: Routes.help,
        backLabel: s.helpTitle,
        children: [
          StateMessage(
            title: s.articleGone,
            action: s.backToHelp,
            onAction: () => context.go(Routes.help),
          ),
        ],
      );
    }
    final helped = ref.watch(supportServerProvider) != null;
    final demo = ref.watch(demoProvider);
    final manages =
        demo || (ref.watch(myWorkspaceProvider).value?.manages ?? false);
    final opens = [
      for (final link in article.opens)
        if ((manages || !link.managers) &&
            !(demo && _notInDemo.contains(link.path)))
          link,
    ];
    return SettingsPage(
      title: s.helpTitle,
      backTo: Routes.help,
      backLabel: s.helpTitle,
      maxWidth: 640,
      children: [
        // In the page and not above it: a long title has no room there on a
        // phone.
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s1,
          children: [
            Semantics(
              header: true,
              child: Text(
                article.title,
                style: TapishType.titleSm.copyWith(color: c.ink),
              ),
            ),
            Text(
              s.articleUpdated(f.day(article.day)),
              style: TapishType.bodySm.copyWith(color: c.ink2),
            ),
          ],
        ),
        for (final (i, part) in article.parts.indexed)
          _Part(part, first: i == 0),
        if (opens.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            runSpacing: TapishSpace.s2,
            children: [
              for (final link in opens)
                TapishButton(
                  label: link.label,
                  kind: ButtonKind.secondary,
                  onPressed: () => context.go(link.path),
                ),
            ],
          ),
        if (article.related.isNotEmpty)
          SettingsSection(
            title: s.articleRelated,
            children: [
              Column(
                children: [
                  for (final other in helpArticles)
                    if (article.related.contains(other.id))
                      MenuRow(
                        label: other.title,
                        onPressed: () => context.go(Routes.article(other.id)),
                      ),
                ],
              ),
            ],
          ),
        TapishCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s3,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  _good ? s.articleGood : s.articleHelped,
                  style: TapishType.body.copyWith(color: c.ink),
                ),
              ),
              if (!_good)
                Wrap(
                  spacing: TapishSpace.s2,
                  runSpacing: TapishSpace.s2,
                  children: [
                    TapishButton(
                      label: s.yes,
                      kind: ButtonKind.secondary,
                      onPressed: () => setState(() => _good = true),
                    ),
                    if (helped)
                      TapishButton(
                        label: s.articleNo,
                        kind: ButtonKind.ghost,
                        onPressed: () => context.go(
                          Uri(
                            path: Routes.helpWrite,
                            queryParameters: {'about': article.title},
                          ).toString(),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Part extends StatelessWidget {
  const _Part(this.part, {this.first = false});

  final ArticlePart part;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final body = TapishType.body.copyWith(color: c.ink);
    final words = Text.rich(
      TextSpan(
        children: [
          for (final piece in articlePieces(part.text))
            TextSpan(
              text: piece.text,
              style: piece.strong
                  ? const TextStyle(fontWeight: FontWeight.w600)
                  : piece.code
                  ? TextStyle(backgroundColor: c.bg2)
                  : null,
            ),
        ],
      ),
      style: body,
    );
    Widget marked(String mark) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: TapishSpace.s6),
          child: Text(mark, style: body.copyWith(color: c.ink2)),
        ),
        Expanded(child: words),
      ],
    );
    return switch (part.kind) {
      ArticlePartKind.heading => Padding(
        padding: EdgeInsets.only(top: first ? 0 : TapishSpace.s2),
        child: Semantics(
          header: true,
          child: Text(
            part.text,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
        ),
      ),
      ArticlePartKind.words => words,
      ArticlePartKind.step => MergeSemantics(child: marked('${part.number}.')),
      ArticlePartKind.point => MergeSemantics(child: marked('•')),
      ArticlePartKind.code => CodeBlock(part.text),
    };
  }
}
