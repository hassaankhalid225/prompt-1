import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// The addresses of the records this person opened last in the workspace that
/// is open, the newest first. They stay on the device.
final recentProvider = NotifierProvider<RecentNotifier, List<String>>(
  RecentNotifier.new,
);

class RecentNotifier extends Notifier<List<String>> {
  static const most = 8;

  String get _key =>
      'recent.${ref.read(demoProvider) ? 'demo' : ref.read(myWorkspaceProvider).value?.id}';

  @override
  List<String> build() {
    ref.watch(myWorkspaceProvider.select((w) => w.value?.id));
    return ref.read(preferencesProvider).getStringList(_key) ?? const [];
  }

  static final _record = RegExp(
    '^/(?:leads|clients|projects/work|documents/(?:proposal|contract)|money/invoice)'
    r'/(?!new|held|import|suggestions)[^/]+$',
  );

  /// Keeps [path] when it is the address of a record.
  void opened(String path) {
    if (!_record.hasMatch(path) || state.firstOrNull == path) return;
    _store([path, ...state.where((p) => p != path)].take(most).toList());
  }

  void clear() => _store(const []);

  void _store(List<String> next) {
    state = next;
    unawaited(ref.read(preferencesProvider).setStringList(_key, next));
  }
}
