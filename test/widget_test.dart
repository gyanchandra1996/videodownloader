import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflow/app.dart';
import 'package:mediaflow/core/services/settings_service.dart';
import 'package:mediaflow/data/database/app_database.dart';
import 'package:mediaflow/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MediaFlow app renders home dashboard and bottom navigation',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final testDb = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(testDb),
        ],
        child: const MediaFlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('MediaFlow'), findsOneWidget);
    expect(find.text('Smart URL Analyzer'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Playlists'), findsWidgets);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Downloads'));
    await tester.pumpAndSettle();
    expect(find.text('Queue, progress & history'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance, downloads, API & privacy'), findsOneWidget);
    expect(find.text('APPEARANCE'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('YouTube Data API Key'), findsOneWidget);

    await testDb.close();
  });
}
