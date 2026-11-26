/// Small, explicitly limited Structured Text training interpreter.
/// Supports scalar assignments, arithmetic/boolean expressions and one-level
/// IF/ELSE/END_IF blocks. It is not a full IEC 61131-3 compiler.
class StExecutionResult {
  final Map<String, dynamic> variables;
  final List<String> diagnostics;
  const StExecutionResult(this.variables, this.diagnostics);
}

class StructuredTextInterpreter {
  StExecutionResult execute(String source, {Map<String, dynamic> initial = const {}}) {
    final vars = <String, dynamic>{...initial};
    final errors = <String>[];
    final active = <bool>[];
    for (final raw in source.split(RegExp(r'[\r\n]+'))) {
      var line = raw.trim();
      if (line.isEmpty || line.startsWith('//')) continue;
      line = line.replaceFirst(RegExp(r';\s*$'), '').trim();
      final upper = line.toUpperCase();
      if (upper.startsWith('IF ') && upper.endsWith(' THEN')) {
        final condition = line.substring(3, line.length - 5).trim();
        try { active.add(_truth(_Expression(condition, vars).parse())); }
        catch (e) { errors.add('IF expression: $e'); active.add(false); }
        continue;
      }
      if (upper == 'ELSE') {
        if (active.isEmpty) errors.add('ELSE without IF'); else active[active.length - 1] = !active.last;
        continue;
      }
      if (upper == 'END_IF' || upper == 'END_IF;') {
        if (active.isEmpty) errors.add('END_IF without IF'); else active.removeLast();
        continue;
      }
      if (active.any((v) => !v)) continue;
      final assignment = RegExp(r'^([A-Za-z_][A-Za-z0-9_.]*)\s*:=\s*(.+)$').firstMatch(line);
      if (assignment == null) { errors.add('Unsupported statement: $line'); continue; }
      try { vars[assignment.group(1)!] = _Expression(assignment.group(2)!, vars).parse(); }
      catch (e) { errors.add('Assignment ${assignment.group(1)}: $e'); }
    }
    if (active.isNotEmpty) errors.add('Missing END_IF');
    return StExecutionResult(Map.unmodifiable(vars), List.unmodifiable(errors));
  }
}

bool _truth(dynamic v) => v is bool ? v : v is num ? v != 0 : v != null;

class _Expression {
  final List<String> tokens;
  final Map<String, dynamic> vars;
  int i = 0;
  _Expression(String source, this.vars) : tokens = _tokenize(source);

  static List<String> _tokenize(String s) {
    final out = <String>[];
    final re = RegExp(r'\s*(>=|<=|<>|==|[()+*/<>=+-]|[A-Za-z_][A-Za-z0-9_.]*|\d+(?:\.\d+)?)');
    var pos = 0;
    while (pos < s.length) {
      final m = re.matchAsPrefix(s, pos);
      if (m == null) throw FormatException('Invalid token near ${s.substring(pos)}');
      out.add(m.group(1)!); pos = m.end;
    }
    return out;
  }
  String? get current => i < tokens.length ? tokens[i] : null;
  bool _take(String s) { if (current?.toUpperCase() == s) { i++; return true; } return false; }
  dynamic parse() { final v = _or(); if (current != null) throw FormatException('Unexpected token $current'); return v; }
  dynamic _or() { var v = _and(); while (_take('OR')) { final r = _and(); v = _truth(v) || _truth(r); } return v; }
  dynamic _and() { var v = _compare(); while (_take('AND')) { final r = _compare(); v = _truth(v) && _truth(r); } return v; }
  dynamic _compare() {
    final a = _add(); final op = current;
    if (op == '>' || op == '<' || op == '>=' || op == '<=' || op == '=' || op == '==' || op == '<>') {
      i++; final b = _add(); final x = _num(a), y = _num(b);
      return switch (op) { '>' => x > y, '<' => x < y, '>=' => x >= y, '<=' => x <= y, '=' || '==' => a == b || x == y, _ => a != b && x != y };
    }
    return a;
  }
  dynamic _add() { var v = _mul(); while (current == '+' || current == '-') { final op = tokens[i++]; final r = _mul(); v = op == '+' ? _num(v) + _num(r) : _num(v) - _num(r); } return v; }
  dynamic _mul() { var v = _unary(); while (current == '*' || current == '/') { final op = tokens[i++]; final r = _unary(); if (op == '/' && _num(r) == 0) throw FormatException('Division by zero'); v = op == '*' ? _num(v) * _num(r) : _num(v) / _num(r); } return v; }
  dynamic _unary() { if (_take('NOT')) return !_truth(_unary()); if (_take('-')) return -_num(_unary()); return _primary(); }
  dynamic _primary() {
    if (_take('(')) { final v = _or(); if (!_take(')')) throw FormatException('Missing )'); return v; }
    final t = current; if (t == null) throw FormatException('Missing expression value'); i++;
    if (t.toUpperCase() == 'TRUE') return true;
    if (t.toUpperCase() == 'FALSE') return false;
    final n = double.tryParse(t); if (n != null) return n;
    if (!vars.containsKey(t)) throw FormatException('Unknown variable $t');
    return vars[t];
  }
  double _num(dynamic v) => v is num ? v.toDouble() : v is bool ? (v ? 1 : 0) : double.tryParse('$v') ?? 0;
}
