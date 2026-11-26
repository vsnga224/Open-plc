# Free PLC Studio

Free, offline-first Flutter learning environment for industrial automation, electrical control wiring and generic PLC logic simulation. The project uses original vector-style drawings and does not include PLCForge proprietary code or artwork.

## Current implementation in this source package

### Electrical / industrial workspace
- Original 2D vector illustrations for the component catalog.
- 78 component definitions across PLC, electrical, sensors, outputs, pneumatics, drives, instrumentation, safety, HMI and ladder categories.
- Drag/drop placement, selection, move, rotate, duplicate, delete, zoom and pan.
- Per-component terminals and terminal-to-terminal wire creation.
- Wire colour selection and a structural wiring inspector (checks missing component references, invalid terminal references and self-connections).
- Component help covering description, function, use, PLC connection, example and safety.
- Save/load JSON project format, including component settings, wire endpoints, rung data and input states.

### PLC simulation
- Separate scan-based runtime in `lib/engine/plc_runtime.dart`.
- NO/NC contacts, series evaluation, OR and explicit parallel branches.
- Output coils, SET/RESET, TON, TOF, RTO, TP, CTU, CTD, rising/falling edge, comparator and numeric MOVE/ADD/SUB/MUL/DIV primitives.
- Configurable timer/counter presets and live digital input/output states.
- Runtime unit tests for contacts, timers, counters and parallel branches.
- A limited Structured Text training interpreter with assignments, boolean/arithmetic expressions and IF / ELSE / END_IF.
- A local HMI screen builder with buttons, lamps, numeric inputs, gauges and alarm indicators, bound to simulated PLC tags.

### Learning
- 13 starter project layouts, 7 learning challenge briefs and 11 hardware topics.
- Dark/light theme and Android-friendly responsive navigation.
- GitHub Actions workflow builds a release APK and uploads `Free-PLC-Studio-APK`.

## Important implementation boundaries

This is a working educational foundation, not yet feature-equivalent to a commercial industrial engineering suite. In particular:
- Wire drawing and endpoint management are implemented, but there is not yet a full electrical netlist solver with voltage, current, protection coordination, phase, coil and load modelling. The wiring inspector is structural only.
- Component art is original vector artwork and recognisable category-level equipment illustrations; it is not a manufacturer's exact dimensional CAD model.
- The PLC runtime is generic and scan-based, not a certified or vendor-specific IEC 61131-3 implementation. Some instruction primitives are implemented in the runtime but the editor is not yet a complete graphical editor for every instruction's full pin/parameter model.
- FBD and SFC editors/execution, full HMI authoring (layouts, recipes, alarms/trends and security), PID tuning, detailed VFD/motion process models, full automatic graph-based challenge grading, protocol drivers and physical PLC connectivity remain future implementation work. The current HMI is a basic local tag-bound panel; the current Structured Text interpreter supports only its documented subset. They must not be represented as completed until implemented and tested.
- Safety relay / emergency stop drawings are for learning only. A standard PLC simulator must never be used as the sole safety function.
- The educational wiring content is not a construction drawing. Mains and high-energy circuits require qualified personnel, isolation, lockout/tagout and manufacturer documentation.

## Build on GitHub Actions

1. Push the source to the repository's `main` branch (or `master`).
2. Open **Actions → Android Release APK**.
3. Wait for the workflow to finish successfully.
4. Open the successful run and download **Free-PLC-Studio-APK** from Artifacts.
5. Extract the artifact and install `app-release.apk`.

The workflow generates the Android platform scaffold using the installed Flutter SDK, then runs `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build apk --release`.

## Build locally

Install Flutter stable and Android SDK, then run:

```bash
flutter create --platforms=android --project-name free_plc_studio --org com.freeplcstudio .
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The generated APK is at `build/app/outputs/flutter-apk/app-release.apk`.

## Termux / GitHub upload

After extracting the source ZIP into your project directory, run commands one at a time:

```bash
cd ~/free-plc-studio
```

```bash
git status
```

```bash
git add .
```

```bash
git commit -m "Upgrade Free PLC Studio wiring and PLC runtime"
```

```bash
git push origin main
```

## Android update compatibility

The generated Android scaffold uses application ID `com.freeplcstudio.free_plc_studio` and the default GitHub Actions signing configuration. The original APK's package ID and signing certificate have not been verified. Therefore in-place update compatibility is unknown. If Android reports a signature conflict, back up app data and uninstall the old app before installing the new APK. A persistent release keystore is required for reliable updates across future builds.
