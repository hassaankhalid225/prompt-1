import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/text.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/crm/data/crm.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/my_leads/presentation/my_lead_detail.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

const _longest = 5000;

/// The notes of a lead or a client, with a field for a new one.
class LeadNotes extends ConsumerStatefulWidget {
  const LeadNotes({super.key, this.leadId, this.clientId});

  final String? leadId;
  final String? clientId;

  @override
  ConsumerState<LeadNotes> createState() => _LeadNotesState();
}

class _LeadNotesState extends ConsumerState<LeadNotes> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _add(LeadChanges changes) async {
    final body = _typed.text.trim();
    setState(_typed.clear);
    await changes.addNote(body, lead: widget.leadId, client: widget.clientId);
  }

  Future<void> _edit(LeadChanges changes, LeadNote note) async {
    final body = await showTapishDialog<String>(
      context,
      (_) => _EditNote(note.body),
    );
    if (body != null && body != note.body) {
      await changes.editNote(note.id, body);
    }
  }

  Future<void> _remove(LeadChanges changes, LeadNote note) async {
    final s = Strings.of(context);
    await changes.removeNote(note.id);
    if (!mounted) return;
    showTapishSnack(
      context,
      s.noteDeleted,
      action: s.undo,
      onAction: () => changes.bringNoteBack(note.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final changes = ref.watch(leadChangesProvider);
    final me = ref.watch(accountProvider)?.id;
    final notes = [
      for (final note in ref.watch(notesProvider).value ?? const <LeadNote>[])
        if (widget.leadId == null
            ? note.clientId == widget.clientId
            : note.leadId == widget.leadId)
          note,
    ]..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Overline(s.notes, color: c.ink)),
        const SizedBox(height: TapishSpace.s2),
        TapishField(
          label: s.newNote,
          controller: _typed,
          lines: 3,
          inputFormatters: [LengthLimitingTextInputFormatter(_longest)],
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: TapishSpace.s2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.addNote,
            kind: ButtonKind.secondary,
            onPressed: changes == null || _typed.text.trim().isEmpty
                ? null
                : () => _add(changes),
          ),
        ),
        const SizedBox(height: TapishSpace.s2),
        for (final note in notes)
          Container(
            padding: const EdgeInsets.symmetric(vertical: TapishSpace.s3),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.rule)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: TapishSpace.s1,
                    children: [
                      SelectableText(
                        note.body,
                        style: TapishType.body.copyWith(color: c.ink),
                      ),
                      Text(
                        Formats.of(context)
                            .age(s, DateTime.now().difference(note.addedAt)),
                        style: TapishType.caption.copyWith(color: c.ink3),
                      ),
                      if (note.waiting) const WaitingTag(),
                    ],
                  ),
                ),
                if (changes != null && note.isBy(me)) ...[
                  TapishIconButton(
                    icon: TapishIcons.edit,
                    label: s.editNote,
                    onPressed: () => _edit(changes, note),
                  ),
                  TapishIconButton(
                    icon: TapishIcons.trash,
                    label: s.deleteNote,
                    onPressed: () => _remove(changes, note),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _EditNote extends StatefulWidget {
  const _EditNote(this.body);

  final String body;

  @override
  State<_EditNote> createState() => _EditNoteState();
}

class _EditNoteState extends State<_EditNote> {
  late final _typed = TextEditingController(text: widget.body);

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.editNote,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(
          label: s.saveChanges,
          onPressed: _typed.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _typed.text.trim()),
        ),
      ],
      child: TapishField(
        label: s.note,
        controller: _typed,
        lines: 6,
        inputFormatters: [LengthLimitingTextInputFormatter(_longest)],
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
