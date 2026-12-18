import 'dart:math';

/// One RFC 4122 version-4 UUID generator for every identity in the app:
/// app ids, home dirs, WebView origins, prompt ids, and agent installs.
/// The former per-file copies drifted (two dropped the fourth hex group
/// and one masked the variant with 0x0f), so they now share this one.
final _uuidShape = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// True when [s] is a canonical 8-4-4-4-12 UUID, the only shape ever
/// accepted where an id becomes a directory name.
bool isUuidShape(String s) => _uuidShape.hasMatch(s);

String newUuid() {
  final r = Random.secure();
  final bytes = List<int>.generate(16, (_) => r.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
