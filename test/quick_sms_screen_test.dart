import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rura_sms_gateway/screens/quick_sms_screen.dart';

void main() {
  testWidgets('Dispatch form adapts to desktop and mobile widths', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: QuickSmsScreen()));
    await tester.pump();

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    expect(tester.getSize(fields.first).width, lessThan(720));
    await tester.enterText(fields.last, 'Hello');
    await tester.pump();
    expect(find.text('5 chars | 1 part'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(fields, findsNWidgets(3));
    expect(find.text('5 chars | 1 part'), findsOneWidget);
    await tester.ensureVisible(find.text('Dispatch SMS'));
    await tester.tap(find.text('Dispatch SMS'));
    await tester.pump();
    expect(find.text('Please enter recipient phone number'), findsOneWidget);
  });
}
