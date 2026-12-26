import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/sync/data/local_store.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';

void main() {
  test('one workspace is removed and the other stays', () async {
    final store = LocalStore(NativeDatabase.memory());
    addTearDown(store.close);
    for (final workspace in ['a', 'b']) {
      await store.insertRecord(workspace, SyncTable.leads, {'title': 'Lead'});
    }
    await store.forget('a');
    expect(await store.countUnsent('a'), 0);
    expect(await store.watch('a', SyncTable.leads).first, isEmpty);
    expect(await store.countUnsent('b'), 1);
    expect(await store.watch('b', SyncTable.leads).first, hasLength(1));
  });
}
