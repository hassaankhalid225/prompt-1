import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/platform/save_file.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/auth/presentation/auth_parts.dart';
import 'package:tapish/features/settings/data/export.dart';
import 'package:tapish/features/settings/presentation/confirm_identity.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/support/data/my_support.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/sync/presentation/sign_out.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Hands a finished file to the person. A test puts its own in.
final saveFileProvider =
    Provider<Future<void> Function(String name, Uint8List bytes, String type)>(
      (ref) => saveFile,
    );

enum _Task { workspace, account, delete }

/// SET-08 to SET-11: taking the data along, and deleting the account.
class DataScreen extends ConsumerStatefulWidget {
  const DataScreen({super.key});

  @override
  ConsumerState<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends ConsumerState<DataScreen> {
  _Task? _busy;
  String? _error;

  Future<void> _run(_Task task, Future<void> Function() work) async {
    if (_busy != null) return;
    setState(() {
      _busy = task;
      _error = null;
    });
    final s = Strings.of(context);
    try {
      await work();
    } on SyncFailure catch (failure) {
      if (!mounted) return;
      setState(
        () => _error = switch (failure) {
          NoConnection() => s.noServer,
          WorkspaceHasPeople() => s.deleteHasPeople,
          _ when task == _Task.delete => s.deleteFailed,
          _ => s.exportFailed,
        },
      );
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  /// A name that every file system takes.
  static String _fileName(String name, String ending) {
    final plain = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final day = const Formats(date: DateStyle.iso).day(DateTime.now());
    return 'tapish-$plain-$day.$ending';
  }

  Future<void> _exportWorkspace() => _run(_Task.workspace, () async {
    // What waits on this device belongs in the export too.
    await ref.read(deviceProvider)?.engine.sync();
    final workspace = ref.read(myWorkspaceProvider).requireValue;
    final bytes = await Export(
      ref.read(rowServerProvider)!,
      audit: workspace.role == MemberRole.owner
          ? ref.read(supportServerProvider)?.wholeAudit
          : null,
    ).workspace(workspace.id);
    await ref.read(saveFileProvider)(
      _fileName(workspace.name, 'zip'),
      bytes,
      'application/zip',
    );
  });

  Future<void> _exportAccount() => _run(_Task.account, () async {
    final account = ref.read(accountProvider)!;
    final bytes = await Export(ref.read(rowServerProvider)!)
        .account(account.id, account.email);
    await ref.read(saveFileProvider)(
      _fileName('account', 'json'),
      bytes,
      'application/json',
    );
  });

  Future<void> _delete() async {
    final s = Strings.of(context);
    final workspace = ref.read(myWorkspaceProvider).value;
    final sure = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.deleteTitle,
        text: s.deleteText(workspace?.name ?? ''),
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.deleteAccount,
            kind: ButtonKind.destructive,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!(sure ?? false) || !mounted) return;
    if (!await confirmIdentity(context, s.toDeleteAccount) || !mounted) return;
    final router = GoRouter.of(context);
    // This screen is gone before everything is done.
    final container = ProviderScope.containerOf(context, listen: false);
    await _run(_Task.delete, () async {
      await container.read(rowServerProvider)!.requestDeletion();
      await clearAndSignOut(container, everywhere: true);
      router.go(Routes.deleting);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final ready = ref.watch(myWorkspaceProvider).hasValue && _busy == null;
    return SettingsPage(
      title: s.data,
      children: [
        if (_error != null)
          TapishBanner(title: _error!, kind: BannerKind.error),
        SettingsSection(
          title: s.export,
          text: s.exportText,
          children: [
            if (ref.watch(myWorkspaceProvider).value?.manages ?? true)
              OnlineButton(
                label: s.exportWorkspace,
                kind: ButtonKind.secondary,
                busy: _busy == _Task.workspace,
                onPressed: ready ? _exportWorkspace : null,
              ),
            OnlineButton(
              label: s.exportAccount,
              kind: ButtonKind.secondary,
              busy: _busy == _Task.account,
              onPressed: _busy == null ? _exportAccount : null,
            ),
          ],
        ),
        SettingsSection(
          title: s.deleteAccount,
          text: s.deleteLine,
          children: [
            OnlineButton(
              label: s.deleteAccount,
              kind: ButtonKind.destructive,
              busy: _busy == _Task.delete,
              onPressed: _busy == null ? _delete : null,
            ),
          ],
        ),
      ],
    );
  }
}
