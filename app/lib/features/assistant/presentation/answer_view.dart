import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/assistant/domain/answer_text.dart';
import 'package:tapish/features/assistant/domain/chat.dart';

/// The text of an answer. Only records can be opened: a web address stays
/// plain text.
class AnswerView extends StatefulWidget {
  const AnswerView(this.text, {super.key, this.onOpen});

  final String text;
  final ValueChanged<About>? onOpen;

  @override
  State<AnswerView> createState() => _AnswerViewState();
}

class _AnswerViewState extends State<AnswerView> {
  final List<TapGestureRecognizer> _taps = [];

  void _clear() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  InlineSpan _span(Piece piece, TextStyle style) {
    final bold = piece.bold
        ? style.copyWith(fontVariations: const [FontVariation('wght', 600)])
        : style;
    final about = piece.about;
    if (about == null || widget.onOpen == null) {
      return TextSpan(text: piece.text, style: bold);
    }
    final tap = TapGestureRecognizer()..onTap = () => widget.onOpen!(about);
    _taps.add(tap);
    return TextSpan(
      text: piece.text,
      style: bold.copyWith(
        fontVariations: const [FontVariation('wght', 600)],
        decoration: TextDecoration.underline,
        decorationColor: context.colors.ink3,
      ),
      recognizer: tap,
      mouseCursor: SystemMouseCursors.click,
    );
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final style = TapishType.bodyLg.copyWith(color: context.colors.ink);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: TapishSpace.s2,
      children: [
        for (final line in readAnswer(widget.text))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (line.mark case final mark?)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: TapishSpace.s1,
                    end: TapishSpace.s2,
                  ),
                  child: Text(mark, style: style),
                ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [for (final p in line.pieces) _span(p, style)],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
