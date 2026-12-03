import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:obd_dashboard/domain/obd/safe_formula_evaluator.dart';

void main() {
  const evaluator = SafeFormulaEvaluator();
  final bytes = Uint8List.fromList([4, 2, 128, 255]);

  test('parses precedence, associativity, literals and all four bytes', () {
    expect(evaluator.evaluate('A + B * 3 - 1', bytes), 9);
    expect(evaluator.evaluate('-(A + B) * .5 + 1e1', bytes), 7);
    expect(evaluator.evaluate('D - (C + A) + --B', bytes), 125);
    expect(evaluator.evaluate('24 / 4 / 3', bytes), 2);
    expect(evaluator.evaluate('4-3-2', bytes), -1);
  });

  test('runtime faults return null with no partial result', () {
    for (final expression in [
      'A / (B - 2)',
      'A / -0',
      '1e308 * 10',
      'B + D * 0',
    ]) {
      final payload = expression.contains('D')
          ? Uint8List.fromList([4, 2])
          : bytes;
      expect(evaluator.validate(expression), isTrue, reason: expression);
      expect(
        evaluator.evaluate(expression, payload),
        isNull,
        reason: expression,
      );
    }
    expect(evaluator.evaluate('A', Uint8List(0)), isNull);
    expect(evaluator.evaluate('42', Uint8List(0)), 42);
  });

  test(
    'rejects unknown tokens, identifiers, function calls and malformed input',
    () {
      for (final expression in [
        '',
        ' ',
        'E',
        'a',
        'A+B;',
        'A ** B',
        'A[0]',
        'A.toString()',
        'abs(A)',
        'A(1)',
        'A B',
        '1e999',
        'NaN',
        'Infinity',
        '+A',
        '0xFF',
        '(A',
        'A)',
        '1e',
        '1..2',
        'A // B',
        'A = 0',
        'A /',
      ]) {
        expect(evaluator.validate(expression), isFalse, reason: expression);
        expect(
          evaluator.evaluate(expression, bytes),
          isNull,
          reason: expression,
        );
      }
    },
  );

  test('checks character, parser nesting and binary AST depth budgets', () {
    expect(evaluator.validate(' ' * 127 + 'A'), isTrue);
    expect(evaluator.validate(' ' * 128 + 'A'), isFalse);
    expect(
      evaluator.validate(
        '${'(' * 15}'
        'A'
        '${')' * 15}',
      ),
      isTrue,
    );
    expect(
      evaluator.validate(
        '${'(' * 16}'
        'A'
        '${')' * 16}',
      ),
      isFalse,
    );
    expect(evaluator.validate('-' * 15 + 'A'), isTrue);
    expect(evaluator.validate('-' * 16 + 'A'), isFalse);
    expect(evaluator.validate('A+' * 15 + 'A'), isTrue);
    expect(evaluator.validate('A+' * 16 + 'A'), isFalse);
  });

  test(
    'bounds adversarial input and handles signed zero and IEEE double values',
    () {
      expect(evaluator.evaluate('-0.0', bytes)?.isNegative, isTrue);
      expect(evaluator.evaluate('1 / -0.0', bytes), isNull);
      expect(evaluator.evaluate('1 / 0', bytes), isNull);
      expect(evaluator.evaluate('1e-999', bytes), 0);
      expect(evaluator.evaluate('9007199254740993', bytes), 9007199254740992.0);
      for (final invalid in [
        '1\u0000',
        'Ａ+1',
        '1e+',
        '1' * 126 + 'e+',
        '1' * 100000 + 'e+',
        '(' * 100000 + 'A',
      ]) {
        expect(evaluator.compile(invalid), isNull);
      }
    },
  );
}
