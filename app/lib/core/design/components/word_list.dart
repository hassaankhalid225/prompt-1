import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// A list of short words: a chip for each, and a field for one more. A form
/// calls [WordListState.commit] before it saves, so that a word that is still
/// in the field is not lost.
class WordList extends StatefulWidget {
  const WordList({
    required this.title,
    required this.addLabel,
    required this.words,
    required this.onChanged,
    super.key,
    this.suggestions = const [],
    this.help,
    this.most = 30,
    this.longest = 40,
  });

  final String title;
  final String addLabel;
  final List<String> words;

  /// Null when it cannot be changed now.
  final ValueChanged<List<String>>? onChanged;
  final List<String> suggestions;
  final String? help;
  final int most;
  final int longest;

  @override
  State<WordList> createState() => WordListState();
}

class WordListState extends State<WordList> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Adds what is in the field. False when it could not be added.
  bool commit() {
    final typed = [
      for (final part in _text.text.split(RegExp(r'[,\n]')))
        if (part.trim().isNotEmpty) part.trim(),
    ];
    if (typed.isEmpty) return true;
    return _add(typed);
  }

  bool _add(List<String> typed) {
    final s = Strings.of(context);
    final words = [...widget.words];
    for (final word in typed) {
      final known = words.any((w) => w.toLowerCase() == word.toLowerCase());
      if (known) continue;
      if (words.length >= widget.most) {
        setState(() => _error = s.listFull(widget.most));
        return false;
      }
      words.add(word.characters.take(widget.longest).toString().trim());
    }
    _text.clear();
    setState(() => _error = null);
    if (words.length != widget.words.length) widget.onChanged?.call(words);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = Strings.of(context);
    final change = widget.onChanged;
    final held = {for (final word in widget.words) word.toLowerCase()};
    final open = [
      for (final word in widget.suggestions)
        if (!held.contains(word.toLowerCase())) word,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        Text(widget.title, style: TapishType.label.copyWith(color: c.ink)),
        if (widget.words.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              for (final word in widget.words)
                PickChip(
                  text: word,
                  removes: true,
                  spoken: s.removeItem(word),
                  onPressed: change == null
                      ? null
                      : () => change([
                          for (final other in widget.words)
                            if (other != word) other,
                        ]),
                ),
            ],
          ),
        if (open.isNotEmpty)
          Wrap(
            spacing: TapishSpace.s2,
            children: [
              for (final word in open)
                PickChip(
                  text: word,
                  adds: true,
                  spoken: s.addItem(word),
                  onPressed: change == null ? null : () => _add([word]),
                ),
            ],
          ),
        TapishField(
          label: widget.addLabel,
          controller: _text,
          focusNode: _focus,
          enabled: change != null,
          error: _error,
          help: widget.help,
          inputFormatters: [LengthLimitingTextInputFormatter(500)],
          textInputAction: TextInputAction.done,
          keepsFocus: true,
          onSubmitted: (_) {
            commit();
            _focus.requestFocus();
          },
        ),
      ],
    );
  }
}
