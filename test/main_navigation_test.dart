import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rura_sms_gateway/screens/main_navigation_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Desktop composer keeps navigation available', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));
    await tester.pump();
    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
    await tester.tap(find.text('Quick SMS'));
    await tester.pump();
    expect(find.text('Quick SMS Dispatch'), findsOneWidget);
    expect(find.text('WORKSPACE'), findsOneWidget);
    await tester.tap(find.byTooltip('Collapse sidebar'));
    await tester.pump();
    expect(find.text('WORKSPACE'), findsNothing);
    expect(find.byTooltip('Expand sidebar'), findsOneWidget);
    expect(find.text('Quick SMS Dispatch'), findsOneWidget);
    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pump();
    expect(find.text('WORKSPACE'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    expect(find.text('Quick SMS Dispatch'), findsNothing);

    await tester.tap(find.text('SMS Logs'));
    await tester.pump();
    await tester.tap(find.text('Quick SMS'));
    await tester.pump();
    expect(find.text('Quick SMS Dispatch'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('Quick SMS Dispatch'), findsNothing);
    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Collapsed sidebar navigates and survives resizing', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));
    await tester.pump();
    await tester.tap(find.byTooltip('Collapse sidebar'));
    await tester.pump();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump();
    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pump();
    expect(
      tester
          .widget<ListTile>(find.widgetWithText(ListTile, 'Settings'))
          .selected,
      isTrue,
    );
    await tester.tap(find.byTooltip('Collapse sidebar'));
    await tester.pump();
    tester.view.physicalSize = const Size(400, 900);
    await tester.pump();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    tester.view.physicalSize = const Size(1400, 900);
    await tester.pump();
    expect(find.byTooltip('Expand sidebar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mobile keeps bottom navigation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));
    await tester.pump();
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      2,
    );
    expect(tester.takeException(), isNull);
  });
}
