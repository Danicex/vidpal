import 'package:vidpal/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validators', () {
    expect(Validators.required('  '), isNotNull);
    expect(Validators.email('a@b.co'), isNull);
    expect(Validators.maxLength(3)('abcd'), isNotNull);
  });
}
