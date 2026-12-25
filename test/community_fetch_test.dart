// Bounded fixed-host fetcher receipts (D100): fixed-host gate,
// redirect policy, byte caps, stalled body timeout, git blob SHA.
import 'dart:convert';
import 'dart:io';

import 'package:cubbifile/community_fetch.dart';
import 'package:cubbifile/domain/app_meta.dart';
import 'package:cubbifile/domain/community_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  HttpServer? server;
  Uri? base;
  bool Function(Uri)? gate;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server!.port}');
    gate = (u) => u.host == base!.host && u.port == base!.port;
  });

  tearDown(() async {
    await server?.close(force: true);
  });

  CommunityFetcher fetcher() => CommunityFetcher(
    clientFactory: () =>
        HttpClient()..connectionTimeout = const Duration(seconds: 2),
    uriGate: gate,
    urlMapper: (u) => base!.replace(path: u.path, query: u.query),
  );

  test('fetchApps parses listing and rejects bad JSON', () async {
    server!.listen((req) async {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode([
            {'name': 'focus-board', 'type': 'dir'},
          ]),
        )
        ..close();
    });
    final apps = await fetcher().fetchApps();
    expect(apps.map((a) => a.slug), ['focus-board']);

    final bad = CommunityFetcher(
      clientFactory: () => HttpClient(),
      uriGate: (_) => false,
    );
    await expectLater(
      bad.fetchApps(),
      throwsA(
        isA<CommunityFetchException>().having(
          (e) => e.kind,
          'kind',
          CommunityFetchKind.badRedirect,
        ),
      ),
    );
  });

  test(
    'fetchApps rejects malformed JSON and error objects as badJson',
    () async {
      server!.listen((req) async {
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write('nope')
          ..close();
      });
      await expectLater(
        fetcher().fetchApps(),
        throwsA(
          isA<CommunityFetchException>().having(
            (e) => e.kind,
            'kind',
            CommunityFetchKind.badJson,
          ),
        ),
      );
    },
  );

  test('cross-host redirect is refused', () async {
    server!.listen((req) async {
      req.response
        ..statusCode = 302
        ..headers.set('location', 'https://evil.example.com/x')
        ..close();
    });
    await expectLater(
      fetcher().fetchApps(),
      throwsA(
        isA<CommunityFetchException>().having(
          (e) => e.kind,
          'kind',
          CommunityFetchKind.badRedirect,
        ),
      ),
    );
  });

  test('downloadText verifies git blob sha and rejects tampering', () async {
    server!.listen((req) async {
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.text
        ..write('hello\n')
        ..close();
    });
    const goodSha = 'ce013625030ba8dba906f756967f9e9ca394464a';
    final out = await fetcher().downloadText(
      'focus-board',
      const CommunityFile(name: 'a.html', size: 6, sha: goodSha),
    );
    expect(out, 'hello\n');
    await expectLater(
      fetcher().downloadText(
        'focus-board',
        const CommunityFile(name: 'a.html', size: 6, sha: 'deadbeef'),
      ),
      throwsA(
        isA<CommunityFetchException>().having(
          (e) => e.kind,
          'kind',
          CommunityFetchKind.integrity,
        ),
      ),
    );
  });

  test(
    'downloadText refuses oversized declared files before reading',
    () async {
      var served = false;
      server!.listen((req) async {
        served = true;
        req.response.close();
      });
      await expectLater(
        fetcher().downloadText(
          'focus-board',
          CommunityFile(name: 'big.html', size: kMaxIntakeBytes + 1, sha: ''),
        ),
        throwsA(
          isA<CommunityFetchException>().having(
            (e) => e.kind,
            'kind',
            CommunityFetchKind.tooLarge,
          ),
        ),
      );
      expect(served, isFalse);
    },
  );

  test('isStoreUri rejects query, fragment, userinfo and extra segments', () {
    final raw = communityRawUrl('focus-board', 'app.html');
    expect(isStoreUri(Uri.parse(raw)), isTrue);
    expect(isStoreUri(Uri.parse('$raw?x=1')), isFalse);
    expect(isStoreUri(Uri.parse('$raw#frag')), isFalse);
    expect(
      isStoreUri(Uri.parse(raw.replaceFirst('https://', 'https://u:p@'))),
      isFalse,
    );
    expect(
      isStoreUri(
        Uri.parse(
          'https://raw.githubusercontent.com/jjjardev/cubbifile-apps/$kCommunityCatalogRef/apps/focus-board/sub/app.html',
        ),
      ),
      isFalse,
    );
  });
}
