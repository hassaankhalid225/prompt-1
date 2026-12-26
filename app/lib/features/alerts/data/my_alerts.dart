import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/platform/push_state.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final alertServerProvider = Provider<AlertServer?>((ref) => null);

/// The notifications of this device. Set in main().
final devicePushProvider = Provider<DevicePush>((ref) => const NoPush());

/// Whether this device can show them, and whether it does.
final FutureProvider<PushState> pushStateProvider = FutureProvider.autoDispose(
  (ref) => ref.watch(devicePushProvider).state(),
);

/// How the person is told outside the app.
final AsyncNotifierProvider<AlertsNotifier, AlertSetup?> alertsProvider =
    AsyncNotifierProvider.autoDispose(AlertsNotifier.new);

class AlertsNotifier extends AsyncNotifier<AlertSetup?> {
  @override
  Future<AlertSetup?> build() async {
    final server = ref.watch(alertServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    ref.watch(onlineProvider);
    if (server == null || id == null) return null;
    return await _load(server, id);
  }

  /// Where this device keeps its number. The server gives out no addresses.
  static const kept = 'push_device';

  Future<AlertSetup> _load(AlertServer server, String id) async {
    final setup = await server.all(id);
    final here = ref.read(preferencesProvider).getString(kept);
    return setup.at(setup.devices.any((d) => d.id == here) ? here : null);
  }

  Future<T> _then<T>(
    Future<T> Function(AlertServer server, String workspace) act,
  ) async {
    final server = ref.read(alertServerProvider)!;
    final id = ref.read(myWorkspaceProvider).requireValue.id;
    final result = await act(server, id);
    if (ref.mounted) state = AsyncData(await _load(server, id));
    return result;
  }

  Future<void> again() => _then((_, _) async {});

  /// False: the person or the device did not allow it.
  Future<bool> turnOn() async {
    final push = ref.read(devicePushProvider);
    final key = state.value?.services.pushKey;
    final ticket = await push.turnOn(key);
    ref.invalidate(pushStateProvider);
    if (ticket == null) return false;
    final preferences = ref.read(preferencesProvider);
    await _then(
      (s, _) async =>
          await preferences.setString(kept, await s.addDevice(ticket.json)),
    );
    return true;
  }

  Future<void> turnOffHere() async {
    final push = ref.read(devicePushProvider);
    final address = await push.address();
    final here = state.value?.here;
    await _then((s, _) => s.forget(id: here, address: address));
    await push.turnOff();
    ref.invalidate(pushStateProvider);
  }

  Future<void> forget(String id) => _then((s, _) => s.forget(id: id));
  Future<void> setDetails(String id, {required bool on}) =>
      _then((s, _) => s.setDetails(id, on: on));
  Future<void> disconnect(String id) => _then((s, _) => s.disconnect(id));
  Future<String> code(String channel) =>
      _then((s, room) => s.code(room, channel));
  Future<String> finishSlack(String code, String secret) =>
      _then((s, _) => s.finishSlack(code, secret));
  Future<void> test() => _then((s, room) => s.test(room));
}
