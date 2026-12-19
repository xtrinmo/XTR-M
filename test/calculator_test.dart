import 'package:flutter_test/flutter_test.dart';
import 'package:xtrm/utils/calculator.dart';

void main() {
  group('evaluateExpression', () {
    test('honours operator precedence', () {
      expect(evaluateExpression('2+3×4'), 14);
      expect(evaluateExpression('10−6÷2'), 7);
      expect(evaluateExpression('12.5+0.5'), 13);
    });

    test('supports unary minus', () {
      expect(evaluateExpression('-5+2'), -3);
      expect(evaluateExpression('3×-2'), -6);
    });

    test('returns null for invalid input', () {
      expect(evaluateExpression(''), isNull);
      expect(evaluateExpression('2+'), isNull);
      expect(evaluateExpression('5÷0'), isNull);
      expect(evaluateExpression('abc'), isNull);
    });
  });
}
