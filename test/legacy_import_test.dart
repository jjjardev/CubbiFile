import 'dart:typed_data';

import 'package:cubbifile/domain/legacy_import.dart';
import 'package:cubbifile/export_block.dart';
import 'package:cubbifile/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('legacy Monofile app markers and bridge normalize to CubbiFile', () {
    const legacy = '''<!-- Monofile-Builder: 1
Intent: Weather
App-Id: com.example.weather
App-Version: 1.0.4
Schema-Version: 1
MinHost: 1.0
Permissions: none
Network: allowlist: api.open-meteo.com
-->
<!doctype html><html><head><title>Weather</title>
<script type="application/json" id="monofile-manifest">
{"id":"com.example.weather","name":"Weather","version":"1.0.4","minHost":"1.0","runtime":["html"],"permissions":[],"network":{"mode":"allowlist","allowlist":["api.open-meteo.com"]},"schema":{"version":1,"migrations":[{"to":1,"sql":"CREATE TABLE t (id INTEGER PRIMARY KEY);"}]}}
</script></head><body><script>
if (typeof monofile !== 'undefined') await monofile.db.query('SELECT * FROM t');
window.monofile = window.monofile;
</script></body></html>
<!-- monofile:data v1 sha256:aa bytes:1 schema:1 -->
AA==
<!-- /monofile:data -->''';
    final out = normalizeLegacyMonofileImport(legacy);
    expect(out, contains('CubbiFile-Builder: 1'));
    expect(out, contains('cubbifile-manifest'));
    expect(out, isNot(contains('monofile.db.query')));
    expect(out, contains('cubbifile.db.query'));
    expect(out, contains('window.cubbifile'));
    expect(out, contains('cubbifile:data'));
    expect(out, isNot(contains('Monofile')));
    expect(out, isNot(contains('monofile')));
    final manifest = parseManifest(stripExportBlock(out));
    expect(manifest?.id, 'com.example.weather');
    expect(manifest?.version, '1.0.4');
    expect(manifest?.declaredHosts, ['api.open-meteo.com']);
  });

  test('CubbiFile files pass through unchanged', () {
    const code =
        '<!doctype html><html><head><title>A</title>'
        '<script type="application/json" id="cubbifile-manifest">'
        '{"id":"com.test.a","name":"A","version":"1.0","minHost":"1.0",'
        '"runtime":["html"],"permissions":[],"network":{"mode":"deny","allowlist":[]},'
        '"schema":{"version":1,"migrations":[]}}</script></head><body></body></html>';
    expect(normalizeLegacyMonofileImport(code), code);
  });

  test(
    'legacy embedded monofile:data block is recovered after normalization',
    () async {
      const code =
          '<!doctype html><html><head><title>A</title>'
          '<script type="application/json" id="cubbifile-manifest">'
          '{"id":"com.test.a","name":"A","version":"1.0","minHost":"1.0",'
          '"runtime":["html"],"permissions":[],"network":{"mode":"deny","allowlist":[]},'
          '"schema":{"version":1,"migrations":[]}}</script></head><body></body></html>';
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      final modern = await encodeExportIsolated(
        code: code,
        dbBytes: bytes,
        schemaVersion: 1,
        isHtml: true,
      );
      // Simulate the older Monofile marker on both header and data block.
      final legacy = modern
          .replaceAll('CubbiFile-Builder', 'Monofile-Builder')
          .replaceAll('cubbifile-manifest', 'monofile-manifest')
          .replaceAll('cubbifile:data', 'monofile:data');
      final normalized = normalizeLegacyMonofileImport(legacy);
      final data = decodeExport(normalized);
      expect(data, isNotNull);
      expect(data!.bytes, bytes);
      expect(data.schemaVersion, 1);
      expect(stripExportBlock(normalized), isNot(contains(':data')));
    },
  );
}
