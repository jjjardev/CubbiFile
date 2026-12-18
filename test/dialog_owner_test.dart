import 'dart:io';

import 'package:cubbifile/dialog_owner.dart';
import 'package:cubbifile/prefs.dart';
import 'package:cubbifile/screens/library.dart';
import 'package:cubbifile/screens/prompt_kit_screen.dart';
import 'package:cubbifile/storage.dart';
import 'package:cubbifile/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Probe {
  bool disposed = false;
}

void main() {
  testWidgets('DialogOwner disposes only after the exit animation', (
    tester,
  ) async {
    late _Probe created;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (ctx) => DialogOwner<_Probe>(
                create: () {
                  created = _Probe();
                  return created;
                },
                dispose: (p) => p.disposed = true,
                builder: (ctx, probe) => AlertDialog(
                  title: const Text('Probe'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(created.disposed, isFalse, reason: 'still animating out');
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(created.disposed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('paste intake reaches confirm sheet without crashing', (
    tester,
  ) async {
    final dir = Directory('${Directory.systemTemp.path}/cubbifile_paste_test');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final store = CubbiFileStore()..debugSetRoot(dir);
    store.prefs = const Prefs(onboardingDone: true);
    final intake = ValueNotifier<IntakePayload?>(null);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: LibraryScreen(store: store, intake: intake),
      ),
    );
    await tester.pumpAndSettle();

    final pasteButton = find.text('Paste AI output');
    await tester.ensureVisible(pasteButton);
    await tester.pumpAndSettle();
    await tester.tap(pasteButton);
    await tester.pumpAndSettle();

    const app =
        '<!doctype html><html><head>'
        '<script type="application/json" id="cubbifile-manifest">'
        '{"id":"com.test.crash","name":"Crash Test","version":"1.0",'
        '"runtime":["html"],"network":{"mode":"deny","allowlist":[]},'
        '"schema":{"version":1,"migrations":'
        '[{"to":1,"sql":"CREATE TABLE t (id INTEGER PRIMARY KEY);"}]}}'
        '</script></head><body><h1>Hi</h1></body></html>';
    await tester.enterText(find.byType(TextField), app);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check this app'));
    // Let the paste dialog's exit animation finish while its controller
    // is owned by DialogOwner: this is where the dispose crash used to fire.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    // decodeExport runs through compute(); pump until the confirm sheet
    // arrives while letting real async isolate work complete.
    for (var i = 0; i < 100; i++) {
      if (find.text('Install Crash Test?').evaluate().isNotEmpty) break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('Install Crash Test?'), findsOneWidget);
  });

  testWidgets('askIdeaText returns typed text after its route exits', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await askIdeaText(context, title: 'Your idea');
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Workshop checklist');
    await tester.pump();
    await tester.tap(find.text('Create prompt'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(result, 'Workshop checklist');
  });

  testWidgets('showDesignThemeDialog returns selection after its route exits', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              result = await showDesignThemeDialog(context);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(result, 'none');
  });
}
