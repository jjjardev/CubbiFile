import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/library.dart';
import 'storage.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = CubbiFileStore();
  await store.init();
  runApp(CubbiFileApp(store: store));
}

class CubbiFileApp extends StatefulWidget {
  final CubbiFileStore store;
  const CubbiFileApp({super.key, required this.store});

  @override
  State<CubbiFileApp> createState() => _CubbiFileAppState();
}

class _CubbiFileAppState extends State<CubbiFileApp>
    with WidgetsBindingObserver {
  static const _intake = MethodChannel('com.jjjardev.cubbifile/intake');
  static const _intakeEvents = EventChannel(
    'com.jjjardev.cubbifile/intake/events',
  );
  final ValueNotifier<IntakePayload?> _intakePayload =
      ValueNotifier<IntakePayload?>(null);
  // Shortcut and notification taps (rev5 host presence).
  final ValueNotifier<String?> _openApp = ValueNotifier<String?>(null);
  StreamSubscription<dynamic>? _intakeSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _pollIntake());
    // Live share/view intents while the app is running (no resume poll).
    _intakeSub = _intakeEvents.receiveBroadcastStream().listen((event) {
      if (event is Map) {
        final openUuid = event['openUuid']?.toString();
        if (openUuid != null && openUuid.isNotEmpty) {
          _openApp.value = openUuid;
          return;
        }
        final text = event['text']?.toString();
        final source = event['source']?.toString() ?? 'shared';
        if (source == '__error_too_large__') {
          _intakePayload.value = const IntakePayload('', '__error_too_large__');
          return;
        }
        if (text != null && text.trim().isNotEmpty) {
          _intakePayload.value = IntakePayload(text, source);
        }
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _intakeSub?.cancel();
    _intakePayload.dispose();
    _openApp.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _pollIntake();
  }

  Future<void> _pollIntake() async {
    try {
      // Drain the native queue: several shares can be waiting.
      for (var i = 0; i < 32; i++) {
        final result = await _intake.invokeMapMethod<String, dynamic>(
          'takePayload',
        );
        if (result == null) break;
        final openUuid = result['openUuid']?.toString();
        if (openUuid != null && openUuid.isNotEmpty) {
          _openApp.value = openUuid;
          continue;
        }
        final text = result['text']?.toString();
        final source = result['source']?.toString() ?? 'shared';
        if (source == '__error_too_large__') {
          _intakePayload.value = const IntakePayload('', '__error_too_large__');
          continue;
        }
        if (text != null && text.trim().isNotEmpty) {
          _intakePayload.value = IntakePayload(text, source);
          continue;
        }
        break;
      }
    } catch (_) {
      // No native payload (desktop/tests): ignore.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Material You dynamic colour when the OS offers it, branded seed
    // fallback otherwise.
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) => ValueListenableBuilder<ThemeMode>(
        valueListenable: widget.store.themeModeNotifier,
        builder: (context, mode, _) => MaterialApp(
          title: 'CubbiFile',
          debugShowCheckedModeBanner: false,
          // Harmonized: wallpaper hue survives, but semantic
          // roles stay anchored toward the brand hue instead of clashing.
          theme: buildAppTheme(
            Brightness.light,
            dynamicScheme: lightDynamic?.harmonized(),
          ),
          darkTheme: buildAppTheme(
            Brightness.dark,
            dynamicScheme: darkDynamic?.harmonized(),
          ),
          themeMode: mode,
          home: LibraryScreen(
            store: widget.store,
            intake: _intakePayload,
            openApp: _openApp,
          ),
        ),
      ),
    );
  }
}
