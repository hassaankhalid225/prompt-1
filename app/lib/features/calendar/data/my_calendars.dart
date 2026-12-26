import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/calendar/domain/calendars.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// Null in a build without a server. Set in main().
final calendarServerProvider = Provider<CalendarServer?>((ref) => null);

/// How the person's calendar is joined with others.
final AsyncNotifierProvider<CalendarsNotifier, CalendarLinks?>
calendarsProvider = AsyncNotifierProvider.autoDispose(CalendarsNotifier.new);

class CalendarsNotifier extends AsyncNotifier<CalendarLinks?> {
  @override
  Future<CalendarLinks?> build() async {
    final server = ref.watch(calendarServerProvider);
    final id = ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    ref.watch(onlineProvider);
    return server == null || id == null ? null : await server.all(id);
  }

  Future<T> _then<T>(
    Future<T> Function(CalendarServer server, String workspace) act,
  ) async {
    final server = ref.read(calendarServerProvider)!;
    final id = ref.read(myWorkspaceProvider).requireValue.id;
    final result = await act(server, id);
    final all = await server.all(id);
    if (ref.mounted) state = AsyncData(all);
    return result;
  }

  Future<String> makeFeed() => _then((s, room) => s.makeFeed(room));
  Future<void> setFeed({Set<FeedPart>? parts, bool? names}) =>
      _then((s, room) => s.setFeed(room, parts: parts, names: names));
  Future<void> endFeed() => _then((s, room) => s.endFeed(room));
  Future<void> remove(String id) => _then((s, room) => s.remove(room, id));
  Future<void> read(String id) => _then((s, _) => s.read(id));

  Future<void> add(String name, String address) => _then((s, room) async {
    final id = await s.add(room, name, address);
    try {
      await s.read(id);
    } on SyncFailure {
      // It is stored. The server reads it within minutes.
    }
  });
}
