// Regression receipts for the coherence/bug-free refactor:
// denied-capability re-ask, journal approval restore, Convert prompt
// template syntax/header, Python relay session, backup header AAD.
import 'dart:convert';
import 'dart:io';

import 'package:cubbifile/encrypted_backup.dart';
import 'package:cubbifile/models.dart';
import 'package:cubbifile/prompt_kit.dart';
import 'package:cubbifile/python_host.dart';
import 'package:cubbifile/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('upgrade approvals (D8/§4)', () {
    test('previously denied capabilities are re-asked and can be approved', () {
      final meta = AppMeta(
        uuid: '11111111-1111-4111-8111-111111111111',
        name: 'A',
        format: 'html',
        source: 'test',
        contentHash: '0',
        createdAt: DateTime(2026),
        lastOpenedAt: DateTime(2026),
        deniedPermissions: const ['notifications'],
        deniedHosts: const ['api.example.com'],
      );
      final manifest = Manifest(
        id: 'com.test.a',
        name: 'A',
        schemaVersion: 2,
        permissions: const ['notifications'],
        networkAllowlist: const ['api.example.com'],
        migrations: const [
          Migration(
            1,
            'CREATE TABLE t(id INTEGER PRIMARY KEY, created_at TEXT);',
          ),
        ],
      );
      final plan = planCodeUpgrade(meta, manifest);
      expect(plan.newPermissions, ['notifications']);
      expect(plan.newHosts, ['api.example.com']);

      final resolved = resolveUpgradeApprovals(
        const InteractiveUpgradeApprovalPolicy(
          approvedNewPermissions: {'notifications'},
          approvedNewHosts: {'api.example.com'},
        ),
        approvedPermissions: meta.approvedPermissions,
        deniedPermissions: meta.deniedPermissions,
        approvedHosts: meta.approvedHosts,
        deniedHosts: meta.deniedHosts,
        declaredPermissions: manifest.declaredPermissions,
        declaredHosts: manifest.declaredHosts,
        newPermissions: plan.newPermissions,
        newHosts: plan.newHosts,
      );
      expect(resolved.approvedPermissions, ['notifications']);
      expect(resolved.deniedPermissions, isEmpty);
      expect(resolved.approvedHosts, ['api.example.com']);
      expect(resolved.deniedHosts, isEmpty);
    });
  });

  group('upgrade intent journal (D90/D34)', () {
    late CubbiFileStore store;
    late Directory tmp;

    setUp(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      tmp = await Directory.systemTemp.createTemp('cubbifile-journal-');
      store = CubbiFileStore()..debugSetRoot(tmp);
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test(
      'reconcile restores pre-upgrade approvals after interrupted swap',
      () async {
        final a = AppMeta(
          uuid: '22222222-2222-4222-8222-222222222222',
          name: 'B',
          format: 'html',
          source: 'test',
          contentHash: '0',
          schemaVersion: 1,
          createdAt: DateTime(2026),
          lastOpenedAt: DateTime(2026),
          approvedPermissions: const [],
          approvedHosts: const [],
        );
        store.apps.add(a);
        await store.save();
        await store.appDir(a.uuid).create(recursive: true);
        await store.writeCodeAtomically(a, '<html>v1</html>');
        final snap = await store.takeSnapshot(a, 'preupgrade');
        // Journal is written before the swap (with pre-upgrade approvals);
        // then simulate an upgrade that approved capabilities before
        // crashing after save() and before clearUpgradeIntent().
        await store.writeUpgradeIntent(a, snap.path);
        a
          ..version = '2.0'
          ..schemaVersion = 2
          ..approvedPermissions = ['notifications']
          ..approvedHosts = ['api.example.com'];
        await store.save();

        await store.reconcileUpgradeIntents();
        expect(a.version, '1.0');
        expect(a.schemaVersion, 1);
        expect(a.approvedPermissions, isEmpty);
        expect(a.approvedHosts, isEmpty);
        expect(await store.intentFile(a).exists(), isFalse);
      },
    );
  });

  group('Convert prompt and Python relay (D84/D55)', () {
    test('Convert manifest templates have balanced SQL and format headers', () {
      for (final fmt in [AppFormat.html, AppFormat.python, AppFormat.hybrid]) {
        final prompt = buildConverterPrompt(
          sourceCode: fmt == AppFormat.python ? 'print(1)' : '<html></html>',
        );
        final sqlLine = RegExp(
          r'"sql":"(CREATE TABLE items [^"]+)"',
        ).firstMatch(prompt)?.group(1);
        expect(sqlLine, isNotNull, reason: fmt.name);
        final opens = '('.allMatches(sqlLine!).length;
        final closes = ')'.allMatches(sqlLine).length;
        expect(opens, closes, reason: '$fmt: $sqlLine');
        expect(sqlLine, contains('created_at'));
      }
      final py = buildConverterPrompt(sourceCode: 'print(1)');
      expect(py, contains('# CubbiFile-Builder: 1'));
      expect(py, isNot(contains('<!-- CubbiFile-Builder: 1')));
      final html = buildConverterPrompt(sourceCode: '<html></html>');
      expect(html, contains('<!-- CubbiFile-Builder: 1'));
    });

    test(
      'host-generated Python scripts carry relay session and never expose rawCall',
      () {
        final page = pythonHostPage('Tool', relayToken: 'relay-abc');
        expect(page, contains("var relaySession = \"relay-abc\""));
        expect(page, contains("relay('py."));
        expect(page, isNot(contains("_rawCall('py.")));
        final hybrid = hybridRuntimeScript([
          'print(1)',
        ], relayToken: 'relay-xyz');
        expect(hybrid, contains('relaySession'));
        expect(hybrid, contains("relay('py.'+method,args)"));
        expect(hybrid, isNot(contains("_rawCall('py.")));
      },
    );
  });

  group('backup header AAD (D101)', () {
    test('tampering with tagBytes fails authentication', () async {
      const plain = '<html>hello</html>';
      final bytes = backupToBytes(
        plaintext: utf8.encode(plain),
        password: 'correct-horse',
        appName: 'Monofile-Builder Demo',
      );
      final envelope = utf8.decode(bytes);
      final obj = jsonDecode(envelope) as Map<String, dynamic>;
      (obj['cipher'] as Map<String, dynamic>)['tagBytes'] = 99;
      final tampered = jsonEncode(obj);
      expect(
        () => parseBakEnvelope(tampered),
        throwsA(isA<BakAuthException>()),
      );
      // Untampered envelope with the same app name still round-trips.
      expect(restoreFromBytes(bytes, password: 'correct-horse'), plain);
    });
  });
}
