import 'dart:typed_data';

/// Parses an arithmetic expression once for use across telemetry samples.
class SafeFormulaEvaluator {
  const SafeFormulaEvaluator();

  static const maxLength = 128;
  static const maxDepth = 16;

  bool validate(String expression) => compile(expression) != null;

  double? evaluate(String expression, Uint8List payload) =>
      compile(expression)?.evaluate(payload);

  SafeFormula? compile(String expression) {
    if (expression.length > maxLength) return null;
    try {
      return SafeFormula._(_Parser(expression).parse());
    } on FormatException {
      return null;
    }
  }
}

class SafeFormula {
  const SafeFormula._(this._root);

  final _Node _root;

  double? evaluate(Uint8List payload) => _root.evaluate(payload);
}

sealed class _Node {
  const _Node(this.depth);
  final int depth;

  double? evaluate(Uint8List payload);
}

class _Literal extends _Node {
  const _Literal(this.value) : super(1);

  final double value;

  @override
  double evaluate(Uint8List payload) => value;
}

class _Byte extends _Node {
  const _Byte(this.index) : super(1);

  final int index;

  @override
  double? evaluate(Uint8List payload) =>
      index < payload.length ? payload[index].toDouble() : null;
}

class _Negate extends _Node {
  _Negate(this.operand) : super(operand.depth + 1);

  final _Node operand;

  @override
  double? evaluate(Uint8List payload) {
    final value = operand.evaluate(payload);
    return value == null ? null : -value;
  }
}

class _Binary extends _Node {
  _Binary(this.operator, this.left, this.right)
    : super(1 + (left.depth > right.depth ? left.depth : right.depth));

  final String operator;
  final _Node left;
  final _Node right;

  @override
  double? evaluate(Uint8List payload) {
    final a = left.evaluate(payload);
    final b = right.evaluate(payload);
    if (a == null || b == null) return null;
    final result = switch (operator) {
      '+' => a + b,
      '-' => a - b,
      '*' => a * b,
      _ => b == 0 ? double.nan : a / b,
    };
    return result.isFinite ? result : null;
  }
}

class _Parser {
  _Parser(this.source);

  static final _number = RegExp(
    r'(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?',
  );

  final String source;
  int _index = 0;

  _Node parse() {
    final node = _sum(1);
    if (_peek() != null) _invalid();
    return node;
  }

  _Node _sum(int nesting) => _binary(nesting, _product, '+-');

  _Node _product(int nesting) => _binary(nesting, _atom, '*/');

  _Node _binary(int nesting, _Node Function(int) operand, String operators) {
    var left = operand(nesting);
    while (true) {
      final operator = _peek();
      if (operator == null || !operators.contains(operator)) return left;
      _index++;
      left = _Binary(operator, left, operand(nesting));
      _checkDepth(left.depth);
    }
  }

  _Node _atom(int nesting) {
    _checkDepth(nesting);
    final token = _peek();
    if (token == '-') {
      _index++;
      final node = _Negate(_atom(nesting + 1));
      _checkDepth(node.depth);
      return node;
    }
    if (token == '(') {
      _index++;
      final node = _sum(nesting + 1);
      if (_peek() != ')') _invalid();
      _index++;
      return node;
    }
    if (token != null && 'ABCD'.contains(token)) {
      _index++;
      return _Byte(token.codeUnitAt(0) - 65);
    }
    final match = _number.matchAsPrefix(source, _index);
    if (match == null) _invalid();
    final value = double.tryParse(match[0]!);
    if (value == null || !value.isFinite) _invalid();
    _index = match.end;
    return _Literal(value);
  }

  String? _peek() {
    while (_index < source.length) {
      final char = source.codeUnitAt(_index);
      if (char != 32 && char != 9 && char != 10 && char != 13) {
        return source[_index];
      }
      _index++;
    }
    return null;
  }

  void _checkDepth(int depth) {
    if (depth > SafeFormulaEvaluator.maxDepth) _invalid();
  }

  Never _invalid() => throw const FormatException('Invalid formula');
}
