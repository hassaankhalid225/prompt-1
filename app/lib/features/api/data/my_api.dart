import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/api/domain/api.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final apiServerProvider = Provider<ApiServer?>((ref) => null);

/// Where programs send their requests. Null in the demo.
final apiAddressProvider = Provider<String?>((ref) => null);

/// The keys and endpoints of the workspace.
final AsyncNotifierProvider<ApiNotifier, ApiSetup?> apiProvider =
    AsyncNotifierProvider.autoDispose(ApiNotifier.new);

class ApiNotifier extends AsyncNotifier<ApiSetup?> {
  @override
  Future<ApiSetup?> build() async {
    final server = ref.watch(apiServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    ref.watch(onlineProvider);
    return server == null || id == null ? null : await server.all(id);
  }

  Future<T> _then<T>(
    Future<T> Function(ApiServer server, String id) act,
  ) async {
    final server = ref.read(apiServerProvider)!;
    final id = ref.read(myWorkspaceProvider).requireValue.id;
    final result = await act(server, id);
    if (ref.mounted) state = AsyncData(await server.all(id));
    return result;
  }

  Future<String> makeKey(String name, Set<KeyRight> may, {int? days}) =>
      _then((s, room) => s.makeKey(room, name, may, days: days));

  Future<void> revokeKey(String id) =>
      _then((s, room) => s.revokeKey(room, id));

  Future<({String? id, String? secret})> endpoint(
    String action, {
    String? id,
    Json data = const {},
  }) => _then((s, room) => s.changeEndpoint(room, action, id: id, data: data));

  Future<bool> sendAgain(String delivery) =>
      _then((s, _) => s.sendAgain(delivery));
}

final FutureProviderFamily<List<Delivery>, String> deliveriesProvider =
    FutureProvider.autoDispose.family<List<Delivery>, String>((ref, id) async {
      ref.watch(apiProvider);
      return await ref.watch(apiServerProvider)?.log(id) ?? const [];
    });
