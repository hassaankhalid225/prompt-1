import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/money.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/unsaved.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/crm/presentation/task_form.dart';
import 'package:tapish/features/papers/presentation/content_editor.dart';
import 'package:tapish/features/papers/presentation/paper_editor.dart';
import 'package:tapish/features/projects/data/projects.dart';
import 'package:tapish/features/projects/domain/project.dart';
import 'package:tapish/features/projects/presentation/projects_screen.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PROJ-03.
class ProjectForm extends ConsumerWidget {
  const ProjectForm({super.key, this.id, this.clientId});

  final String? id;
  final String? clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final all = ref.watch(projectsProvider);
    if (!all.hasValue ||
        !ref.watch(clientsProvider).hasValue ||
        !ref.watch(myWorkspaceProvider).hasValue) {
      return SingleChildScrollView(child: ListSkeleton(label: s.startLoading));
    }
    final project = all.requireValue.where((p) => p.id == id).firstOrNull;
    if (id != null && project == null) {
      return StateMessage(
        icon: TapishIcons.projects,
        title: s.projectGone,
        action: s.back,
        onAction: () => context.go(Routes.projects),
      );
    }
    return _Form(project, clientId);
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.project, this.clientId);

  final Project? project;
  final String? clientId;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final Project? _project = widget.project;
  late String _name = _project?.name ?? '';
  late String _notes = _project?.notes ?? '';
  late String? _client = _project?.clientId ?? widget.clientId;
  late ProjectStatus _status = _project?.status ?? ProjectStatus.active;
  late DateTime? _starts = _project == null
      ? dayOf(DateTime.now())
      : _project.startsOn;
  late DateTime? _ends = _project?.endsOn;
  late String _currency =
      _project?.currency ??
      (ref.read(clientsProvider).value ?? const <Client>[])
          .where((c) => c.id == _client)
          .firstOrNull
          ?.currency ??
      ref.read(myWorkspaceProvider).requireValue.currency;
  late bool _shared = _project?.shared ?? true;
  final _budget = TextEditingController();
  final _hourly = TextEditingController();
  final Map<String, String> _errors = {};
  bool _changed = false;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final f = Formats.of(context);
    if (_project?.budget case final budget?) _budget.text = f.editable(budget);
    if (_project?.hourly case final hourly?) _hourly.text = f.editable(hourly);
  }

  @override
  void dispose() {
    _budget.dispose();
    _hourly.dispose();
    super.dispose();
  }

  void _set(VoidCallback change) => setState(() {
    change();
    _changed = true;
  });

  Future<void> _save() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final changes = ref.read(projectChangesProvider);
    int? minor(TextEditingController text) =>
        text.text.trim().isEmpty ? null : amountOf(text.text, _currency, f);
    setState(() {
      _errors
        ..clear()
        ..addAll({
          if (_name.trim().isEmpty) 'name': s.projectNoName,
          for (final (key, text) in [('budget', _budget), ('hourly', _hourly)])
            if (text.text.trim().isNotEmpty && minor(text) == null)
              key: s.priceWrong,
          if (_starts != null && _ends != null && _ends!.isBefore(_starts!))
            'ends': s.endsTooEarly,
        });
    });
    if (_errors.isNotEmpty || changes == null) return;
    final router = GoRouter.of(context);
    final fields = <String, Object?>{
      'name': _name.trim(),
      'client_id': _client,
      'status': _status.name,
      'notes': _notes.trim(),
      'starts_on': _starts == null ? null : dayText(_starts!),
      'ends_on': _ends == null ? null : dayText(_ends!),
      'currency': _currency,
      'budget_minor': minor(_budget),
      'hourly_minor': minor(_hourly),
      'shared': _shared,
    };
    var id = _project?.id;
    if (id == null) {
      id = await changes.add({
        for (final MapEntry(:key, :value) in fields.entries) key: ?value,
      });
    } else {
      await changes.edit(id, fields);
    }
    ref.read(unsavedProvider.notifier).set(unsaved: false);
    if (mounted) showTapishSnack(context, s.saved);
    router.go(Routes.project(id));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final clients = [
      for (final c in ref.watch(clientsProvider).value ?? const <Client>[])
        if (c.id == _client || c.archivedAt == null) c,
    ]..sort((a, b) => a.name.compareTo(b.name));
    return UnsavedForm(
      changed: _changed,
      child: PaperPage(
        title: _project?.name ?? s.newProject,
        back: _project == null ? Routes.projects : Routes.project(_project.id),
        main: [
          DocField(
            label: s.projectNameLabel,
            initial: _name,
            error: _errors['name'],
            onChanged: (text) => _set(() => _name = text),
          ),
          ChoiceField<String>(
            label: s.client,
            value: _client ?? '',
            searchLabel: s.searchClients,
            nothing: s.noClientMatch,
            options: {
              '': s.noClientChoice,
              for (final c in clients) c.id: c.name,
            },
            onPicked: (id) => _set(() {
              _client = id.isEmpty ? null : id;
              if (_project == null) {
                _currency =
                    clients.where((c) => c.id == id).firstOrNull?.currency ??
                    _currency;
              }
            }),
          ),
          if (_project != null)
            ChoiceField<ProjectStatus>(
              label: s.projectStatus,
              value: _status,
              options: {
                for (final status in ProjectStatus.values)
                  status: status.word(s),
              },
              onPicked: (status) => _set(() => _status = status),
            ),
          DateField(
            label: s.projectStarts,
            value: _starts,
            onChanged: (day) => _set(() => _starts = day),
          ),
          DateField(
            label: s.projectEnds,
            value: _ends,
            onChanged: (day) => _set(() => _ends = day),
          ),
          if (_errors['ends'] case final error?)
            Text(
              error,
              style: TapishType.bodySm.copyWith(color: context.colors.crimson),
            ),
          ChoiceField<String>(
            label: s.currency,
            value: _currency,
            options: CurrencyDialog.options(s),
            searchLabel: s.searchCurrencies,
            nothing: s.noCurrency,
            onPicked: (code) => _set(() => _currency = code),
          ),
          TapishField(
            label: s.projectBudget(_currency),
            controller: _budget,
            error: _errors['budget'],
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _set(() {}),
          ),
          TapishField(
            label: s.pricePerHour(_currency),
            controller: _hourly,
            help: s.projectHourlyHelp,
            error: _errors['hourly'],
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _set(() {}),
          ),
          DocField(
            label: s.notes,
            initial: _notes,
            lines: 4,
            longest: 5000,
            onChanged: (text) => _set(() => _notes = text),
          ),
          TapishCheck(
            label: s.projectShared,
            value: _shared,
            onChanged: (on) => _set(() => _shared = on),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(label: s.saveChanges, onPressed: _save),
          ),
        ],
      ),
    );
  }
}

/// PROJ-04: a part of a project with its own price.
class MilestoneDialog extends ConsumerStatefulWidget {
  const MilestoneDialog(this.project, {super.key, this.milestone});

  final Project project;
  final Milestone? milestone;

  @override
  ConsumerState<MilestoneDialog> createState() => _MilestoneDialogState();
}

class _MilestoneDialogState extends ConsumerState<MilestoneDialog> {
  late final _name = TextEditingController(text: widget.milestone?.name);
  final _price = TextEditingController();
  late DateTime? _due = widget.milestone?.dueOn;
  String? _nameError;
  String? _priceError;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final minor = widget.milestone?.minor;
    final currency = widget.project.currency;
    if (minor != null && currency != null) {
      _price.text = Formats.of(context).editable(Money(minor, currency));
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final currency = widget.project.currency;
    final typed = _price.text.trim();
    final minor = typed.isEmpty || currency == null
        ? null
        : amountOf(typed, currency, f);
    setState(() {
      _nameError = _name.text.trim().isEmpty ? s.milestoneNoName : null;
      _priceError = typed.isNotEmpty && currency != null && minor == null
          ? s.priceWrong
          : null;
    });
    if (_nameError != null || _priceError != null) return;
    await ref.read(projectChangesProvider)?.saveMilestone(widget.project, {
      ...?widget.milestone?.json,
      'id': widget.milestone?.id ?? ProjectChanges.newMilestoneId(),
      'name': _name.text.trim(),
      'minor': minor,
      'due_on': _due == null ? null : dayText(_due!),
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final m = widget.milestone;
    return TapishDialog(
      title: m == null ? s.addMilestone : s.changeMilestone,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        if (m != null && m.paperId == null)
          TapishButton(
            label: s.takeOff,
            kind: ButtonKind.secondary,
            onPressed: () async {
              await ref
                  .read(projectChangesProvider)
                  ?.removeMilestone(widget.project, m.id);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        TapishButton(label: s.saveChanges, onPressed: _save),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s4,
        children: [
          TapishField(label: s.itemName, controller: _name, error: _nameError),
          if (widget.project.currency case final currency?)
            TapishField(
              label: s.priceIn(currency),
              controller: _price,
              error: _priceError,
              keyboard: const TextInputType.numberWithOptions(decimal: true),
            ),
          DateField(
            label: s.dueDate,
            value: _due,
            onChanged: (day) => setState(() => _due = day),
          ),
        ],
      ),
    );
  }
}
