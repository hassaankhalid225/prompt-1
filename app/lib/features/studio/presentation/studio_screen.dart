import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/components/pressable.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/platform/open_link.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/presentation/demo_chip.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/features/scoring/presentation/score_words.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/studio/data/studio.dart';
import 'package:tapish/features/studio/domain/ai_server.dart';
import 'package:tapish/features/studio/domain/checklist.dart';
import 'package:tapish/features/studio/domain/draft.dart';
import 'package:tapish/features/studio/presentation/ai_help.dart';
import 'package:tapish/features/studio/presentation/brief_panel.dart';
import 'package:tapish/features/studio/presentation/studio_dialogs.dart';
import 'package:tapish/features/studio/presentation/studio_panels.dart';
import 'package:tapish/features/studio/presentation/studio_session.dart';
import 'package:tapish/features/studio/presentation/studio_words.dart';
import 'package:tapish/features/sync/presentation/sync_mark.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum StudioPanel {
  claims,
  checklist,
  angles,
  snippets,
  versions,

  /// Opened from the line above the editor; it has no tab.
  brief;

  static const List<StudioPanel> tabs = [
    claims,
    checklist,
    angles,
    snippets,
    versions,
  ];

  String word(Strings s) => switch (this) {
    claims => s.panelClaims,
    checklist => s.panelChecklist,
    angles => s.panelAngles,
    snippets => s.panelSnippets,
    versions => s.panelVersions,
    brief => s.briefTitle,
  };

  TapishIconData get icon => switch (this) {
    claims => TapishIcons.shieldCheck,
    checklist => TapishIcons.success,
    angles => TapishIcons.switcher,
    snippets => TapishIcons.bookmark,
    versions => TapishIcons.undo,
    brief => TapishIcons.edit,
  };
}

/// STUDIO-01: the place where the reply to one lead is written.
class StudioScreen extends ConsumerWidget {
  const StudioScreen({required this.id, super.key, this.panel});

  final StudioId id;
  final StudioPanel? panel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final data = ref.watch(studioProvider(id));
    final actions = ref.watch(studioActionsProvider(id));
    if (data == null || actions == null) {
      return SafeArea(
        child: SingleChildScrollView(
          child: ListSkeleton(label: s.openingDraft),
        ),
      );
    }
    return _Studio(
      key: ValueKey(id),
      id: id,
      data: data,
      actions: actions,
      panel: panel,
    );
  }
}

class _Studio extends ConsumerStatefulWidget {
  const _Studio({
    required this.id,
    required this.data,
    required this.actions,
    required this.panel,
    super.key,
  });

  final StudioId id;
  final StudioData data;
  final StudioActions actions;
  final StudioPanel? panel;

  @override
  ConsumerState<_Studio> createState() => _StudioState();
}

class _StudioState extends ConsumerState<_Studio> implements StudioHost {
  @override
  late final StudioSession session = StudioSession(widget.data, widget.actions);
  late final AppLifecycleListener _life;
  bool _askWhenBack = false;
  bool _versionsByAngle = false;
  bool _showLead = false;
  bool _showInstructions = false;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _back);
    session.addListener(_changed);
  }

  @override
  void didUpdateWidget(_Studio old) {
    super.didUpdateWidget(old);
    if (widget.data != old.data || widget.actions != old.actions) {
      session.update(widget.data, widget.actions);
    }
  }

  @override
  void dispose() {
    _life.dispose();
    session
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  bool _rebuild = false;

  /// The session also speaks while this widget is being built with new data.
  void _changed() {
    if (_rebuild || !mounted) return;
    _rebuild = true;
    scheduleMicrotask(() {
      _rebuild = false;
      if (mounted) setState(() {});
    });
  }

  StudioData get _data => session.data;
  bool get _wide =>
      MediaQuery.sizeOf(context).width >= TapishLayout.breakpointTwoPane &&
      MediaQuery.textScalerOf(context).scale(10) < 18;

  void _open(StudioPanel? panel) =>
      context.go(Routes.proposal(widget.id, panel?.name));

  @override
  bool get aiReady {
    final s = Strings.of(context);
    return !_data.sample && aiStop(s, Formats.of(context), _data) == null;
  }

  @override
  void openBrief() => _open(StudioPanel.brief);

  @override
  void openEditor() {
    if (!_wide && widget.panel != null) _open(null);
  }

  @override
  void openVersionsByAngle() {
    setState(() => _versionsByAngle = true);
    _open(StudioPanel.versions);
  }

  @override
  void tell(String text) => showTapishSnack(context, text);

  /// STUDIO-10. Whether the AI may be asked, after asking the person.
  Future<bool> _mayAsk() async => _data.demo || await askForAi(context, ref);

  /// After a request, the numbers of the month are new.
  void _asked() {
    if (!_data.demo && mounted) ref.invalidate(aiStateProvider);
  }

  @override
  Future<void> write() async {
    final lead = _data.lead;
    if (!_data.hasSkills) return session.showProblem('profile');
    if (lead.aiMayRead && lead.words.trim().length < 40) {
      return session.showProblem('lead_short');
    }
    if (!lead.aiMayRead && session.brief.points.isEmpty) {
      return session.showProblem('points');
    }
    if (!await _mayAsk() || !mounted) return;
    openEditor();
    await session.write();
    _asked();
  }

  Future<void> _change(AiChange change) async {
    if (_data.demo) return await _needsAccount();
    if (!await _mayAsk() || !mounted) return;
    openEditor();
    await session.change(change);
    if (!mounted) return;
    _asked();
    final problem = session.problem;
    if (problem?.reason != 'changes_used') return;
    session.closeProblem();
    final s = Strings.of(context);
    final yes = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.changesUsed,
        text: s.changesUsedText(problem!.left ?? 0),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.useOneDraft,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!(yes ?? false) || !mounted) return;
    await session.change(change, useDraft: true);
    _asked();
  }

  Future<void> _needsAccount() => showTapishDialog<void>(context, (context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.needsAccount,
      text: s.needsAccountText,
      actions: [
        TapishButton(
          label: s.closeWord,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  });

  @override
  Future<void> rewriteAs(Angle angle) => _change(AiChange.angle(angle));

  @override
  Future<void> rewriteClaim(Claim claim) async {
    final paragraph = session.paragraphOf(claim);
    if (paragraph != null) {
      await _change(AiChange.claim(paragraph.id, claim.words));
    }
  }

  Future<void> _askForChanges() async {
    if (_data.demo) return await _needsAccount();
    final text = await showTapishDialog<String>(
      context,
      (_) => const AskForChanges(),
    );
    if (text != null && mounted) await _change(AiChange.ask(text));
  }

  @override
  Future<void> addToProfile(Claim claim) async {
    final s = Strings.of(context);
    final currency = _data.demo
        ? 'USD'
        : ref.read(myWorkspaceProvider).value?.currency ?? 'USD';
    final added = await showTapishDialog<bool>(
      context,
      (_) => AddToProfile(session: session, claim: claim, currency: currency),
    );
    if ((added ?? false) && mounted) tell(s.nowInProfile);
  }

  @override
  void removeClaim(Claim claim) {
    final s = Strings.of(context);
    final undo = session.removeSentence(claim);
    if (undo == null) return;
    showTapishSnack(context, s.sentenceRemoved, action: s.undo, onAction: undo);
  }

  @override
  VoidCallback? get newSnippet =>
      _data.demo ? null : () => context.go(Routes.newSnippet);

  // Copying -------------------------------------------------------------------

  String? get _link {
    final link = _data.lead.link;
    return link != null && WebAddress.isValid(link) ? link : null;
  }

  Future<void> _copy() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final warnings = BeforeCopy.of(s, f, session);
    if (warnings.isNotEmpty) {
      final blanks = Checklist.blanks(session.text.text);
      final answer = await showTapishDialog<bool>(
        context,
        (_) => BeforeCopy(
          session: session,
          warnings: warnings,
          blanks: blanks.isNotEmpty,
        ),
      );
      if (!mounted || answer == null) return;
      if (!answer) {
        openEditor();
        return session.select(blanks.first);
      }
    }
    if (!await _toClipboard() || !mounted) return;
    await session.markCopied();
    if (!mounted) return;
    if (_data.lead.marketplace == null) return tell(s.copied);
    final link = _link;
    if (link == null) return await _didYouSubmit();
    _askWhenBack = true;
    final opened = await ref.read(openLinkProvider)(Uri.parse(link));
    if (opened || !mounted) return;
    _askWhenBack = false;
    tell(s.linkNotShown);
  }

  Future<bool> _toClipboard() async {
    try {
      await Clipboard.setData(ClipboardData(text: session.text.text));
      return true;
    } on PlatformException {
      if (!mounted) return false;
      openEditor();
      session.select((0, session.text.text.length));
      tell(Strings.of(context).copyFailed);
      return false;
    }
  }

  void _back() {
    if (!_askWhenBack) return;
    _askWhenBack = false;
    unawaited(_didYouSubmit());
  }

  Future<void> _didYouSubmit() async {
    final name = _data.lead.marketplace!;
    while (mounted) {
      final answer = await showTapishDialog<SubmitAnswer>(
        context,
        (_) => DidYouSubmit(title: _data.lead.title, marketplace: name),
      );
      if (!mounted) return;
      switch (answer) {
        case SubmitAnswer.yes:
          return await _submitted();
        case SubmitAnswer.again:
          if (await _toClipboard() && mounted) {
            tell(Strings.of(context).copied);
          }
        case SubmitAnswer.notYet || null:
          return;
      }
    }
  }

  Future<void> _submitted() async {
    final s = Strings.of(context);
    final undo = await session.markSubmitted();
    if (!mounted) return;
    showTapishSnack(
      context,
      s.markedSubmitted,
      action: s.undo,
      onAction: () => unawaited(undo()),
    );
  }

  // The screen's menu ---------------------------------------------------------

  Future<void> _fromTemplate() async {
    final s = Strings.of(context);
    final picked = await showTapishDialog<ReusableText>(
      context,
      (context) => TapishDialog(
        title: s.startTemplate,
        text: session.draft.isEmpty ? null : s.templateKeeps,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_data.texts.every((text) => text.isSnippet))
              Text(s.noTemplates, style: TapishType.body),
            for (final text in _data.texts)
              if (!text.isSnippet)
                MenuRow(
                  label: text.name,
                  icon: TapishIcons.proposals,
                  detail: text.length.word(s),
                  onPressed: () => Navigator.pop(context, text),
                ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await session.useTemplate(picked);
    openEditor();
  }

  Future<void> _menu() async {
    final s = Strings.of(context);
    final lead = _data.lead;
    final selection = session.text.selection;
    final selected = selection.isValid && !selection.isCollapsed
        ? selection.textInside(session.text.text).trim()
        : '';
    final hasText = !session.draft.isEmpty;
    final paragraph = session.paragraphAtCursor;
    final pick = await showTapishDialog<VoidCallback>(context, (context) {
      Widget row(String label, TapishIconData icon, VoidCallback act) =>
          MenuRow(
            label: label,
            icon: icon,
            onPressed: () => Navigator.pop(context, act),
          );
      return TapishDialog(
        title: s.proposalTitle,
        actions: [
          TapishButton(
            label: s.closeWord,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Column(
          children: [
            if (!session.running)
              row(
                s.startTemplate,
                TapishIcons.proposals,
                () => unawaited(_fromTemplate()),
              ),
            if (hasText && _canChange) ...[
              if (paragraph != null && paragraph.text.trim().isNotEmpty)
                row(
                  s.rewriteParagraph,
                  TapishIcons.retry,
                  () => unawaited(_change(AiChange.paragraph(paragraph.id))),
                ),
              row(
                s.askChanges,
                TapishIcons.assistant,
                () => unawaited(_askForChanges()),
              ),
            ],
            if (!_data.demo && selected.length >= 2)
              row(
                s.saveSnippet,
                TapishIcons.bookmark,
                () => context.go(Routes.newSnippet, extra: selected),
              ),
            if (session.openFlags.isNotEmpty)
              row(s.nextFlag, TapishIcons.flag, _nextFlag),
            if (hasText && lead.marketplace != null && !session.draft.submitted)
              row(
                s.iSubmitted,
                TapishIcons.check,
                () => unawaited(_submitted()),
              ),
            row(
              lead.noAi ? s.allowAi : s.askedNoAi,
              TapishIcons.lock,
              () => unawaited(session.setNoAi(on: !lead.noAi)),
            ),
            if (hasText && !_data.demo && _data.online)
              row(s.reportDraft, TapishIcons.flag, () => unawaited(_report())),
          ],
        ),
      );
    });
    pick?.call();
  }

  void _nextFlag() {
    openEditor();
    // On a phone the editor is only there after the panel has closed.
    scheduleMicrotask(session.nextFlag);
  }

  Future<void> _report() async {
    final s = Strings.of(context);
    final sent = await showTapishDialog<bool>(
      context,
      (_) => ReportDraft(session: session),
    );
    if ((sent ?? false) && mounted) tell(s.reportThanks);
  }

  // What is shown -------------------------------------------------------------

  /// The AI can change this text: the demo shows what an account can do.
  bool get _canChange =>
      !_data.lead.closed &&
      !_data.lead.noAi &&
      !session.running &&
      (_data.demo || aiReady);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width;
    final wide = _wide;
    final panel = widget.panel;
    final showPanel = wide || panel != null;
    final side = showPanel
        ? _side(context, panel ?? StudioPanel.claims, wide: wide)
        : null;
    final editor = _editor(context, tabs: !wide);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f8): session.nextFlag,
        const SingleActivator(LogicalKeyboardKey.f8, shift: true): () =>
            session.nextFlag(back: true),
      },
      child: ColoredBox(
        color: c.bg,
        child: SafeArea(
          bottom: false,
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (width >= TapishLayout.breakpointThreePane) ...[
                      SizedBox(
                        width: TapishLayout.thirdPaneWidth,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(TapishSpace.s5),
                          child: _clientWords(context, open: true),
                        ),
                      ),
                      VerticalDivider(width: 1, color: c.rule),
                    ],
                    Expanded(child: editor),
                    VerticalDivider(width: 1, color: c.rule),
                    SizedBox(
                      width: width < TapishLayout.breakpointSidebar ? 320 : 400,
                      child: side,
                    ),
                  ],
                )
              : PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (didPop) return;
                    panel == null ? _leave() : _open(null);
                  },
                  // The editor stays alive under a panel and keeps its cursor.
                  child: Stack(
                    children: [
                      Offstage(offstage: side != null, child: editor),
                      ?side,
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  void _leave() => context.go(
    widget.id.demo
        ? Routes.lead(widget.id.lead)
        : Routes.myLead(widget.id.lead),
  );

  Widget _header(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TapishSpace.s1,
        TapishSpace.s1,
        TapishSpace.s2,
        0,
      ),
      child: Row(
        children: [
          TapishIconButton(
            icon: TapishIcons.chevronStart,
            label: s.backToLead,
            onPressed: _leave,
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                s.proposalTitle,
                style: TapishType.titleSm.copyWith(color: c.ink),
              ),
            ),
          ),
          if (_data.demo) const DemoChip() else const SyncMark(),
          TapishIconButton(
            icon: TapishIcons.more,
            label: s.more,
            onPressed: _menu,
          ),
        ],
      ),
    );
  }

  Widget _editor(BuildContext context, {required bool tabs}) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final draft = session.draft;
    final running = session.running;
    final empty = draft.isEmpty && !running;
    final words = countWords(session.text.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              TapishSpace.s4,
              TapishSpace.s2,
              TapishSpace.s4,
              TapishSpace.s6,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TapishLayout.readingWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: TapishSpace.s4,
                  children: [
                    _strip(context),
                    ..._notices(context),
                    if (!_data.lead.closed) _briefLine(context),
                    if (running)
                      _progress(context)
                    else ...[
                      if (empty && !_data.lead.closed) _start(context),
                      Semantics(
                        label: s.proposalText,
                        child: TextField(
                          controller: session.text,
                          focusNode: session.focus,
                          maxLines: null,
                          minLines: empty ? 4 : 10,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          style: TapishType.bodyLg.copyWith(color: c.ink),
                          cursorColor: c.ink,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(Draft.longest),
                          ],
                          decoration: InputDecoration(
                            hintText: s.typeProposal,
                            hintStyle: TapishType.bodyLg.copyWith(
                              color: c.ink3,
                            ),
                            hoverColor: Colors.transparent,
                            filled: true,
                            fillColor: c.surfaceRaised,
                            contentPadding: const EdgeInsets.all(
                              TapishSpace.s4,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: c.rule),
                              borderRadius: BorderRadius.circular(
                                TapishRadius.md,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(
                                color: c.focus,
                                width: TapishStroke.focus,
                              ),
                              borderRadius: BorderRadius.circular(
                                TapishRadius.md,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (!empty && !running)
                      Wrap(
                        spacing: TapishSpace.s3,
                        runSpacing: TapishSpace.s2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OriginMark(draft.made.label(s), ai: draft.made.byAi),
                          Text(
                            '${s.wordCount(words)} · ${s.characterCount(f.integer(session.text.text.length))}',
                            style: TapishType.bodySm.copyWith(color: c.ink2),
                          ),
                          if (draft.waiting || (_data.draft?.waiting ?? false))
                            const WaitingTag(),
                        ],
                      ),
                    if (session.text.text.length >= Draft.longest)
                      Text(
                        s.draftFull,
                        style: TapishType.bodySm.copyWith(color: c.ink),
                      ),
                    if (draft.made == Made.sample && !empty && !running)
                      Text(
                        s.sampleLine,
                        style: TapishType.bodySm.copyWith(color: c.ink2),
                      ),
                    if (!empty && !running) _tools(context),
                    if (_meter(s, f) case final meter?)
                      Text(
                        meter,
                        style: TapishType.caption.copyWith(color: c.ink3),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _bar(context, tabs: tabs),
      ],
    );
  }

  Widget _strip(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final lead = _data.lead;
    final three =
        MediaQuery.sizeOf(context).width >= TapishLayout.breakpointThreePane;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s3,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lead.title,
                    style: TapishType.heading.copyWith(color: c.ink),
                  ),
                  Text(
                    [
                      ?lead.clientName,
                      ?(lead.marketplace ?? lead.source),
                      if (lead.budget case final budget?)
                        budgetWords(s, f, budget),
                      if (lead.deadline case final day?) f.day(day),
                    ].join(' · '),
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
                ],
              ),
            ),
            ScoreMark(lead.score),
          ],
        ),
        if (!three && lead.words.isNotEmpty) ...[
          TapishButton(
            label: _showLead ? s.hideClient : s.showClient,
            kind: ButtonKind.ghost,
            icon: _showLead ? TapishIcons.chevronUp : TapishIcons.chevronDown,
            onPressed: () => setState(() => _showLead = !_showLead),
          ),
          if (_showLead) _clientWords(context),
        ],
      ],
    );
  }

  Widget _clientWords(BuildContext context, {bool open = false}) {
    final s = Strings.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        if (open)
          Semantics(header: true, child: Overline(s.clientWrote, color: c.ink)),
        SelectableText(
          _data.lead.words,
          style: TapishType.body.copyWith(color: c.ink),
        ),
      ],
    );
  }

  List<Widget> _notices(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final lead = _data.lead;
    final draft = session.draft;
    final stop = aiStop(s, f, _data);
    TapishButton button(String label, VoidCallback act) =>
        TapishButton(label: label, kind: ButtonKind.secondary, onPressed: act);
    return [
      if (lead.marketplace case final name?)
        TapishBanner(
          icon: TapishIcons.lock,
          title: s.youSubmit(name),
          text: '${s.keepOn(name)} ${s.checkAiAllowed}',
        ),
      if (lead.closed)
        Text(
          s.leadClosed(lead.stage.word(s)),
          style: TapishType.body.copyWith(color: c.ink2),
        )
      else if (lead.noAi)
        TapishBanner(
          title: s.aiOffForLead,
          text: lead.noAiFound ? s.noAiFound : s.noAiText,
          action: button(
            lead.noAiFound ? s.readDifferently : s.allowAi,
            () => unawaited(session.setNoAi(on: false)),
          ),
        )
      else if (stop != null)
        TapishBanner(
          kind: _data.online ? BannerKind.info : BannerKind.offline,
          title: _data.online ? s.aiPausedTitle : s.offlineNow,
          text: stop,
        ),
      if (!lead.closed && !lead.aiMayRead && !lead.noAi)
        TapishBanner(
          title: s.boardNoAi(lead.marketplace ?? lead.source ?? s.thisSite),
          text: s.boardNoAiText,
          action: button(s.openBrief, openBrief),
        ),
      if (session.problem case final problem?) _problem(context, s, f, problem),
      if (session.keptCopy case final kept?)
        TapishBanner(
          title: s.changedElsewhere,
          text: s.changedElsewhereText,
          action: button(s.viewWord, () {
            session.closeKeptCopy();
            _open(StudioPanel.versions);
          }),
          key: ValueKey(kept.id),
        ),
      if (draft.instructions.isNotEmpty)
        TapishBanner(
          kind: BannerKind.warning,
          title: s.steeringFound,
          text: _showInstructions
              ? '${s.steeringText}\n\n“${draft.instructions.join('”\n“')}”'
              : s.steeringText,
          action: _showInstructions
              ? null
              : button(
                  s.showText,
                  () => setState(() => _showInstructions = true),
                ),
        ),
      if (lead.marketplace case final name?
          when Checklist.hasContact(session.text.text))
        TapishBanner(
          kind: BannerKind.warning,
          title: s.contactInDraft,
          text: s.contactInDraftText(name),
        ),
      if (draft.leadWasCut)
        Text(s.leadCut, style: TapishType.bodySm.copyWith(color: c.ink2)),
    ];
  }

  Widget _problem(
    BuildContext context,
    Strings s,
    Formats f,
    StudioProblem problem,
  ) {
    final (title, text) = problemWords(s, f, _data, problem);
    void then(VoidCallback act) {
      session.closeProblem();
      act();
    }

    final (label, act) = switch (problem.reason) {
      'profile' when !_data.demo => (
        s.openProfile,
        () => context.go(Routes.profile),
      ),
      'lead_short' when !_data.demo => (
        s.editLead,
        () => context.go(Routes.editLead(widget.id.lead)),
      ),
      'points' => (s.openBrief, openBrief),
      'failed' ||
      'outage' ||
      'no_connection' ||
      'too_fast' => (s.tryAgain, () => unawaited(write())),
      'provider_refused' ||
      'limit' => (s.startTemplate, () => unawaited(_fromTemplate())),
      _ => (s.closeWord, () {}),
    };
    return Semantics(
      liveRegion: true,
      child: TapishBanner(
        kind: BannerKind.warning,
        title: title,
        text: text,
        action: TapishButton(
          label: label,
          kind: ButtonKind.secondary,
          onPressed: () => then(act),
        ),
      ),
    );
  }

  Widget _briefLine(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final brief = session.brief;
    final ticked = _data.facts
        .where((fact) => fact.inDrafts && brief.isTicked(fact))
        .length;
    final used = session.draft.briefUsed;
    final changed =
        used != null &&
        used != brief &&
        used.copyWith({
              'length': brief.length?.name,
              'angle': brief.angle.name,
            }) !=
            brief;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Pressable(
          onPressed: openBrief,
          radius: TapishRadius.sm,
          builder: (context, state) => Padding(
            padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
            child: Row(
              spacing: TapishSpace.s2,
              children: [
                Expanded(
                  child: Text(
                    [
                      brief.length!.word(s),
                      brief.angle.word(s),
                      if (!_data.sample)
                        toneWord(s, brief.tone, hasSample: _data.hasSample),
                      s.pointsCount(brief.points.length),
                      s.factsCount(ticked),
                    ].join(' · '),
                    style: TapishType.bodySm.copyWith(color: c.ink2),
                  ),
                ),
                Text(
                  s.changeWord,
                  style: TapishType.label.copyWith(
                    color: c.ink,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (changed)
          Text(s.briefChanged, style: TapishType.bodySm.copyWith(color: c.ink)),
        if (used != null && session.draft.openings.isNotEmpty)
          Pressable(
            onPressed: () => _open(StudioPanel.angles),
            radius: TapishRadius.sm,
            builder: (context, state) => Padding(
              padding: const EdgeInsets.symmetric(vertical: TapishSpace.s2),
              child: Text(
                s.otherAngles(session.draft.openings.length),
                style: TapishType.label.copyWith(
                  color: c.ink,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _start(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s3,
      children: [
        Semantics(
          header: true,
          child: Text(
            s.noDraft,
            style: TapishType.titleSm.copyWith(color: c.ink),
          ),
        ),
        Text(s.noDraftText, style: TapishType.body.copyWith(color: c.ink2)),
        Wrap(
          spacing: TapishSpace.s2,
          children: [
            TapishButton(
              label: _data.aiAllowed ? s.writeDraft : s.aiTurnOn,
              icon: TapishIcons.nib,
              onPressed: _canWrite ? write : null,
            ),
            TapishButton(
              label: s.startTemplate,
              kind: ButtonKind.secondary,
              onPressed: _fromTemplate,
            ),
            TapishButton(
              label: s.writeMyself,
              kind: ButtonKind.ghost,
              onPressed: session.focus.requestFocus,
            ),
          ],
        ),
      ],
    );
  }

  bool get _canWrite =>
      !session.running &&
      aiStop(Strings.of(context), Formats.of(context), _data) == null;

  Widget _progress(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final arriving = session.arriving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s3,
      children: [
        Semantics(
          liveRegion: true,
          child: Row(
            spacing: TapishSpace.s2,
            children: [
              TapishIcon(TapishIcons.hourglass, color: c.ink2),
              Expanded(
                child: Text(switch (session.stage!) {
                  AiStage.reading => s.stageReading,
                  AiStage.writing => s.stageWriting,
                  AiStage.checking => s.stageChecking,
                  AiStage.sample => s.stageSample,
                }, style: TapishType.body.copyWith(color: c.ink).weight(600)),
              ),
              if (!_data.sample)
                TapishButton(
                  label: s.stopWord,
                  kind: ButtonKind.secondary,
                  icon: TapishIcons.stop,
                  onPressed: session.stop,
                ),
            ],
          ),
        ),
        if (session.slow)
          TapishBanner(
            title: s.takesLonger,
            action: TapishButton(
              label: s.keepWaiting,
              kind: ButtonKind.secondary,
              onPressed: session.keepWaiting,
            ),
          ),
        if (arriving == null) ...const [
          Skeleton(),
          Skeleton(),
          Skeleton(width: 220),
        ] else
          ExcludeSemantics(
            child: Text(
              arriving.join('\n\n'),
              style: TapishType.bodyLg.copyWith(color: c.ink),
            ),
          ),
      ],
    );
  }

  Widget _tools(BuildContext context) {
    final s = Strings.of(context);
    return Wrap(
      spacing: TapishSpace.s2,
      children: [
        if (!_data.lead.closed && !_data.lead.noAi)
          TapishButton(
            label: _data.aiAllowed ? s.writeAgain : s.aiTurnOn,
            kind: ButtonKind.secondary,
            icon: TapishIcons.nib,
            onPressed: _canWrite ? write : null,
          ),
        if (_canChange)
          TapishButton(
            label: s.askChanges,
            kind: ButtonKind.ghost,
            onPressed: _askForChanges,
          ),
      ],
    );
  }

  String? _meter(Strings s, Formats f) {
    if (_data.demo) return s.meterDemo;
    final ai = _data.ai;
    if (ai == null) return null;
    if (ai.sample) return s.meterNoKey;
    return s.meterLeft(f.integer(ai.draftsLeft), f.integer(ai.draftLimit));
  }

  /// Copying, and on a phone the way to the panels.
  Widget _bar(BuildContext context, {required bool tabs}) {
    final s = Strings.of(context);
    final c = context.colors;
    final block = session.running ? CopyBlock.empty : session.copyBlock;
    final reason = switch (block) {
      CopyBlock.unchecked => s.claimsUnchecked,
      CopyBlock.flags => s.claimsToDecide(session.openFlags.length),
      _ => null,
    };
    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.rule)),
      ),
      padding: EdgeInsets.fromLTRB(
        TapishSpace.s3,
        TapishSpace.s2,
        TapishSpace.s3,
        MediaQuery.paddingOf(context).bottom + TapishSpace.s2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s2,
        children: [
          if (tabs) _tabs(context, null),
          if (reason != null)
            Semantics(
              liveRegion: true,
              child: Row(
                spacing: TapishSpace.s2,
                children: [
                  TapishIcon(TapishIcons.warning, color: c.ink2),
                  Expanded(
                    child: Text(
                      reason,
                      style: TapishType.bodySm.copyWith(color: c.ink),
                    ),
                  ),
                  if (block == CopyBlock.unchecked)
                    TapishButton(
                      label: s.checkNow,
                      kind: ButtonKind.ghost,
                      onPressed: session.checking ? null : session.check,
                    )
                  else if (tabs || widget.panel != StudioPanel.claims)
                    TapishButton(
                      label: s.openClaimsPanel,
                      kind: ButtonKind.ghost,
                      onPressed: () => _open(StudioPanel.claims),
                    ),
                ],
              ),
            ),
          Align(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TapishLayout.readingWidth,
              ),
              child: TapishButton(
                label: _data.lead.marketplace == null
                    ? s.copyProposalText
                    : _link == null
                    ? s.copyProposal
                    : s.copyAndOpen,
                icon: TapishIcons.copy,
                expand: true,
                onPressed: block == null ? _copy : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs(BuildContext context, StudioPanel? open) {
    final s = Strings.of(context);
    final c = context.colors;
    final draft = session.draft;
    final flags = session.openFlags.length;
    final lines = draft.isEmpty
        ? const <CheckLine>[]
        : checkLines(s, Formats.of(context), session);
    final passed = lines.where((l) => l.mark == CheckMark.pass).length;
    return Row(
      children: [
        for (final tab in StudioPanel.tabs)
          Expanded(
            child: Pressable(
              selected: open == null ? null : tab == open,
              label: switch (tab) {
                StudioPanel.claims when flags > 0 =>
                  '${tab.word(s)}, ${s.openClaims(flags)}',
                StudioPanel.checklist when lines.isNotEmpty =>
                  '${tab.word(s)}, ${s.countOf(passed, lines.length)}',
                _ => tab.word(s),
              },
              excludeChild: true,
              radius: TapishRadius.sm,
              onPressed: () {
                setState(() => _versionsByAngle = false);
                _open(tab);
              },
              builder: (context, state) => Container(
                constraints: const BoxConstraints(minHeight: TapishSize.touch),
                decoration: BoxDecoration(
                  color: stateLayer(c, state),
                  border: Border(
                    bottom: BorderSide(
                      color: tab == open ? c.ink : Colors.transparent,
                      width: TapishStroke.focus,
                    ),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: TapishSpace.half,
                        children: [
                          TapishIcon(tab.icon, size: TapishSize.iconMd),
                          if (tab == StudioPanel.claims && flags > 0)
                            CountBadge(flags)
                          else if (tab == StudioPanel.checklist &&
                              lines.isNotEmpty)
                            Text(
                              '$passed/${lines.length}',
                              style: TapishType.caption.copyWith(color: c.ink2),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      tab.word(s),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TapishType.caption.copyWith(
                        color: tab == open ? c.ink : c.ink2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _side(BuildContext context, StudioPanel panel, {required bool wide}) {
    final s = Strings.of(context);
    final c = context.colors;
    return ColoredBox(
      color: c.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!wide || panel == StudioPanel.brief)
            Padding(
              padding: const EdgeInsets.all(TapishSpace.s1),
              child: Row(
                children: [
                  TapishIconButton(
                    icon: wide ? TapishIcons.close : TapishIcons.chevronStart,
                    label: wide ? s.closeWord : s.backToText,
                    onPressed: () => _open(null),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        panel.word(s),
                        style: TapishType.titleSm.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (panel != StudioPanel.brief)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TapishSpace.s2),
              child: _tabs(context, panel),
            ),
          Expanded(
            child: SingleChildScrollView(
              key: PageStorageKey('studio ${panel.name}'),
              padding: EdgeInsets.fromLTRB(
                TapishSpace.s4,
                TapishSpace.s4,
                TapishSpace.s4,
                MediaQuery.paddingOf(context).bottom + TapishSpace.s6,
              ),
              child: switch (panel) {
                StudioPanel.claims => ClaimsPanel(this),
                StudioPanel.checklist => ChecklistPanel(this),
                StudioPanel.angles => AnglesPanel(this),
                StudioPanel.snippets => SnippetsPanel(this),
                StudioPanel.versions => VersionsPanel(
                  this,
                  byAngle: _versionsByAngle,
                ),
                StudioPanel.brief => BriefPanel(
                  session: session,
                  onProfile: _data.demo
                      ? null
                      : () => context.go(Routes.profile),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}
