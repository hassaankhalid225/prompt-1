import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/papers/data/papers.dart';
import 'package:tapish/features/papers/domain/paper.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PAY-02: money that came in, went back, or will not come.
class PaymentDialog extends ConsumerStatefulWidget {
  const PaymentDialog(this.paper, {required this.left, super.key, this.method});

  final Paper paper;

  /// What is still to be paid, in the smallest unit.
  final int left;
  final PayMethod? method;

  @override
  ConsumerState<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<PaymentDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late PaymentKind _kind = widget.left > 0
      ? PaymentKind.payment
      : PaymentKind.refund;
  late PayMethod? _method = widget.method;
  DateTime _day = dayOf(DateTime.now());
  String? _error;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    if (widget.left > 0) {
      _amount.text = Formats.of(context)
          .editable(Money(widget.left, widget.paper.currency));
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final changes = ref.read(paperChangesProvider);
    if (changes == null) return;
    final currency = widget.paper.currency;
    final error = amountError(s, f, _amount.text, currency);
    if (error != null) return setState(() => _error = error);
    final minor = f.parseMoney(_amount.text, currency).minor;
    if (_kind == PaymentKind.refund && minor > widget.paper.paidMinor) {
      return setState(() => _error = s.refundTooMuch);
    }
    if (_kind == PaymentKind.writeOff && minor > widget.left) {
      return setState(() => _error = s.writeOffTooMuch);
    }
    final id = await changes.addPayment({
      'paper_id': widget.paper.id,
      'kind': _kind.name,
      'minor': minor,
      'paid_on': dayText(_day),
      'method': ?_method?.name,
      'note': _note.text.trim(),
    });
    if (!mounted) return;
    Navigator.pop(context);
    showTapishSnack(
      context,
      s.paymentSaved,
      action: s.undo,
      onAction: () => changes.removePayment(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final paid = widget.paper.paidMinor;
    return TapishDialog(
      title: s.recordPayment,
      text: s.recordPaymentText,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.saveChanges, onPressed: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          if (paid > 0)
            ChoiceField<PaymentKind>(
              label: s.paymentKind,
              value: _kind,
              options: {
                if (widget.left > 0) PaymentKind.payment: s.payKindPayment,
                PaymentKind.refund: s.payKindRefund,
                if (widget.left > 0) PaymentKind.writeOff: s.payKindWriteOff,
              },
              onPicked: (kind) => setState(() => _kind = kind),
            ),
          TapishField(
            label: s.amountIn(widget.paper.currency),
            controller: _amount,
            error: _error,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          DateField(
            label: s.paymentDay,
            needed: true,
            value: _day,
            onChanged: (day) =>
                setState(() => _day = day ?? dayOf(DateTime.now())),
          ),
          if (_kind != PaymentKind.writeOff)
            ChoiceField<PayMethod>(
              label: s.howTheyPay,
              value: _method,
              options: {for (final m in PayMethod.values) m: m.word(s)},
              onPicked: (method) => setState(() => _method = method),
            ),
          TapishField(
            label: s.note,
            controller: _note,
            inputFormatters: [LengthLimitingTextInputFormatter(500)],
          ),
        ],
      ),
    );
  }
}
