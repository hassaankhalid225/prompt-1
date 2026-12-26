import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/domain/auth_rules.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

enum _Field {
  name,
  company,
  person,
  role,
  email,
  phone,
  days,
  payNotes,
  rate,
  address,
  taxId,
  marketplace,
}

/// CLI-03. A new client also takes its first person.
class ClientForm extends ConsumerStatefulWidget {
  const ClientForm({super.key, this.client});

  final Client? client;

  @override
  ConsumerState<ClientForm> createState() => _ClientFormState();
}

class _ClientFormState extends ConsumerState<ClientForm> {
  final Map<_Field, TextEditingController> _text = {
    for (final field in _Field.values) field: TextEditingController(),
  };
  final Map<_Field, FocusNode> _focus = {
    for (final field in _Field.values) field: FocusNode(),
  };
  final Map<_Field, String> _errors = {};
  final GlobalKey<WordListState> _tagsKey = GlobalKey();
  late final Unsaved _unsaved = ref.read(unsavedProvider.notifier);
  late final Client? _client = widget.client;
  late bool _company = _client?.isCompany ?? true;
  late bool _direct = _client?.marketplace == null;
  late String? _country = _client?.country;
  late String? _zone = _client?.timeZone;
  late PayMethod? _pays = _client?.payMethod;
  late List<String> _tags = _client?.tags ?? const [];
  late String _currency =
      _client?.currency ??
      ref.read(myWorkspaceProvider).value?.currency ??
      'USD';
  late String _rateCurrency = _client?.hourly?.currency ?? _currency;
  bool _ready = false;
  bool _anyway = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final client = _client;
    if (_ready || client == null) return;
    _ready = true;
    for (final (field, text) in [
      (_Field.name, client.name),
      (_Field.company, client.company),
      (_Field.days, client.paymentDays?.toString()),
      (_Field.payNotes, client.paymentNotes),
      (
        _Field.rate,
        client.hourly == null
            ? null
            : Formats.of(context).editable(client.hourly!),
      ),
      (_Field.address, client.address),
      (_Field.taxId, client.taxId),
      (_Field.marketplace, client.marketplace),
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

  void _set(VoidCallback change) {
    _unsaved.set(unsaved: true);
    setState(change);
  }

  bool _check() {
    final s = Strings.of(context);
    final days = _of(_Field.days);
    final email = _of(_Field.email);
    final rate = _of(_Field.rate);
    final errors = {
      if (_of(_Field.name).isEmpty) _Field.name: s.clientNameEmpty,
      if (email.isNotEmpty && !AuthRules.isEmail(email))
        _Field.email: s.emailInvalid,
      if (days.isNotEmpty &&
          !(RegExp(r'^\d{1,3}$').hasMatch(days) && int.parse(days) <= 365))
        _Field.days: s.paymentTermsWrong,
      if (rate.isNotEmpty)
        _Field.rate: ?amountError(s, Formats.of(context), rate, _rateCurrency),
      if (!_direct && _of(_Field.marketplace).isEmpty)
        _Field.marketplace: s.marketplaceEmpty,
    };
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    final first = _Field.values.where(errors.containsKey).firstOrNull;
    if (first != null) _focus[first]!.requestFocus();
    return first == null;
  }

  Map<String, Object?> _values() {
    String? text(_Field field) => _of(field).isEmpty ? null : _of(field);
    final rate = text(_Field.rate);
    final hourly = rate == null
        ? null
        : Formats.of(context).parseMoney(rate, _rateCurrency);
    return {
      'name': _of(_Field.name),
      'kind': _company ? 'company' : 'individual',
      'company': _company ? '' : _of(_Field.company),
      'country': _country,
      'time_zone': _zone,
      'currency': _currency,
      'payment_days': switch (text(_Field.days)) {
        final days? => int.parse(days),
        null => null,
      },
      'pay_method': _pays?.name,
      'payment_notes': _of(_Field.payNotes),
      'hourly_minor': hourly?.minor,
      'hourly_currency': hourly?.currency,
      'address': _of(_Field.address),
      'tax_id': _of(_Field.taxId),
      'tags': _tags,
      // Where a client came from stays with it (Rule C6).
      if (_client?.wonFrom == null)
        'marketplace': _direct ? null : _of(_Field.marketplace),
    };
  }

  Future<void> _save() async {
    final changes = ref.read(crmChangesProvider);
    if (_saving ||
        changes == null ||
        !(_tagsKey.currentState?.commit() ?? true) ||
        !_check()) {
      return;
    }
    final router = GoRouter.of(context);
    final s = Strings.of(context);
    setState(() => _saving = true);
    final values = _values();
    final client = _client;
    if (client != null) {
      final before = client.fields;
      final hourly = {'hourly_minor', 'hourly_currency'};
      bool differs(String key) {
        final (now, then) = (values[key], before[key]);
        return now is List<String>
            ? !listEquals(now, client.tags)
            : now != then && !(now == '' && then == null);
      }

      final changed = values.keys.where(differs).toSet();
      if (changed.any(hourly.contains)) changed.addAll(hourly);
      if (changed.isNotEmpty) {
        await changes.editClient(client.id, {
          for (final key in changed) key: values[key],
        });
      }
      _unsaved.set(unsaved: false);
      return router.go(Routes.client(client.id));
    }
    final person = _of(_Field.person);
    final email = _of(_Field.email).toLowerCase();
    final id = await changes.addClient(
      {
        for (final MapEntry(:key, :value) in values.entries)
          if (value != null && value != '' && !(value is List && value.isEmpty))
            key: value,
      },
      person.isEmpty && email.isEmpty && _of(_Field.phone).isEmpty
          ? null
          : {
              'name': person.isNotEmpty
                  ? person
                  : email.isNotEmpty
                  ? email
                  : _of(_Field.name),
              if (_of(_Field.role).isNotEmpty) 'role': _of(_Field.role),
              if (email.isNotEmpty) 'email': email,
              if (_of(_Field.phone).isNotEmpty) 'phone': _of(_Field.phone),
              'is_primary': true,
              'gets_invoices': true,
            },
    );
    _unsaved.set(unsaved: false);
    if (mounted) showTapishSnack(context, s.clientAdded);
    router.go(Routes.client(id));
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
    onChanged: (_) => _set(() => _errors.remove(field)),
  );

  Future<void> _pickCurrency(ValueChanged<String> set) async {
    final code = await showTapishDialog<String>(
      context,
      (_) => const CurrencyDialog(),
    );
    if (code != null && mounted) _set(() => set(code));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final client = _client;
    final same = client != null || _anyway
        ? const <(Client, SameBy)>[]
        : sameClients(
            ref.watch(clientsProvider).value ?? const [],
            ref.watch(contactsProvider).value ?? const [],
            name: _of(_Field.name),
            company: _of(_Field.company),
            email: _of(_Field.email),
            phone: _of(_Field.phone),
          );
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
                    client == null ? s.newClient : s.changeClientTitle,
                    style: TapishType.title.copyWith(color: c.ink),
                  ),
                ),
                _field(_Field.name, s.clientNameLabel),
                TapishSegmented<bool>(
                  options: {true: s.typeCompany, false: s.typeIndividual},
                  value: _company,
                  onChanged: (company) => _set(() => _company = company),
                ),
                if (!_company) _field(_Field.company, s.companyName),
                if (client == null) ...[
                  Semantics(
                    header: true,
                    child: Overline(s.firstPerson, color: c.ink),
                  ),
                  _field(_Field.person, s.personName),
                  _field(_Field.role, s.personRole, longest: 60),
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
                if (same.isNotEmpty)
                  TapishBanner(
                    title: s.mayBeSame,
                    text: [
                      for (final (client, reason) in same)
                        '${client.name} · ${switch (reason) {
                          SameBy.email => s.sameEmail,
                          SameBy.phone => s.samePhone,
                          SameBy.name => s.sameName,
                        }}',
                    ].join('\n'),
                    action: Wrap(
                      spacing: TapishSpace.s2,
                      children: [
                        TapishButton(
                          label: s.openIt,
                          kind: ButtonKind.secondary,
                          onPressed: () =>
                              context.go(Routes.client(same.first.$1.id)),
                        ),
                        TapishButton(
                          label: s.addAnyway,
                          kind: ButtonKind.ghost,
                          onPressed: () => setState(() => _anyway = true),
                        ),
                      ],
                    ),
                  ),
                Semantics(
                  header: true,
                  child: Overline(s.detailsTitle, color: c.ink),
                ),
                ChoiceField<String>(
                  label: s.country,
                  value: _country,
                  options: {
                    for (final MapEntry(key: code, value: (name, _))
                        in regions.entries)
                      code: name,
                  },
                  searchLabel: s.searchRegions,
                  nothing: s.noRegion,
                  onPicked: (code) => _set(() => _country = code),
                ),
                ChoiceField<String>(
                  label: s.timeZone,
                  value: _zone,
                  options: {
                    for (final zone in timeZones)
                      zone: zone.replaceAll('_', ' '),
                  },
                  searchLabel: s.searchZones,
                  nothing: s.noZone,
                  onPicked: (zone) => _set(() => _zone = zone),
                ),
                ChoiceField<String>(
                  label: s.currency,
                  value: _currency,
                  options: CurrencyDialog.options(s),
                  searchLabel: s.searchCurrencies,
                  nothing: s.noCurrency,
                  onPicked: (code) => _set(() => _currency = code),
                ),
                ChoiceField<PayMethod>(
                  label: s.howTheyPay,
                  value: _pays,
                  options: {
                    for (final method in PayMethod.values)
                      method: method.word(s),
                  },
                  onPicked: (method) => _set(() => _pays = method),
                ),
                _field(
                  _Field.days,
                  s.paymentTerms,
                  longest: 3,
                  help: s.paymentTermsHelp,
                  keyboard: TextInputType.number,
                ),
                _field(_Field.payNotes, s.paymentNotes, longest: 500, lines: 2),
                _field(
                  _Field.rate,
                  s.clientRate,
                  longest: 20,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  trailing: TapishButton(
                    label: _rateCurrency,
                    kind: ButtonKind.ghost,
                    onPressed: () =>
                        _pickCurrency((code) => _rateCurrency = code),
                  ),
                ),
                _field(
                  _Field.address,
                  s.billingAddress,
                  longest: 500,
                  lines: 3,
                ),
                _field(_Field.taxId, s.taxId, longest: 40, help: s.taxIdHelp),
                WordList(
                  key: _tagsKey,
                  title: s.tags,
                  addLabel: s.addTag,
                  words: _tags,
                  most: 20,
                  longest: 30,
                  onChanged: (tags) => _set(() => _tags = tags),
                ),
                if (client?.wonFrom == null) ...[
                  Text(
                    s.howWeWork,
                    style: TapishType.label.copyWith(color: c.ink),
                  ),
                  TapishSegmented<bool>(
                    options: {true: s.workDirect, false: s.workMarketplace},
                    value: _direct,
                    onChanged: (direct) => _set(() => _direct = direct),
                  ),
                  if (!_direct)
                    _field(_Field.marketplace, s.marketplaceName, longest: 60),
                ],
                TapishButton(
                  label: client == null ? s.newClient : s.saveChanges,
                  large: true,
                  expand: true,
                  loading: _saving,
                  loadingLabel: s.working,
                  onPressed: _save,
                ),
                TapishButton(
                  label: s.cancel,
                  kind: ButtonKind.ghost,
                  large: true,
                  expand: true,
                  onPressed: () => context.go(
                    client == null ? Routes.clients : Routes.client(client.id),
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

/// CLI-04.
class ContactDialog extends ConsumerStatefulWidget {
  const ContactDialog({required this.clientId, super.key, this.contact});

  final String clientId;
  final Contact? contact;

  @override
  ConsumerState<ContactDialog> createState() => _ContactDialogState();
}

class _ContactDialogState extends ConsumerState<ContactDialog> {
  late final Contact? _contact = widget.contact;
  late final _name = TextEditingController(text: _contact?.name);
  late final _role = TextEditingController(text: _contact?.role);
  late final _email = TextEditingController(text: _contact?.email);
  late final _phone = TextEditingController(text: _contact?.phone);
  late bool _primary = _contact?.primary ?? false;
  late bool _invoices = _contact?.getsInvoices ?? false;
  bool _checked = false;

  @override
  void dispose() {
    for (final text in [_name, _role, _email, _phone]) {
      text.dispose();
    }
    super.dispose();
  }

  bool get _emailWrong =>
      _email.text.trim().isNotEmpty && !AuthRules.isEmail(_email.text.trim());

  Future<void> _save() async {
    setState(() => _checked = true);
    final changes = ref.read(crmChangesProvider);
    if (_name.text.trim().isEmpty || _emailWrong || changes == null) return;
    await changes.saveContact(widget.clientId, _contact?.id, {
      'name': _name.text.trim(),
      'role': _role.text.trim(),
      'email': _email.text.trim().isEmpty
          ? null
          : _email.text.trim().toLowerCase(),
      'phone': _phone.text.trim(),
      'is_primary': _primary,
      'gets_invoices': _invoices,
    }, ref.read(contactsOfProvider(widget.clientId)));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _remove() async {
    final changes = ref.read(crmChangesProvider);
    if (changes == null) return;
    final s = Strings.of(context);
    final undo = await changes.removeContact(
      _contact!,
      ref.read(contactsOfProvider(widget.clientId)),
    );
    if (!mounted) return;
    showTapishSnack(context, s.personRemoved, action: s.undo, onAction: undo);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final email = _email.text.trim().toLowerCase();
    final others = ref.watch(contactsProvider).value ?? const <Contact>[];
    final elsewhere = email.isEmpty
        ? null
        : others
              .where((p) => p.email == email && p.clientId != widget.clientId)
              .firstOrNull;
    final taken = elsewhere == null
        ? null
        : (ref.watch(clientsProvider).value ?? const <Client>[])
              .where((c) => c.id == elsewhere.clientId)
              .firstOrNull;
    return TapishDialog(
      title: _contact == null ? s.addPerson : s.editPerson,
      actions: [
        if (_contact != null)
          TapishButton(
            label: s.removePerson,
            kind: ButtonKind.ghost,
            onPressed: _remove,
          ),
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: _contact == null ? s.addPerson : s.saveChanges,
          onPressed: _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(
            label: s.personName,
            controller: _name,
            error: _checked && _name.text.trim().isEmpty
                ? s.personNameEmpty
                : null,
            inputFormatters: [LengthLimitingTextInputFormatter(120)],
            onChanged: (_) => setState(() {}),
          ),
          TapishField(
            label: s.personRole,
            controller: _role,
            inputFormatters: [LengthLimitingTextInputFormatter(60)],
          ),
          TapishField(
            label: s.email,
            controller: _email,
            keyboard: TextInputType.emailAddress,
            error: _checked && _emailWrong ? s.emailInvalid : null,
            inputFormatters: [LengthLimitingTextInputFormatter(254)],
            onChanged: (_) => setState(() {}),
          ),
          if (taken != null) TapishBanner(title: s.emailTaken(taken.name)),
          TapishField(
            label: s.phone,
            controller: _phone,
            keyboard: TextInputType.phone,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
          ),
          if (!(_contact?.primary ?? false))
            TapishCheck(
              kind: CheckKind.toggle,
              label: s.primaryContact,
              value: _primary,
              onChanged: (on) => setState(() => _primary = on),
            ),
          TapishCheck(
            kind: CheckKind.toggle,
            label: s.getsInvoices,
            value: _invoices,
            onChanged: (on) => setState(() => _invoices = on),
          ),
        ],
      ),
    );
  }
}
