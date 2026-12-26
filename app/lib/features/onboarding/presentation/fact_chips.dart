import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Skills or services: the ones in the profile, suggestions, and a field for
/// any other.
class FactChips extends ConsumerStatefulWidget {
  const FactChips({
    required this.kind,
    required this.title,
    required this.addLabel,
    required this.suggestions,
    required this.enabled,
    super.key,
    this.help,
    this.emptyHint,
  });

  final FactKind kind;
  final String title;
  final String addLabel;
  final List<String> suggestions;
  final bool enabled;
  final String? help;

  /// Shown when there is nothing to suggest.
  final String? emptyHint;

  @override
  ConsumerState<FactChips> createState() => FactChipsState();
}

class FactChipsState extends ConsumerState<FactChips> implements Saves {
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<Fact> get _held =>
      ref.read(myWorkspaceProvider).requireValue.all(widget.kind);

  @override
  Future<bool> commit() async {
    final names = [
      for (final part in _text.text.split(RegExp(r'[,\n]')))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    for (final (i, name) in names.indexed) {
      if (!await _add(name)) {
        // What was not added stays in the field.
        if (mounted) _text.text = names.skip(i).join(', ');
        return false;
      }
    }
    if (mounted) _text.clear();
    return true;
  }

  Future<bool> _add(String typed) async {
    final s = Strings.of(context);
    final name = typed.characters.take(widget.kind.longest).toString().trim();
    final held = _held;
    final error =
        held.any((fact) => fact.name.toLowerCase() == name.toLowerCase())
        ? s.alreadyInList
        : held.length >= widget.kind.most
        ? s.listFull(widget.kind.most)
        : null;
    if (error != null) return _say(error);
    try {
      await ref.read(myWorkspaceProvider.notifier).addFact(widget.kind, {
        'name': name,
      });
      _say(null);
      return true;
    } on SyncFailure {
      return _say(s.notSaved);
    }
  }

  bool _say(String? error) {
    if (mounted) setState(() => _error = error);
    return false;
  }

  Future<void> _remove(Fact fact) async {
    final s = Strings.of(context);
    try {
      final undo = await ref
          .read(myWorkspaceProvider.notifier)
          .removeFact(fact);
      _say(null);
      if (!mounted) return;
      showTapishSnack(
        context,
        s.removed(fact.name),
        action: s.undo,
        onAction: () => undo().onError<SyncFailure>((_, _) => _say(s.notSaved)),
      );
    } on SyncFailure {
      _say(s.notSaved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final held = ref.watch(myWorkspaceProvider).requireValue.all(widget.kind);
    final names = {for (final fact in held) fact.name.toLowerCase()};
    final open = [
      for (final name in widget.suggestions)
        if (!names.contains(name.toLowerCase())) name,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.title,
            style: TapishType.headingSm.copyWith(color: c.ink),
          ),
        ),
        if (held.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              for (final fact in held)
                PickChip(
                  key: ValueKey(fact.id),
                  text: fact.name,
                  removes: true,
                  spoken: s.removeItem(fact.name),
                  onPressed: widget.enabled ? () => _remove(fact) : null,
                ),
            ],
          ),
        if (open.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              for (final name in open)
                PickChip(
                  text: name,
                  adds: true,
                  spoken: s.addItem(name),
                  onPressed: widget.enabled ? () => _add(name) : null,
                ),
            ],
          ),
        TapishField(
          label: widget.addLabel,
          controller: _text,
          focusNode: _focus,
          enabled: widget.enabled,
          error: _error,
          help: widget.suggestions.isEmpty
              ? widget.emptyHint ?? widget.help
              : widget.help,
          textInputAction: TextInputAction.done,
          keepsFocus: true,
          onSubmitted: (_) async {
            await commit();
            _focus.requestFocus();
          },
        ),
      ],
    );
  }
}
