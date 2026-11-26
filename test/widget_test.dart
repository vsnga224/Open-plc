import 'package:flutter_test/flutter_test.dart';
import 'package:free_plc_studio/main.dart';

void main() {
  testWidgets('Free PLC Studio launches with workspace navigation', (tester) async {
    await tester.pumpWidget(const FreePlcStudio());
    expect(find.text('FREE PLC STUDIO'), findsOneWidget);
    expect(find.text('SIMULATION STOPPED'), findsOneWidget);
  });
}
