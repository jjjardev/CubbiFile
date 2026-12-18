/// One-way intake conversion for app files exported from the old
/// Monofile build. Rewrites its builder header, manifest/export data
/// markers and bridge namespace to CubbiFile's before normal intake
/// validation, so a user's exported Monofile apps can be brought in.
///
/// Old app storage, libraries, keys and backups still do not migrate:
/// only the exported app file itself is normalized.
final _legacyDetect = RegExp(
  r'Monofile-Builder|monofile-manifest|monofile:data|\bmonofile\.(?:db|kv|net|notify|log|py)\b|\bimport\s+monofile\b|\bwindow\.monofile\b|\btypeof\s+monofile\b',
);

String normalizeLegacyMonofileImport(String text) {
  if (!_legacyDetect.hasMatch(text)) return text;
  return text
      .replaceAll('Monofile-Builder', 'CubbiFile-Builder')
      .replaceAll('monofile-manifest', 'cubbifile-manifest')
      .replaceAll('monofile:data', 'cubbifile:data')
      .replaceAll(RegExp(r'\bmonofile\b'), 'cubbifile')
      .replaceAll(RegExp(r'\bMonofile\b'), 'CubbiFile');
}
