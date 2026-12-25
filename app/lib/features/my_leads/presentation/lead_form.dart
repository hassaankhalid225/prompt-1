import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/calendar.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Whether an open lead form holds words that are not saved.
class _Unsaved extends Notifier<bool> {
  @override
  bool build() => false;

  // A setter would hide that this is a change of state.
  // ignore: use_setters_to_change_properties
  void set({required bool unsaved}) => state = unsaved;
}

final _unsavedProvider = NotifierProvider<_Unsaved, bool>(_Unsaved.new);

/// Asks before typed words are lost, whichever way the form is left.
Future<bool> mayLeaveLeadForm(BuildContext context) async {
  final scope = ProviderScope.containerOf(context);
  if (!scope.read(_unsavedProvider)) return true;
  final s = Strings.of(context);
  final leave = await showTapishDialog<bool>(
    context,
    (context) => TapishDialog(
      title: s.discardTitle,
      text: s.discardText,
      actions: [
        TapishButton(
          label: s.discard,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context, true),
        ),
        TapishButton(
          label: s.keepEditing,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );
  if (leave ?? false) scope.read(_unsavedProvider.notifier).set(unsaved: false);
  return leave ?? false;
}

enum _Field { title, client, budget, link, about, company, email, phone }

/// CAP-03, and the same form for editing a lead.
class LeadForm extends ConsumerStatefulWidget {
  const LeadForm({super.key, this.lead});

  /// Null for a new lead.
  final MyLead? lead;

  @override
  ConsumerState<LeadForm> createState() => _LeadFormState();
}

class _LeadFormState extends ConsumerState<LeadForm> {
  final Map<_Field, TextEditingController> _text = {
    for (final f in _Field.values) f: TextEditingController(),
  };
  final Map<_Field, FocusNode> _focus = {
    for (final f in _Field.values) f: FocusNode(),
  };
  final Map<_Field, String> _errors = {};
  late final _Unsaved _unsaved = ref.read(_unsavedProvider.notifier);
  late String _currency;
  DateTime? _deadline;
  bool _more = false;
  bool _ready = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final lead = widget.lead;
    final value = lead?.value;
    _currency =
        value?.currency ??
        ref.read(myWorkspaceProvider).value?.currency ??
        'USD';
    _deadline = lead?.deadline;
    _more = [lead?.company, lead?.email, lead?.phone].nonNulls.isNotEmpty;
    if (lead == null) return;
    for (final (field, text) in [
      (_Field.title, lead.title),
      (_Field.client, lead.clientName),
      (
        _Field.budget,
        value == null ? null : Formats.of(context).editable(value),
      ),
      (_Field.link, lead.link),
      (_Field.about, lead.description),
      (_Field.company, lead.company),
      (_Field.email, lead.email),
      (_Field.phone, lead.phone),
    ]) {
      _text[field]!.text = text ?? '';
    }
  }

  @override
  void dispose() {
    for (final field in _Field.values) {
      _text[field]!.dispose();
      _focus[field]!.dispose();
    }
    super.dispose();
  }

  String _of(_Field field) => _text[field]!.text.trim();

  /// Contact details of a marketplace lead are neither asked for nor kept.
  String? get _marketplace => WebAddress.marketplace(_of(_Field.link));

  void _changed(_Field field) {
    _unsaved.set(unsaved: true);
    setState(() => _errors.remove(field));
  }

  bool _check() {
    final s = Strings.of(context);
    final email = _of(_Field.email);
    final budget = _of(_Field.budget);
    final link = _of(_Field.link);
    final errors = {
      if (_of(_Field.title).isEmpty) _Field.title: s.leadTitleEmpty,
      if (budget.isNotEmpty)
        _Field.budget: ?amountError(context, budget, _currency),
      if (link.isNotEmpty && !WebAddress.isValid(link))
        _Field.link: s.linkInvalid,
      if (_marketplace == null && email.isNotEmpty && !AuthRules.isEmail(email))
        _Field.email: s.emailInvalid,
    };
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      if (errors.containsKey(_Field.email)) _more = true;
    });
    final first = _Field.values.where(errors.containsKey).firstOrNull;
    if (first != null) _focus[first]!.requestFocus();
    return first == null;
  }

  Map<String, Object?> _values() {
    final budget = _of(_Field.budget);
    final money = budget.isEmpty
        ? null
        : Formats.of(context).parseMoney(budget, _currency);
    String? text(_Field field) => _of(field).isEmpty ? null : _of(field);
    final contact = _marketplace == null;
    return {
      'title': _of(_Field.title),
      'client_name': text(_Field.client),
      'value_minor': money?.minor,
      'value_currency': money?.currency,
      'deadline': _deadline?.toIso8601String().split('T').first,
      'link': text(_Field.link),
      'description': _of(_Field.about),
      'client_company': text(_Field.company),
      'client_email': contact ? text(_Field.email) : null,
      'client_phone': contact ? text(_Field.phone) : null,
    };
  }

  /// Only what differs, so that an edit does not touch what someone else is
  /// changing at the same time.
  Map<String, Object?> _changes(MyLead lead) {
    final before = <String, Object?>{
      'title': lead.title,
      'client_name': lead.clientName,
      'value_minor': lead.value?.minor,
      'value_currency': lead.value?.currency,
      'deadline': lead.deadline?.toIso8601String().split('T').first,
      'link': lead.link,
      'description': lead.description ?? '',
      'client_company': lead.company,
      'client_email': lead.email,
      'client_phone': lead.phone,
    };
    return {
      for (final MapEntry(:key, :value) in _values().entries)
        if (value != before[key]) key: value,
    };
  }

  Future<void> _save() async {
    final changes = ref.read(leadChangesProvider);
    if (_saving || changes == null || !_check()) return;
    final s = Strings.of(context);
    final router = GoRouter.of(context);
    final lead = widget.lead;
    setState(() => _saving = true);
    if (lead != null) {
      final edited = _changes(lead);
      if (edited.isNotEmpty) await changes.edit(lead.id, edited);
      _unsaved.set(unsaved: false);
      return router.go(Routes.myLead(lead.id));
    }
    final id = await changes.add({
      for (final MapEntry(:key, :value) in _values().entries)
        if (value != null && value != '') key: value,
    });
    _unsaved.set(unsaved: false);
    if (!mounted) return;
    showTapishSnack(
      context,
      s.leadAdded,
      action: s.undo,
      onAction: () async {
        await changes.remove(id);
        router.go(Routes.myLeads);
      },
    );
    router.go(Routes.myLead(id));
  }

  Widget _field(
    _Field field,
    String label, {
    int longest = 120,
    String? help,
    TextInputType? keyboard,
    int lines = 1,
    Widget? trailing,
  }) => TapishField(
    label: label,
    controller: _text[field],
    focusNode: _focus[field],
    help: help,
    error: _errors[field],
    keyboard: keyboard,
    lines: lines,
    trailing: trailing,
    inputFormatters: [LengthLimitingTextInputFormatter(longest)],
    textInputAction: lines == 1 ? TextInputAction.next : null,
    onChanged: (_) => _changed(field),
  );

  Future<void> _pickCurrency() async {
    final code = await showTapishDialog<String>(
      context,
      (_) => const CurrencyDialog(),
    );
    if (code == null || !mounted) return;
    setState(() => _currency = code);
    _changed(_Field.budget);
  }

  Future<void> _pickDeadline() async {
    final day = await showTapishDialog<DateTime>(
      context,
      (_) => CalendarDialog(
        title: Strings.of(context).deadline,
        today: DateTime.now(),
        selected: _deadline,
      ),
    );
    if (day == null || !mounted) return;
    _unsaved.set(unsaved: true);
    setState(() => _deadline = day);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final f = Formats.of(context);
    final lead = widget.lead;
    final deadline = _deadline;
    final past =
        deadline != null &&
        deadline.isBefore(DateUtils.dateOnly(DateTime.now()));
    return ColoredBox(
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
              maxWidth: TapishLayout.dialogWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: TapishSpace.s4,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    lead == null ? s.addLead : s.editLead,
                    style: TapishType.title.copyWith(color: c.ink),
                  ),
                ),
                _field(
                  _Field.title,
                  s.leadTitle,
                  longest: 200,
                  help: s.leadTitleHint,
                ),
                _field(_Field.client, s.clientName),
                _field(
                  _Field.budget,
                  s.budgetOptional,
                  longest: 20,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  trailing: TapishButton(
                    label: _currency,
                    kind: ButtonKind.ghost,
                    onPressed: _pickCurrency,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TapishSpace.s1h,
                  children: [
                    Text(
                      s.deadline,
                      style: TapishType.label.copyWith(color: c.ink),
                    ),
                    Wrap(
                      spacing: TapishSpace.s2,
                      children: [
                        TapishButton(
                          label: deadline == null
                              ? s.chooseDate
                              : f.day(deadline),
                          icon: TapishIcons.calendar,
                          kind: ButtonKind.secondary,
                          onPressed: _pickDeadline,
                        ),
                        if (deadline != null)
                          TapishIconButton(
                            icon: TapishIcons.close,
                            label: s.clearDate,
                            onPressed: () {
                              _unsaved.set(unsaved: true);
                              setState(() => _deadline = null);
                            },
                          ),
                      ],
                    ),
                    if (past)
                      Text(
                        s.datePassed,
                        style: TapishType.caption.copyWith(color: c.ink2),
                      ),
                  ],
                ),
                _field(
                  _Field.link,
                  s.linkField,
                  longest: 2000,
                  keyboard: TextInputType.url,
                ),
                if (_marketplace case final name?)
                  TapishBanner(
                    icon: TapishIcons.lock,
                    title: s.keepOnMarketplace(name),
                  ),
                _field(_Field.about, s.aboutLead, longest: 5000, lines: 5),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TapishButton(
                    label: s.moreDetails,
                    icon: _more
                        ? TapishIcons.chevronUp
                        : TapishIcons.chevronDown,
                    kind: ButtonKind.ghost,
                    onPressed: () => setState(() => _more = !_more),
                  ),
                ),
                if (_more) ...[
                  _field(_Field.company, s.company),
                  if (_marketplace == null) ...[
                    _field(
                      _Field.email,
                      s.email,
                      longest: 254,
                      keyboard: TextInputType.emailAddress,
                    ),
                    _field(
                      _Field.phone,
                      s.phone,
                      longest: 40,
                      keyboard: TextInputType.phone,
                    ),
                  ],
                ],
                TapishButton(
                  label: lead == null ? s.addLead : s.saveChanges,
                  large: true,
                  expand: true,
                  loading: _saving,
                  loadingLabel: s.working,
                  onPressed: _of(_Field.title).isEmpty ? null : _save,
                ),
                TapishButton(
                  label: s.cancel,
                  kind: ButtonKind.ghost,
                  large: true,
                  expand: true,
                  onPressed: () => context.go(
                    lead == null ? Routes.myLeads : Routes.myLead(lead.id),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
