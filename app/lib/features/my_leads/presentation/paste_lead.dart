import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/captured.dart';
import 'package:tapish/features/my_leads/presentation/add_lead.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// CAP-02: a lead from a text that the person copied.
class PasteLead extends ConsumerStatefulWidget {
  const PasteLead({super.key, this.shared});

  /// A text that another app shared.
  final String? shared;

  @override
  ConsumerState<PasteLead> createState() => _PasteLeadState();
}

class _PasteLeadState extends ConsumerState<PasteLead> {
  static const int _longest = SimpleReader.longestText;

  final _text = TextEditingController();
  final _link = TextEditingController();
  final FocusNode _textFocus = FocusNode();
  late final Unsaved _unsaved = ref.read(unsavedProvider.notifier);

  /// Filled by the app, so the app may change it again.
  bool _linkIsOurs = true;
  bool _cut = false;
  bool _stay = false;
  bool _saving = false;
  String? _linkError;
  String? _refused;

  @override
  void initState() {
    super.initState();
    if (widget.shared case final text? when text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _take(text));
    }
  }

  @override
  void didUpdateWidget(PasteLead old) {
    super.didUpdateWidget(old);
    if (widget.shared case final text?
        when text.isNotEmpty && text != old.shared) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _take(text));
    }
  }

  /// What was there stays above it.
  void _take(String text) {
    if (!mounted) return;
    _fill([_text.text.trim(), text].where((t) => t.isNotEmpty).join('\n\n'));
  }

  void _fill(String text) {
    _cut = text.length > _longest;
    _text.text = _shortened(text);
    _changed();
  }

  @override
  void dispose() {
    _text.dispose();
    _link.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  /// At most [_longest], without half a sign at the end.
  static String _shortened(String text) {
    if (text.length <= _longest) return text;
    final last = text.codeUnitAt(_longest - 1);
    return text.substring(
      0,
      last >= 0xD800 && last < 0xDC00 ? _longest - 1 : _longest,
    );
  }

  static final _anyLink = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

  void _changed() {
    if (_linkIsOurs) {
      final links = _anyLink.allMatches(_text.text).take(2).toList();
      _link.text = links.length == 1
          ? links.single[0]!.replaceFirst(RegExp(r'[.,;:!?)\]]+$'), '')
          : '';
    }
    _unsaved.set(unsaved: !_empty);
    setState(() {
      _refused = null;
      _linkError = null;
    });
  }

  bool get _empty => _text.text.trim().isEmpty && _link.text.trim().isEmpty;

  Future<void> _paste() async {
    String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on Object {
      // A browser can refuse. The keyboard still works.
    }
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      showTapishSnack(context, Strings.of(context).clipboardEmpty);
      return;
    }
    _fill(text);
  }

  Future<void> _save() async {
    final changes = ref.read(leadChangesProvider);
    if (_saving || changes == null || _empty) return;
    final s = Strings.of(context);
    final typed = _link.text.trim();
    if (typed.isNotEmpty && !WebAddress.isValid(typed)) {
      setState(() => _linkError = s.linkInvalid);
      return;
    }
    final now = DateTime.now();
    final captured = CapturedLead.read(
      readerFor(ref.read(myWorkspaceProvider).value),
      // The database does not take this sign.
      _text.text.replaceAll('\u0000', ''),
      link: typed.isEmpty ? null : typed,
      now: now,
      fallbackTitle: (link) {
        final host = Uri.tryParse(link ?? '')?.host ?? '';
        return s.leadFrom(
          Marketplaces.ofLink(link) ?? host.replaceFirst('www.', ''),
        );
      },
    );
    if (Marketplaces.refused(captured.link) case final site?) {
      setState(() => _refused = site);
      return;
    }
    setState(() => _saving = true);
    try {
      final marketplace = captured.reading.marketplace;
      final site = marketplace ?? Marketplaces.noticeOnly(captured.link);
      if (site != null &&
          !await acceptsNotice(
            context,
            ref,
            site,
            marketplace: marketplace != null,
          )) {
        return;
      }
      if (!mounted ||
          !await isNewLead(context, ref, captured.identity(now)) ||
          !mounted) {
        return;
      }
      final router = GoRouter.of(context);
      final id = await changes.add(captured.fields(LeadSource.pasted));
      _unsaved.set(unsaved: false);
      if (!mounted) return;
      void open() => router.go(Routes.myLead(id));
      if (_stay) {
        _text.clear();
        _link.clear();
        _linkIsOurs = true;
        _cut = false;
        showTapishSnack(context, s.leadAdded, action: s.openIt, onAction: open);
        _textFocus.requestFocus();
        return;
      }
      showTapishSnack(
        context,
        s.leadAdded,
        action: s.undo,
        onAction: () async {
          await changes.remove(id);
          router.go(Routes.myLeads);
        },
      );
      open();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final f = Formats.of(context);
    final length = _text.text.length;
    void cancel() => context.go(Routes.myLeads);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
        const SingleActivator(LogicalKeyboardKey.escape): cancel,
      },
      child: ColoredBox(
        color: c.bg,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            TapishSpace.s4,
            TapishSpace.s4,
            TapishSpace.s4,
            MediaQuery.paddingOf(context).bottom + TapishSpace.s8,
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
                  Semantics(
                    header: true,
                    child: Text(
                      s.pasteLead,
                      style: TapishType.title.copyWith(color: c.ink),
                    ),
                  ),
                  TapishField(
                    label: s.pasteHint,
                    controller: _text,
                    focusNode: _textFocus,
                    lines: 10,
                    help: _cut
                        ? s.textCut
                        : length >= 18000
                        ? s.charsOf(f.integer(length))
                        : null,
                    inputFormatters: [
                      TextInputFormatter.withFunction((before, typed) {
                        if (typed.text.length <= _longest) {
                          _cut = false;
                          return typed;
                        }
                        _cut = true;
                        final kept = _shortened(typed.text);
                        return TextEditingValue(
                          text: kept,
                          selection: TextSelection.collapsed(
                            offset: kept.length,
                          ),
                        );
                      }),
                    ],
                    onChanged: (_) => _changed(),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TapishButton(
                      label: s.pasteButton,
                      icon: TapishIcons.copy,
                      kind: ButtonKind.secondary,
                      onPressed: _paste,
                    ),
                  ),
                  TapishField(
                    label: s.linkField,
                    controller: _link,
                    keyboard: TextInputType.url,
                    error: _linkError,
                    inputFormatters: [LengthLimitingTextInputFormatter(2000)],
                    onChanged: (_) {
                      _linkIsOurs = false;
                      _changed();
                    },
                  ),
                  if (_refused case final site?)
                    TapishBanner(
                      kind: BannerKind.warning,
                      title: s.refusedSite(site),
                      action: TapishButton(
                        label: s.typeLead,
                        kind: ButtonKind.secondary,
                        onPressed: () {
                          _unsaved.set(unsaved: false);
                          context.go(Routes.newLead);
                        },
                      ),
                    ),
                  TapishCheck(
                    label: s.stayHere,
                    value: _stay,
                    onChanged: (stay) => setState(() => _stay = stay),
                  ),
                  TapishButton(
                    label: s.addLead,
                    large: true,
                    expand: true,
                    loading: _saving,
                    loadingLabel: s.working,
                    onPressed: _empty ? null : _save,
                  ),
                  TapishButton(
                    label: s.cancel,
                    kind: ButtonKind.ghost,
                    large: true,
                    expand: true,
                    onPressed: cancel,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
