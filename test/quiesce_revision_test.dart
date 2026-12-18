import 'dart:io';

import 'package:cubbifile/models.dart';
import 'package:cubbifile/storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'quiesce is ref-counted and defers code revision until release',
    () async {
      final tmp = await Directory.systemTemp.createTemp('cubbifile-quiesce-');
      addTearDown(() async {
        if (await tmp.exists()) await tmp.delete(recursive: true);
      });
      final store = CubbiFileStore()..debugSetRoot(tmp);
      final app = AppMeta(
        uuid: '11111111-1111-4111-8111-111111111111',
        name: 'Q',
        format: 'html',
        source: 'test',
        contentHash: '0',
        createdAt: DateTime(2026),
        lastOpenedAt: DateTime(2026),
      );
      final rev = store.codeRevision(app.uuid);
      var bumps = 0;
      rev.addListener(() => bumps++);
      var listenerCalls = 0;
      store.addQuiesceListener(app.uuid, () async {
        listenerCalls++;
      });

      await store.quiesceApp(app.uuid);
      await store.quiesceApp(app.uuid);
      expect(store.isQuiesced(app.uuid), isTrue);
      expect(listenerCalls, 1, reason: 'listeners fire only on first quiesce');

      await store.appDir(app.uuid).create(recursive: true);
    await store.writeCodeAtomically(app, '<html>v2</html>');
      expect(bumps, 0, reason: 'reload waits for the quiesce barrier to lift');

      store.unquiesceApp(app.uuid);
      expect(store.isQuiesced(app.uuid), isTrue, reason: 'still nested');
      expect(bumps, 0);

      store.unquiesceApp(app.uuid);
      expect(store.isQuiesced(app.uuid), isFalse);
      expect(bumps, 1, reason: 'deferred code change notifies on release');

      await store.writeCodeAtomically(app, '<html>v3</html>');
      expect(bumps, 2, reason: 'unquiesced writes notify immediately');
    },
  );
}
