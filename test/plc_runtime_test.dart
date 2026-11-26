import 'package:flutter_test/flutter_test.dart';
import 'package:free_plc_studio/engine/plc_runtime.dart';

void main() {
  group('PlcRuntime scan execution', () {
    test('NO contact drives coil and NC contact inverts input', () {
      final plc = PlcRuntime();
      final rungs = [
        {'instructions': [
          {'type': 'NO', 'address': 'I0.0'},
          {'type': 'COIL', 'address': 'Q0.0'},
        ]},
        {'instructions': [
          {'type': 'NC', 'address': 'I0.1'},
          {'type': 'COIL', 'address': 'Q0.1'},
        ]},
      ];
      final result = plc.scan(rungs: rungs, inputs: {'I0.0': true, 'I0.1': false});
      expect(result.outputs['Q0.0'], isTrue);
      expect(result.outputs['Q0.1'], isTrue);
    });

    test('TON completes after its preset scan time', () {
      final plc = PlcRuntime();
      final rung = [{'instructions': [
        {'type': 'NO', 'address': 'I0.0'},
        {'type': 'TON', 'address': 'T0', 'presetMs': 300},
      ]}];
      for (var i = 0; i < 2; i++) {
        expect(plc.scan(rungs: rung, inputs: {'I0.0': true}).outputs['T0'], isFalse);
      }
      expect(plc.scan(rungs: rung, inputs: {'I0.0': true}).outputs['T0'], isTrue);
    });

    test('CTU increments only on rising edges', () {
      final plc = PlcRuntime();
      final rung = [{'instructions': [
        {'type': 'NO', 'address': 'I0.0'},
        {'type': 'CTU', 'address': 'C0', 'presetCount': 2},
      ]}];
      plc.scan(rungs: rung, inputs: {'I0.0': true});
      plc.scan(rungs: rung, inputs: {'I0.0': true});
      expect(plc.numeric['C0.CV'], 1);
      plc.scan(rungs: rung, inputs: {'I0.0': false});
      final result = plc.scan(rungs: rung, inputs: {'I0.0': true});
      expect(plc.numeric['C0.CV'], 2);
      expect(result.outputs['C0'], isTrue);
    });

    test('parallel branch combines branch conditions with OR', () {
      final plc = PlcRuntime();
      final rung = [{'instructions': [
        {'type': 'PARALLEL', 'branches': [
          [{'type': 'NO', 'address': 'I0.0'}],
          [{'type': 'NO', 'address': 'I0.1'}],
        ]},
        {'type': 'COIL', 'address': 'Q0.0'},
      ]}];
      final result = plc.scan(rungs: rung, inputs: {'I0.0': false, 'I0.1': true});
      expect(result.outputs['Q0.0'], isTrue);
    });
  });
}

