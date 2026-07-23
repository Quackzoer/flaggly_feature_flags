import 'package:flutter_test/flutter_test.dart';

import 'package:flaggly_feature_flags/flaggly_feature_flags.dart';

void main() {
  test('adds one to input values', () {
    final calculator = Calculator();
    expect(calculator.addOne(2), 3);
    expect(calculator.addOne(-7), -6);
    expect(calculator.addOne(0), 1);
  });
}
