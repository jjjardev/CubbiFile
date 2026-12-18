import 'package:cubbifile/domain/ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('newUuid is an RFC 4122 v4 shape and unique', () {
    final re = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final seen = <String>{};
    for (var i = 0; i < 200; i++) {
      final u = newUuid();
      expect(u, matches(re), reason: 'bad uuid shape: $u');
      expect(seen.add(u), isTrue, reason: 'duplicate uuid: $u');
      expect(isUuidShape(u), isTrue);
    }
    // Path segments from bundle metadata must be rejected unless
    // canonical: traversal and partial forms are not UUID shapes.
    expect(isUuidShape('../victim'), isFalse);
    expect(isUuidShape('./0190f4c8-6a4d-4d0b-9e2b-0e0b1f2c3d4e'), isFalse);
    expect(isUuidShape('0190f4c8-6a4d-4d0b-9e2b'), isFalse);
  });
}
