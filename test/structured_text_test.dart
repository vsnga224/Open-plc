import 'package:flutter_test/flutter_test.dart';
import 'package:free_plc_studio/engine/structured_text.dart';

void main() {
  test('Structured Text assignments and IF block execute', () {
    final result = StructuredTextInterpreter().execute('''
      Run := Start AND NOT Stop;
      IF Run THEN
        Motor := TRUE;
      ELSE
        Motor := FALSE;
      END_IF;
      Speed := 20 + 5 * 2;
    ''', initial: {'Start': true, 'Stop': false});
    expect(result.variables['Run'], isTrue);
    expect(result.variables['Motor'], isTrue);
    expect(result.variables['Speed'], 30);
    expect(result.diagnostics, isEmpty);
  });
}
