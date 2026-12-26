import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/automation/data/automation.dart';
import 'package:tapish/features/sync/presentation/device.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final waysServerProvider = Provider<WaysServer?>((ref) => null);

/// Where the server takes requests of other programs. Null in the demo.
final hookAddressProvider = Provider<String?>((ref) => null);

/// The ways in which leads arrive, as the server has them now.
final AsyncNotifierProvider<WaysNotifier, LeadWays?> waysProvider =
    AsyncNotifierProvider.autoDispose(WaysNotifier.new);

class WaysNotifier extends AsyncNotifier<LeadWays?> {
  @override
  Future<LeadWays?> build() async {
    final server = ref.watch(waysServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    ref
      ..watch(onlineProvider)
      // Something arrived.
      ..watch(
        noticesProvider.select(
          (all) => all.value?.where((n) => n.kind == 'lead').length,
        ),
      );
    return server == null || id == null ? null : await server.all(id);
  }

  Future<T> _then<T>(
    Future<T> Function(WaysServer server, String id) act,
  ) async {
    final server = ref.read(waysServerProvider)!;
    final id = ref.read(myWorkspaceProvider).requireValue.id;
    final device = ref.read(deviceProvider);
    final result = await act(server, id);
    if (ref.mounted) state = AsyncData(await server.all(id));
    unawaited(device?.engine.sync());
    return result;
  }

  Future<LeadForm> form(String action, {String? id, Json data = const {}}) =>
      _then((s, room) => s.changeForm(room, action, id: id, data: data));

  Future<HookKeys?> hook(String action, {String? id, String? label}) =>
      _then((s, room) => s.changeHook(room, action, id: id, label: label));

  Future<void> mail(String action, [String? value]) =>
      _then((s, room) => s.changeMail(room, action, value));

  Future<String?> held(String id, String action) =>
      _then((s, _) => s.takeHeld(id, action));

  Future<int> clearHeld() => _then((s, room) => s.clearHeld(room));

  Future<void> handout(HandoutMode mode, List<String> people) =>
      _then((s, room) => s.setHandout(room, mode, people));

  Future<({int removed, int kept})> undoImport(
    String id, {
    bool again = false,
  }) => _then((s, _) => s.undoImport(id, again: again));
}

final FutureProviderFamily<List<HookRequest>, String> hookLogProvider =
    FutureProvider.autoDispose.family<List<HookRequest>, String>((
      ref,
      id,
    ) async {
      ref.watch(waysProvider);
      return await ref.watch(waysServerProvider)?.hookLog(id) ?? const [];
    });

typedef PickedFile = ({String name, Uint8List bytes});

/// Lets the person choose a spreadsheet. Null when they do not.
final pickSheetProvider = Provider<Future<PickedFile?> Function()>(
  (ref) => () async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'CSV',
          extensions: ['csv', 'tsv', 'txt'],
          mimeTypes: ['text/csv', 'text/tab-separated-values', 'text/plain'],
          uniformTypeIdentifiers: [
            'public.comma-separated-values-text',
            'public.tab-separated-values-text',
            'public.plain-text',
          ],
        ),
      ],
    );
    return file == null
        ? null
        : (name: file.name, bytes: await file.readAsBytes());
  },
);
