// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rohobot_mobile/navigation/app_router.dart';

void main() {
  testWidgets('landing page displays Rohobot pathways', (tester) async {
    tester.view.physicalSize = const Size(576, 4096);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: AppRouter(initialRoute: AppRoute.landing)),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('A digital platform designed to connect'),
      findsOneWidget,
    );
    expect(find.text('Register your Organization'), findsOneWidget);
    expect(find.text('Healthcare professionals'), findsOneWidget);
    expect(find.text('Healthcare employers'), findsOneWidget);
    expect(find.text('Built for Ethiopia'), findsOneWidget);
    expect(find.text('Designed around care teams.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('candidate sign in opens from the landing page', (tester) async {
    tester.view.physicalSize = const Size(700, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: AppRouter(initialRoute: AppRoute.landing)),
    );
    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();

    expect(find.text('Sign in to Rohobot'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
  });

  testWidgets('system back returns from sign in to the landing page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: AppRouter(initialRoute: AppRoute.landing)),
    );
    await tester.tap(find.text('Sign in').first);
    await tester.pumpAndSettle();

    expect(find.text('Sign in to Rohobot'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Sign in to Rohobot'), findsNothing);
    expect(
      find.textContaining('A digital platform designed to connect'),
      findsOneWidget,
    );
  });

  testWidgets('admin sign-in shows a helpful mobile app message', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(700, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: AppRouter(initialRoute: AppRoute.unauthorized)),
    );

    expect(find.text('Admin sign-in unavailable'), findsOneWidget);
    expect(
      find.textContaining('Administrator accounts are not supported'),
      findsOneWidget,
    );

    await tester.tap(find.text('Return to Home'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('A digital platform designed to connect'),
      findsOneWidget,
    );
  });
}
