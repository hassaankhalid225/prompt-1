// The starting settings of the app against those of the database.
import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/features/alerts/domain/alerts.dart';

import 'sync_server_test.dart' show sql;

void main() {
  test('the app and the database start with the same choices', () async {
    for (final kind in AlertKind.values) {
      final found = await sql(
        "select private.alert_starts('${kind.name}')::text;",
      );
      final starts = [
        for (final way in AlertWay.values)
          switch (kind.starts(way)) {
            true => 't',
            false => 'f',
            null => 'NULL',
          },
      ];
      expect(found.trim(), '{${starts.join(',')}}', reason: kind.name);
    }
  });
}
