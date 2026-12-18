import 'app_meta.dart';
import 'manifest.dart';

/// Install-time trust scan (rev7): compares what a file declares
/// against what a deterministic static pass finds in its code.
/// The scan never runs the file and never claims safety: findings
/// are three-state rows for the confirm sheet (matches, does not
/// match, cannot tell). Runtime enforcement (CSP, bridge allowlist,
/// host approval) is unchanged and remains the real boundary;
/// these rows only stop a mismatch from being approved silently.
class TrustScan {
  /// Literal hosts found in code, minus namespace noise.
  final List<String> foundHosts;

  /// Found hosts that are not in the declared allowlist.
  final List<String> undeclaredHosts;

  /// A remote script or stylesheet tag was found. The host CSP
  /// blocks remote scripts at run time regardless.
  final bool hasRemoteScript;

  /// A bridge call builds SQL by concatenation or interpolation.
  final bool hasBuiltSql;

  /// Code calls notify without declaring the notifications
  /// permission, so the host would refuse those calls.
  final bool notifyUndeclared;

  /// Destructive migration warnings (drops, deletes data).
  final List<String> destructiveWarnings;

  /// Encoded or dynamically built code defeated literal checks.
  final bool cannotTell;

  const TrustScan({
    required this.foundHosts,
    required this.undeclaredHosts,
    required this.hasRemoteScript,
    required this.hasBuiltSql,
    required this.notifyUndeclared,
    required this.destructiveWarnings,
    required this.cannotTell,
  });

  bool get hasFindings =>
      undeclaredHosts.isNotEmpty ||
      hasRemoteScript ||
      hasBuiltSql ||
      notifyUndeclared ||
      destructiveWarnings.isNotEmpty ||
      cannotTell;
}

const _ignoredHosts = <String>{
  'w3.org',
  'www.w3.org',
  'localhost',
  '127.0.0.1',
};

final _hostPattern = RegExp(
  r'''(?:https?|wss?)://([A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?)''',
  caseSensitive: false,
);
final _remoteScriptPattern = RegExp(
  r'''<(?:script|link)\b[^>]*(?:src|href)\s*=\s*["']https?://''',
  caseSensitive: false,
);
// Built-SQL detection works on the text right after each
// db.query( call, because SQL strings routinely contain the other
// quote character inside (device-caught false negative, 2026-12-15:
// "WHERE name = '" + name slipped a whole-string regex).
final _queryCallPattern = RegExp(r'\bdb\.query\(');
final _builtSqlArgPatterns = <RegExp>[
  // Any quoted chunk followed by concatenation inside the SQL argument.
  RegExp(r'''["'][^;]{0,160}?["']\s*\+'''),
  // JS template interpolation.
  RegExp(r'`[^`]{0,160}?\$\{'),
  // Python f-string as the SQL argument.
  RegExp(r'''^\s*f["']'''),
  // Python percent-formatting after a quoted string, or str.format.
  RegExp(r'''["']\s*\%\s*[\(\[A-Za-z_]'''),
  RegExp(r'\.format\('),
];

/// Extracts the first argument expression of a call whose '(' ends at
/// [start], stopping at a top-level comma or closing paren. Scanning
/// only the argument avoids flagging unrelated concatenation (or a
/// LIKE '%x%' wildcard) later in the code, which used to warn every
/// app that had any string concatenation within 200 chars of a query.
String _firstCallArgument(String code, int start) {
  final out = StringBuffer();
  var depth = 0;
  String? quote;
  var escaped = false;
  final limit = start + 600 > code.length ? code.length : start + 600;
  for (var i = start; i < limit; i++) {
    final ch = code[i];
    if (quote != null) {
      out.write(ch);
      if (escaped) {
        escaped = false;
      } else if (ch == r'\') {
        escaped = true;
      } else if (ch == quote) {
        quote = null;
      }
      continue;
    }
    if (ch == '"' || ch == "'" || ch == '`') {
      quote = ch;
      out.write(ch);
      continue;
    }
    if (ch == '(' || ch == '[' || ch == '{') {
      depth++;
      out.write(ch);
      continue;
    }
    if (ch == ')' || ch == ']' || ch == '}') {
      if (depth == 0) break;
      depth--;
      out.write(ch);
      continue;
    }
    if (ch == ',' && depth == 0) break;
    if (ch == ';' && depth == 0) break;
    out.write(ch);
  }
  return out.toString();
}

bool _hasBuiltSql(String code) {
  for (final m in _queryCallPattern.allMatches(code)) {
    final arg = _firstCallArgument(code, m.end);
    if (_builtSqlArgPatterns.any((p) => p.hasMatch(arg))) {
      return true;
    }
  }
  return false;
}

final _notifyPattern = RegExp(r'\bnotify\s*\(');
final _obfuscationPatterns = <RegExp>[
  RegExp(r'\beval\s*\('),
  RegExp(r'\batob\s*\('),
  RegExp(r'String\.fromCharCode'),
  RegExp(r'[A-Za-z0-9+/]{220,}={0,2}'),
];

TrustScan scanForTrust({required String code, Manifest? manifest}) {
  final declared = <String>{
    for (final h in (manifest?.declaredHosts ?? const <String>[]))
      h.toLowerCase(),
  };
  final found = <String>{};
  for (final m in _hostPattern.allMatches(code)) {
    final host = m.group(1)!.toLowerCase();
    if (_ignoredHosts.contains(host)) continue;
    found.add(host);
  }
  final foundSorted = found.toList()..sort();
  final undeclared = foundSorted.where((h) => !declared.contains(h)).toList();
  final cannotTell = _obfuscationPatterns.any((p) => p.hasMatch(code));
  final warnings = <String>[];
  if (manifest != null) {
    for (final line in migrationSummary(manifest.migrations)) {
      if (line.startsWith('WARNING:')) warnings.add(line);
    }
  }
  return TrustScan(
    foundHosts: foundSorted,
    undeclaredHosts: undeclared,
    hasRemoteScript: _remoteScriptPattern.hasMatch(code),
    hasBuiltSql: _hasBuiltSql(code),
    notifyUndeclared:
        _notifyPattern.hasMatch(code) &&
        !(manifest?.declaredPermissions.contains('notifications') ?? false),
    destructiveWarnings: warnings,
    cannotTell: cannotTell,
  );
}
