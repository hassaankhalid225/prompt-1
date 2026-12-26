import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/assistant/data/chats.dart';
import 'package:tapish/features/assistant/domain/chat.dart';
import 'package:tapish/features/crm/presentation/crm_words.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// AST-02.
class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  final _find = TextEditingController();
  int _shown = 30;

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  Future<void> _rename(Chat chat) async {
    final title = await showTapishDialog<String>(
      context,
      (_) => _Rename(chat.title),
    );
    if (title == null) return;
    await ref.read(chatChangesProvider)?.rename(chat.id, title);
  }

  Future<void> _remove(Chat chat) async {
    final s = Strings.of(context);
    final changes = ref.read(chatChangesProvider);
    await changes?.remove([chat.id]);
    if (!mounted) return;
    showTapishSnack(
      context,
      s.chatDeleted,
      action: s.undo,
      onAction: () => changes?.bringBack(chat.id),
    );
  }

  /// AST-07.
  Future<void> _clear(List<Chat> all) async {
    final yes = await showTapishDialog<bool>(context, (context) {
      final s = Strings.of(context);
      return TapishDialog(
        title: s.chatsClearTitle,
        text: s.chatsClearText(all.length),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.chatsClearAll,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      );
    });
    if (yes ?? false) {
      await ref.read(chatChangesProvider)?.remove([for (final c in all) c.id]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final now = DateTime.now();
    final all = ref.watch(chatsProvider).value;
    final counts = <String, int>{};
    for (final m
        in ref.watch(chatMessagesProvider).value ?? const <ChatMessage>[]) {
      counts[m.chatId] = (counts[m.chatId] ?? 0) + 1;
    }
    final words = _find.text.trim().toLowerCase();
    final found = [
      for (final chat in all ?? const <Chat>[])
        if (chat.title.toLowerCase().contains(words)) chat,
    ];
    return SettingsPage(
      title: s.chatsTitle,
      backTo: Routes.assistant,
      backLabel: s.chatsBack,
      children: [
        if (all == null)
          ListSkeleton(label: s.startLoading)
        else if (all.isEmpty)
          StateMessage(
            icon: TapishIcons.assistant,
            title: s.chatsNone,
            action: s.astNew,
            onAction: () => context.go(Routes.assistant),
          )
        else ...[
          TapishField(
            label: s.chatsFind,
            showLabel: false,
            hint: s.chatsFind,
            icon: TapishIcons.search,
            controller: _find,
            onChanged: (_) => setState(() {}),
          ),
          if (found.isEmpty) Text(s.chatsNoMatch, style: TapishType.body),
          for (final chat in found.take(_shown))
            Row(
              key: ValueKey(chat.id),
              children: [
                Expanded(
                  child: MenuRow(
                    label: chat.title,
                    icon: TapishIcons.assistant,
                    detail: s.chatLine(
                      momentWords(s, f, chat.lastAt, now),
                      counts[chat.id] ?? 0,
                    ),
                    onPressed: () => context.go(Routes.chat(chat.id)),
                  ),
                ),
                TapishIconButton(
                  icon: TapishIcons.edit,
                  label: s.chatRename(chat.title),
                  onPressed: () => _rename(chat),
                ),
                TapishIconButton(
                  icon: TapishIcons.trash,
                  label: s.chatDelete(chat.title),
                  onPressed: () => _remove(chat),
                ),
              ],
            ),
          if (found.length > _shown)
            TapishButton(
              label: s.chatsMore,
              kind: ButtonKind.secondary,
              onPressed: () => setState(() => _shown += 30),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TapishButton(
              label: s.chatsClear,
              icon: TapishIcons.trash,
              kind: ButtonKind.ghost,
              onPressed: () => _clear(all),
            ),
          ),
        ],
      ],
    );
  }
}

class _Rename extends StatefulWidget {
  const _Rename(this.title);

  final String title;

  @override
  State<_Rename> createState() => _RenameState();
}

class _RenameState extends State<_Rename> {
  late final _title = TextEditingController(text: widget.title);
  bool _missing = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return setState(() => _missing = true);
    Navigator.pop(context, title);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TapishDialog(
      title: s.chatRenameTitle,
      actions: [
        TapishButton(
          label: s.cancel,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.pop(context),
        ),
        TapishButton(label: s.saveChanges, onPressed: _save),
      ],
      child: TapishField(
        label: s.nameWord,
        controller: _title,
        error: _missing ? s.nameMissing : null,
        inputFormatters: [LengthLimitingTextInputFormatter(80)],
        onSubmitted: (_) => _save(),
      ),
    );
  }
}
