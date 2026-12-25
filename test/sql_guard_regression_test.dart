// Regression receipts for the D87 lexer, summary, detection, and
// private-address fixes (vertical-tab whitespace, literal stripping,
// structural HTML detection, NAT64 mapped destinations).
import 'dart:io';

import 'package:cubbifile/domain/app_format.dart';
import 'package:cubbifile/domain/app_meta.dart';
import 'package:cubbifile/domain/hosts.dart';
import 'package:cubbifile/domain/manifest.dart';
import 'package:cubbifile/domain/sql_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SQLite vertical-tab whitespace (D87)', () {
    test('quoted call identifiers separated by vertical tab are denied', () {
      for (final sql in [
        'SELECT "readfile"\u000b(\'/etc/passwd\')',
        'SELECT "writefile"\u000b(\'/x\',\'y\')',
        'WITH c AS (SELECT "readfile"\u000b(\'/etc/passwd\')) SELECT * FROM c',
      ]) {
        expect(statementAllowed(sql), isFalse, reason: sql);
        expect(migrationSqlAllowed(sql), isFalse, reason: sql);
      }
    });

    test('vertical tab before semicolon inside trigger body splits cleanly', () {
      final parts = splitSqlStatements(
        'CREATE TRIGGER tr AFTER INSERT ON t BEGIN UPDATE t SET x=1; END\u000b; CREATE TABLE u (id INTEGER);',
      );
      expect(parts, hasLength(2));
      expect(parts[0], contains('END'));
      expect(parts[1], 'CREATE TABLE u (id INTEGER)');
    });
  });

  group('plain-language migration summary (D45)', () {
    test('string literal containing DROP TABLE does not warn', () {
      const sql = "INSERT INTO log(msg) VALUES('DROP TABLE expenses');";
      final s = migrationSummary([Migration(1, sql)]).join(' ');
      expect(s, isNot(contains('WARNING')));
      expect(s, isNot(contains('drops table')));
    });

    test('real DROP TABLE still warns', () {
      final s = migrationSummary([
        Migration(1, 'DROP TABLE expenses;'),
      ]).join(' ');
      expect(s, contains('drops table expenses'));
    });
  });

  group('format detection (D3)', () {
    test('Python printing HTML tags is not mistaken for HTML', () {
      expect(detectFormat('print("<div>hello</div>")\n'), AppFormat.python);
    });

    test('HTML and hybrid still detected', () {
      expect(
        detectFormat('<!doctype html><html><body>x</body></html>'),
        AppFormat.html,
      );
      expect(
        detectFormat(
          '<html><script type="text/python">print(1)</script></html>',
        ),
        AppFormat.hybrid,
      );
    });
  });

  group('NAT64 private destinations (D29)', () {
    test('NAT64 mapped loopback and RFC1918 are private', () {
      expect(isPrivateAddress(InternetAddress('64:ff9b::7f00:1')), isTrue);
      expect(isPrivateAddress(InternetAddress('64:ff9b::c0a8:1')), isTrue);
      expect(isPrivateAddress(InternetAddress('64:ff9b::9800:1')), isFalse);
    });
  });
}
