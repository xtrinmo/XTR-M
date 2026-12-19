/// Small expression evaluator for the built-in calculator.
///
/// Supports decimal numbers, unary minus, `+`, `-`, `×`, `÷` with normal
/// operator precedence. Returns `null` for invalid or incomplete input.
double? evaluateExpression(String input) {
  final parser = _Parser(input.replaceAll('−', '-').replaceAll(' ', ''));
  if (parser.text.isEmpty) return null;
  final value = parser.parseExpression();
  if (value == null || !parser.isAtEnd) return null;
  if (value.isNaN || value.isInfinite) return null;
  return value;
}

class _Parser {
  _Parser(this.text);

  final String text;
  int index = 0;

  bool get isAtEnd => index >= text.length;

  String? get _current => isAtEnd ? null : text[index];

  double? parseExpression() {
    var left = parseTerm();
    if (left == null) return null;
    while (true) {
      final op = _current;
      if (op != '+' && op != '-') break;
      index++;
      final right = parseTerm();
      if (right == null) return null;
      left = op == '+' ? left! + right : left! - right;
    }
    return left;
  }

  double? parseTerm() {
    var left = parseFactor();
    if (left == null) return null;
    while (true) {
      final op = _current;
      if (op != '×' && op != '÷' && op != '*') break;
      index++;
      final right = parseFactor();
      if (right == null) return null;
      if (op == '÷') {
        if (right == 0) return null;
        left = left! / right;
      } else {
        left = left! * right;
      }
    }
    return left;
  }

  double? parseFactor() {
    final ch = _current;
    if (ch == '-') {
      index++;
      final value = parseFactor();
      return value == null ? null : -value;
    }
    if (ch == '+') {
      index++;
      return parseFactor();
    }
    final start = index;
    var dots = 0;
    while (!isAtEnd) {
      final c = text[index];
      if (c == '.') {
        dots++;
        if (dots > 1) return null;
      } else if (c.codeUnitAt(0) < 48 || c.codeUnitAt(0) > 57) {
        break;
      }
      index++;
    }
    if (index == start) return null;
    return double.tryParse(text.substring(start, index));
  }
}
