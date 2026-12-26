import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/calendar.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/web_address.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/add_lead.dart';
import 'package:tapish/features/my_leads/presentation/lead_words.dart';
import 'package:tapish/features/scoring/data/scores.dart';
import 'package:tapish/features/settings/presentation/region_screen.dart'
    show regionOptions;
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum _Field {
  title,
  client,
  budget,
  upTo,
  link,
  about,
  company,
  email,
  phone,
  hires,
  spent,
  rating,
  applicants,
}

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
  late final Unsaved _unsaved = ref.read(unsavedProvider.notifier);
  final GlobalKey<WordListState> _skillsKey = GlobalKey();
  final GlobalKey<WordListState> _tagsKey = GlobalKey();
  late String _currency;
  DateTime? _deadline;
  BudgetKind? _kind;
  Relationship? _relationship;
  List<String> _skills = const [];
  List<String> _tags = const [];
  String? _country;
  bool? _verified;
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
    if (lead == null) return;
    final budget = lead.budget;
    final client = lead.client;
    _kind = budget?.kind;
    _relationship = lead.relationship;
    _skills = lead.skills;
    _tags = lead.tags;
    _country = lead.country;
    _verified = client.paymentVerified;
    _more =
        [
          lead.company,
          lead.email,
          lead.phone,
          lead.country,
        ].nonNulls.isNotEmpty ||
        _tags.isNotEmpty ||
        client.toJson().isNotEmpty;
    final f = Formats.of(context);
    for (final (field, text) in [
      (_Field.title, lead.title),
      (_Field.client, lead.clientName),
      (_Field.budget, value == null ? null : f.editable(value)),
      (
        _Field.upTo,
        budget?.maxMinor == null
            ? null
            : f.editable(Money(budget!.maxMinor!, budget.currency)),
      ),
      (_Field.hires, client.hires?.toString()),
      (
        _Field.spent,
        switch (client.spent) {
          Budget(:final minor, :final currency) when currency == _currency =>
            f.editable(Money(minor, currency)),
          _ => null,
        },
      ),
      (
        _Field.rating,
        switch (client.ratingTenths) {
          final tenths? => '${tenths ~/ 10}${f.number.point}${tenths % 10}',
          null => null,
        },
      ),
      (_Field.applicants, client.applicants?.toString()),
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
  String? get _marketplace =>
      widget.lead?.marketplace ?? Marketplaces.ofLink(_of(_Field.link));

  /// What a link says about the marketplace stays for the life of the lead.
  bool get _newTag =>
      widget.lead?.marketplace == null &&
      Marketplaces.ofLink(_of(_Field.link)) != null;

  void _set(VoidCallback change) {
    _unsaved.set(unsaved: true);
    setState(change);
  }

  int? _rating() {
    final match = RegExp(r'^([0-5])(?:[.,](\d))?$')
        .firstMatch(_of(_Field.rating));
    if (match == null) return null;
    final tenths = int.parse(match[1]!) * 10 + int.parse(match[2] ?? '0');
    return tenths <= 50 ? tenths : null;
  }

  int? _number(_Field field) => int.tryParse(_of(field));

  void _changed(_Field field) {
    _unsaved.set(unsaved: true);
    setState(() => _errors.remove(field));
  }

  bool _check() {
    final s = Strings.of(context);
    final email = _of(_Field.email);
    final budget = _of(_Field.budget);
    final upTo = _of(_Field.upTo);
    final spent = _of(_Field.spent);
    final link = _of(_Field.link);
    bool wrongNumber(_Field field) =>
        _of(field).isNotEmpty && !RegExp(r'^\d{1,5}$').hasMatch(_of(field));
    final errors = {
      if (_of(_Field.title).isEmpty) _Field.title: s.leadTitleEmpty,
      if (budget.isNotEmpty)
        _Field.budget: ?amountError(
          Strings.of(context),
          Formats.of(context),
          budget,
          _currency,
        ),
      if (upTo.isNotEmpty)
        _Field.upTo: ?amountError(
          Strings.of(context),
          Formats.of(context),
          upTo,
          _currency,
        ),
      if (spent.isNotEmpty)
        _Field.spent: ?amountError(
          Strings.of(context),
          Formats.of(context),
          spent,
          _currency,
        ),
      for (final field in [_Field.hires, _Field.applicants])
        if (wrongNumber(field)) field: s.wholeNumber,
      if (_of(_Field.rating).isNotEmpty && _rating() == null)
        _Field.rating: s.ratingWrong('4${Formats.of(context).number.point}8'),
      if (link.isNotEmpty && !WebAddress.isValid(link))
        _Field.link: s.linkInvalid,
      if (_marketplace == null && email.isNotEmpty && !AuthRules.isEmail(email))
        _Field.email: s.emailInvalid,
    };
    if (upTo.isNotEmpty &&
        !errors.containsKey(_Field.upTo) &&
        !errors.containsKey(_Field.budget)) {
      final f = Formats.of(context);
      final most = f.parseMoney(upTo, _currency).minor;
      final least = budget.isEmpty ? null : f.parseMoney(budget, _currency);
      if (least == null || most <= least.minor) {
        errors[_Field.upTo] = s.budgetOrder;
      }
    }
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      if (errors.keys.any((field) => field.index > _Field.about.index)) {
        _more = true;
      }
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
    final f = Formats.of(context);
    Money? amount(_Field field) =>
        _of(field).isEmpty ? null : f.parseMoney(_of(field), _currency);
    final spent = amount(_Field.spent);
    final before = widget.lead?.client ?? const ClientSignals();
    // Spending in another currency is not in the form, so it stays.
    final kept = before.spent?.currency == _currency ? null : before.spent;
    final client = {
      ...before.toJson(),
      'payment_verified': _verified,
      'hires': _number(_Field.hires),
      'spent': spent?.minor ?? kept?.minor,
      'spent_currency': spent?.currency ?? kept?.currency,
      'rating_tenths': _rating(),
      'applicants': _number(_Field.applicants),
    }..removeWhere((_, value) => value == null);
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
      'budget_max_minor': amount(_Field.upTo)?.minor,
      'budget_kind': money == null ? null : _kind?.name,
      'relationship': _relationship?.name,
      'skills': _skills,
      'tags': _tags,
      'client_country': _country,
      'client_signals': client,
      if (_newTag) ...{'marketplace': _marketplace, 'marketplace_from': 'link'},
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
      'budget_max_minor': lead.budget?.maxMinor,
      'budget_kind': lead.budget?.kind?.name,
      'relationship': lead.relationship?.name,
      'skills': lead.skills,
      'tags': lead.tags,
      'client_country': lead.country,
      'client_signals': lead.client.toJson(),
    };
    final values = _values();
    bool differs(String key) => switch ((values[key], before[key])) {
      (final List<Object?> a, final List<Object?> b) => !listEquals(a, b),
      (final Map<Object?, Object?> a, final Map<Object?, Object?> b) =>
        !mapEquals(a, b),
      (final a, final b) => a != b,
    };
    const budget = {
      'value_minor', 'value_currency', 'budget_max_minor', 'budget_kind', //
    };
    final changed = values.keys.where(differs).toSet();
    // The parts of a budget belong together.
    if (changed.any(budget.contains)) changed.addAll(budget);
    if (changed.isEmpty) return const {};
    // What a person writes is no longer read from the text.
    final mine = {
      for (final key in changed)
        if (budget.contains(key)) 'value' else key,
    };
    final sources = {
      for (final MapEntry(:key, :value) in lead.fieldSources.entries)
        if (!mine.contains(key)) key: value,
    };
    final doubts = [
      for (final doubt in lead.doubts)
        if (!mine.contains(doubt == 'currency' ? 'value' : doubt)) doubt,
    ];
    return {
      for (final key in changed) key: values[key],
      if (sources.length != lead.fieldSources.length) 'field_sources': sources,
      if (doubts.length != lead.doubts.length) 'doubts': doubts,
      if (lead.needsDetails &&
          (values['value_minor'] != null || _skills.isNotEmpty))
        'needs_details': false,
    };
  }

  Future<void> _save() async {
    final changes = ref.read(leadChangesProvider);
    final lists = [_skillsKey, _tagsKey];
    if (_saving ||
        changes == null ||
        lists.any((key) => !(key.currentState?.commit() ?? true)) ||
        !_check()) {
      return;
    }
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
    final values = _values();
    final about = SimpleReader.findFlags(_of(_Field.about));
    final now = DateTime.now();
    final fresh = await isNewLead(
      context,
      ref,
      LeadIdentity(
        title: _of(_Field.title),
        capturedAt: now,
        link: values['link'] as String?,
        client: values['client_name'] as String?,
        company: values['client_company'] as String?,
        email: values['client_email'] as String?,
        budget: values['value_minor'] == null
            ? null
            : '${values['value_minor']} ${values['value_currency']}',
      ),
    );
    if (!fresh) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    final id = await changes.add({
      for (final MapEntry(:key, :value) in values.entries)
        if (value != null &&
            value != '' &&
            !(value is List && value.isEmpty) &&
            !(value is Map && value.isEmpty))
          key: value,
      'source': LeadSource.typed.name,
      if (about.isNotEmpty)
        'flags': {
          for (final MapEntry(:key, :value) in about.entries) key.name: value,
        },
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
                if (_of(_Field.budget).isNotEmpty) ...[
                  _field(
                    _Field.upTo,
                    s.budgetUpTo,
                    longest: 20,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  _Answers(
                    label: s.budgetKind,
                    options: {
                      BudgetKind.fixed: s.fixedPrice,
                      BudgetKind.hourly: s.hourly,
                    },
                    value: _kind,
                    onChanged: (kind) => _set(() => _kind = kind),
                  ),
                ],
                ChoiceField<Relationship>(
                  label: s.howKnow,
                  value: _relationship,
                  options: {
                    for (final known in Relationship.values)
                      known: known.word(s),
                  },
                  onPicked: (known) => _set(() => _relationship = known),
                ),
                WordList(
                  key: _skillsKey,
                  title: s.skillsNeeded,
                  addLabel: s.addSkillNeeded,
                  words: _skills,
                  suggestions: ref
                      .watch(scoreBasisProvider)
                      .skills
                      .take(12)
                      .toList(),
                  onChanged: (skills) => _set(() => _skills = skills),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: TapishSpace.s1,
                    children: [
                      Expanded(
                        child: ChoiceField<String>(
                          label: s.country,
                          value: _country,
                          options: regionOptions(),
                          searchLabel: s.searchRegions,
                          nothing: s.noRegion,
                          onPicked: (code) => _set(() => _country = code),
                        ),
                      ),
                      if (_country != null)
                        TapishIconButton(
                          icon: TapishIcons.close,
                          label: s.removeItem(s.country),
                          onPressed: () => _set(() => _country = null),
                        ),
                    ],
                  ),
                  WordList(
                    key: _tagsKey,
                    title: s.tags,
                    addLabel: s.addTag,
                    words: _tags,
                    most: 20,
                    onChanged: (tags) => _set(() => _tags = tags),
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      s.clientHistory,
                      style: TapishType.headingSm.copyWith(color: c.ink),
                    ),
                  ),
                  _Answers(
                    label: s.paymentField,
                    options: {true: s.yes, false: s.no},
                    value: _verified,
                    onChanged: (yes) => _set(() => _verified = yes),
                  ),
                  _field(
                    _Field.hires,
                    s.hiresField,
                    longest: 6,
                    keyboard: TextInputType.number,
                  ),
                  _field(
                    _Field.spent,
                    s.spentField,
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
                  _field(
                    _Field.rating,
                    s.ratingField,
                    longest: 4,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  _field(
                    _Field.applicants,
                    s.applicantsField,
                    longest: 6,
                    keyboard: TextInputType.number,
                  ),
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

/// A question with two answers. A second tap takes the answer back.
class _Answers<T extends Object> extends StatelessWidget {
  const _Answers({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Map<T, String> options;
  final T? value;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: TapishSpace.s1h,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: TapishType.label.copyWith(color: context.colors.ink),
          ),
        ),
        Wrap(
          spacing: TapishSpace.s2,
          children: [
            for (final MapEntry(key: option, value: text) in options.entries)
              PickChip(
                text: text,
                selected: option == value,
                onPressed: () => onChanged(option == value ? null : option),
              ),
          ],
        ),
      ],
    ),
  );
}
