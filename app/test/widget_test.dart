import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bookmark_manager/utils/constants.dart';

import 'package:bookmark_manager/main.dart';

Future<void> pumpTestApp(WidgetTester tester) async {
  await tester.pumpWidget(const ProviderScope(child: MyApp()));
  await tester.pump();
}

void main() {
  testWidgets('App title is set correctly', (WidgetTester tester) async {
    await pumpTestApp(tester);

    final title = tester.widget<MaterialApp>(find.byType(MaterialApp)).title;
    expect(title, AppConstants.appName);
  });

  testWidgets('NavigationBar shows all three destinations', (WidgetTester tester) async {
    await pumpTestApp(tester);

    final navigationBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigationBar.destinations.length, 3);

    expect(find.text('推荐'), findsOneWidget);
    expect(find.text('收藏'), findsOneWidget);
    expect(find.text('标签'), findsOneWidget);
  });

  testWidgets('HomeScreen appBar title is rendered', (WidgetTester tester) async {
    await pumpTestApp(tester);

    expect(find.text('每日推荐'), findsOneWidget);
  });
}
