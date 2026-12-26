import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Something on a page that keeps what was typed when the page is left.
abstract interface class Saves {
  /// Stores what was typed. False when it is not allowed or was not stored;
  /// it then says why and stays.
  Future<bool> commit();
}

/// A field that stores itself when the person leaves it.
class SavingField extends StatefulWidget {
  const SavingField({
    required this.label,
    required this.initial,
    required this.save,
    super.key,
    this.check,
    this.help,
    this.longest = 80,
    this.lines = 1,
    this.keyboard,
    this.enabled = true,
    this.onChanged,
    this.controller,
  });

  final String label;

  /// The stored value, as it is shown.
  final String initial;

  /// Stores the trimmed text. Empty takes the value away. Can be called after
  /// the page is gone, so it must not use its `ref` or context.
  final Future<void> Function(String text) save;

  /// The message for text that is not allowed. Not asked about empty text.
  /// Like [save], it must not use a `ref` or context.
  final String? Function(String text)? check;
  final String? help;
  final int longest;
  final int lines;
  final TextInputType? keyboard;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;

  @override
  State<SavingField> createState() => SavingFieldState();
}

class SavingFieldState extends State<SavingField> implements Saves {
  late final TextEditingController _text =
      widget.controller ?? TextEditingController();
  final _focus = FocusNode();
  late String _stored = widget.initial;
  String? _error;
  bool _failed = false;
  bool _saved = false;
  bool _cut = false;

  @override
  void initState() {
    super.initState();
    _text.text = widget.initial;
    _focus.addListener(() {
      if (!_focus.hasFocus) unawaited(commit());
    });
  }

  @override
  void dispose() {
    // A page can close before the field hears that it lost the focus. What was
    // typed is stored then too, unless it is not allowed.
    final text = _text.text.trim();
    final save = widget.save;
    if (text != _stored && (text.isEmpty || widget.check?.call(text) == null)) {
      unawaited(
        Future.microtask(() => save(text)).onError<SyncFailure>((_, _) {}),
      );
    }
    if (widget.controller == null) _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Puts [text] in the field and stores it.
  Future<bool> set(String text) {
    _text.text = text;
    return commit();
  }

  /// Checks and stores again although the text is the same: something it
  /// depends on has changed.
  Future<bool> recheck() {
    if (_text.text.trim().isEmpty) return Future.syncValue(true);
    _stored = '';
    return commit();
  }

  @override
  Future<bool> commit() async {
    final text = _text.text.trim();
    final error = text.isEmpty ? null : widget.check?.call(text);
    if (error != null) {
      _show(error: error);
      return false;
    }
    if (text == _stored) {
      if (_error != null) _show();
      return true;
    }
    final before = _stored;
    // Set first, so that leaving the field and "Continue" save it once.
    _stored = text;
    try {
      await widget.save(text);
      _show(saved: true);
      return true;
    } on SyncFailure {
      _stored = before;
      _show(failed: true);
      return false;
    }
  }

  void _show({String? error, bool failed = false, bool saved = false}) {
    if (!mounted) return;
    setState(() {
      _failed = failed;
      _error = failed ? Strings.of(context).notSaved : error;
      _saved = saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final length = _text.text.characters.length;
    final limit = f.integer(widget.longest);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TapishField(
          label: widget.label,
          controller: _text,
          focusNode: _focus,
          enabled: widget.enabled,
          keyboard: widget.keyboard,
          lines: widget.lines,
          error: _error,
          help: _cut
              ? s.cutText(limit)
              : length >= widget.longest * .8
              ? s.counter(f.integer(length), limit)
              : _saved
              ? s.saved
              : widget.help,
          inputFormatters: [
            TextInputFormatter.withFunction((before, typed) {
              final all = typed.text.characters;
              _cut =
                  all.length > widget.longest &&
                  all.length > before.text.characters.length + 1;
              if (all.length <= widget.longest) return typed;
              final kept = all.take(widget.longest).toString();
              return TextEditingValue(
                text: kept,
                selection: TextSelection.collapsed(offset: kept.length),
              );
            }),
          ],
          onChanged: (typed) {
            setState(() => _saved = false);
            widget.onChanged?.call(typed);
          },
          onSubmitted: widget.lines == 1 ? (_) => commit() : null,
        ),
        if (_failed)
          TapishButton(
            label: s.tryAgain,
            kind: ButtonKind.ghost,
            icon: TapishIcons.retry,
            onPressed: commit,
          ),
      ],
    );
  }
}
