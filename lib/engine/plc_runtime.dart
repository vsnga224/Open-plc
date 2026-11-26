/// Deterministic, scan-based educational PLC runtime.
/// This is a generic simulator, not a vendor-specific IEC 61131-3 runtime.
class PlcTimerState {
  int elapsedMs = 0;
  bool q = false;
  bool previousIn = false;
  void reset() { elapsedMs = 0; q = false; previousIn = false; }
}

class PlcCounterState {
  int value = 0;
  bool previousIn = false;
  bool q = false;
  void reset() { value = 0; previousIn = false; q = false; }
}

class PlcScanResult {
  final Map<String, bool> outputs;
  final Map<String, bool> memory;
  final Map<String, double> analog;
  final List<String> diagnostics;
  const PlcScanResult(this.outputs, this.memory, this.analog, this.diagnostics);
}

class PlcRuntime {
  final Map<String, PlcTimerState> timers = {};
  final Map<String, PlcCounterState> counters = {};
  final Map<String, bool> edgeMemory = {};
  final Map<String, double> numeric = {};
  final Map<String, bool> outputs = {};
  final Map<String, bool> memory = {};
  int scanNumber = 0;

  bool _bit(String address, Map<String, bool> inputs) =>
      inputs[address] ?? memory[address] ?? outputs[address] ?? false;
  double _number(String address, Map<String, double> analog) =>
      analog[address] ?? numeric[address] ?? 0.0;

  /// Execute one PLC scan. Rungs are processed top-to-bottom. Each rung is a
  /// left-to-right series chain; PARALLEL instructions contain OR branches.
  PlcScanResult scan({
    required List<Map<String, dynamic>> rungs,
    required Map<String, bool> inputs,
    Map<String, double> analogInputs = const {},
    int cycleMs = 100,
  }) {
    final diagnostics = <String>[];
    final nextOutputs = <String, bool>{};
    for (final rung in rungs) {
      var power = true;
      final instructions = (rung['instructions'] as List? ?? const [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e));
      for (final ins in instructions) {
        final type = (ins['type'] ?? 'NO').toString().toUpperCase();
        final address = (ins['address'] ?? 'M0.0').toString();
        final value = _bit(address, inputs);
        switch (type) {
          case 'NO': case 'CONTACT_NO':
            power = power && value;
            break;
          case 'NC': case 'CONTACT_NC':
            power = power && !value;
            break;
          case 'AND':
            power = power && _bit((ins['source'] ?? address).toString(), inputs);
            break;
          case 'OR':
            power = power || value;
            break;
          case 'PARALLEL':
            final branches = (ins['branches'] as List? ?? const []);
            var branchPower = false;
            for (final branch in branches) {
              var branchValue = true;
              for (final raw in (branch as List? ?? const [])) {
                if (raw is! Map) continue;
                final b = Map<String, dynamic>.from(raw);
                final bt = (b['type'] ?? 'NO').toString().toUpperCase();
                final ba = (b['address'] ?? 'M0.0').toString();
                final bv = _bit(ba, inputs);
                if (bt == 'NO') branchValue = branchValue && bv;
                else if (bt == 'NC') branchValue = branchValue && !bv;
                else if (bt == 'OR') branchValue = branchValue || bv;
              }
              branchPower = branchPower || branchValue;
            }
            power = power && branchPower;
            break;
          case 'COIL': case 'OUT':
            nextOutputs[address] = power;
            break;
          case 'SET':
            if (power) memory[address] = true;
            break;
          case 'RESET': case 'RST':
            if (power) { memory[address] = false; timers[address]?.reset(); counters[address]?.reset(); }
            break;
          case 'TON': case 'TOF': case 'RTO': case 'TP':
            final state = timers.putIfAbsent(address, PlcTimerState.new);
            final preset = (ins['presetMs'] as num?)?.toInt() ?? 1000;
            if (type == 'TON') {
              if (power) state.elapsedMs = (state.elapsedMs + cycleMs).clamp(0, preset).toInt();
              else state.elapsedMs = 0;
              state.q = power && state.elapsedMs >= preset;
            } else if (type == 'TOF') {
              if (power) { state.elapsedMs = 0; state.q = true; }
              else if (state.previousIn) { state.elapsedMs = 0; state.q = true; }
              else if (state.q) { state.elapsedMs = (state.elapsedMs + cycleMs).clamp(0, preset).toInt(); state.q = state.elapsedMs < preset; }
            } else if (type == 'RTO') {
              if (power) state.elapsedMs = (state.elapsedMs + cycleMs).clamp(0, preset).toInt();
              state.q = state.elapsedMs >= preset;
            } else { // TP: one pulse after a rising edge
              if (power && !state.previousIn) state.elapsedMs = 0;
              if (power && !state.previousIn) state.q = true;
              else if (state.q) { state.elapsedMs += cycleMs; if (state.elapsedMs >= preset) state.q = false; }
            }
            state.previousIn = power;
            nextOutputs[address] = state.q;
            break;
          case 'CTU': case 'CTD':
            final state = counters.putIfAbsent(address, PlcCounterState.new);
            final preset = (ins['presetCount'] as num?)?.toInt() ?? 1;
            if (power && !state.previousIn) state.value += type == 'CTU' ? 1 : -1;
            state.previousIn = power;
            state.q = type == 'CTU' ? state.value >= preset : state.value <= preset;
            nextOutputs[address] = state.q;
            numeric['$address.CV'] = state.value.toDouble();
            break;
          case 'COMPARE': case 'CMP':
            final lhs = _number((ins['source'] ?? address).toString(), analogInputs);
            final rhs = (ins['value'] as num?)?.toDouble() ?? 0;
            final op = (ins['operator'] ?? '>=').toString();
            final ok = switch (op) { '>' => lhs > rhs, '<' => lhs < rhs, '==' => lhs == rhs, '!=' => lhs != rhs, '<=' => lhs <= rhs, _ => lhs >= rhs };
            nextOutputs[address] = power && ok;
            break;
          case 'MOVE': case 'MOV':
            if (power) numeric[(ins['destination'] ?? address).toString()] =
                _number((ins['source'] ?? '').toString(), analogInputs);
            break;
          case 'ADD': case 'SUB': case 'MUL': case 'DIV':
            if (power) {
              final a = _number((ins['source'] ?? '').toString(), analogInputs);
              final b = (ins['value'] as num?)?.toDouble() ?? 0;
              final result = switch (type) { 'ADD' => a + b, 'SUB' => a - b, 'MUL' => a * b, _ => b == 0 ? double.nan : a / b };
              final dest = (ins['destination'] ?? address).toString();
              numeric[dest] = result;
              if (result.isNaN || result.isInfinite) diagnostics.add('Invalid arithmetic result at $dest');
            }
            break;
          case 'RISING': case 'FALLING':
            final old = edgeMemory[address] ?? false;
            final pulse = type == 'RISING' ? (!old && value) : (old && !value);
            edgeMemory[address] = value;
            power = power && pulse;
            break;
          default:
            diagnostics.add('Unsupported instruction: $type');
        }
      }
    }
    outputs
      ..clear()
      ..addAll(nextOutputs);
    scanNumber++;
    return PlcScanResult(Map.unmodifiable(outputs), Map.unmodifiable(memory),
        Map.unmodifiable(numeric), List.unmodifiable(diagnostics));
  }

  void reset() {
    timers.values.forEach((s) => s.reset());
    counters.values.forEach((s) => s.reset());
    edgeMemory.clear(); numeric.clear(); outputs.clear(); memory.clear(); scanNumber = 0;
  }
}
