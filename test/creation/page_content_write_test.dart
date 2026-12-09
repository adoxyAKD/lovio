import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovio/app/theme/app_theme.dart';
import 'package:lovio/app/theme/theme_palette.dart';
import 'package:lovio/features/creation/domain/entities/page_document.dart';
import 'package:lovio/features/creation/presentation/screens/page_content_write_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _buildTestHarness() {
  return ProviderScope(
    child: MaterialApp(
      theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
      home: const PageContentWriteScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PageContentWriteScreen Redesign Tests', () {
    testWidgets(
        'renders distraction-free writing screen with counter, inspiration icon, and drafts icon',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestHarness());
      await tester.pumpAndSettle();

      expect(find.text('Words from the heart'), findsOneWidget);
      expect(find.text('0/500'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_outlined), findsOneWidget);
      expect(find.byIcon(Icons.history_edu_rounded), findsOneWidget);
      expect(find.text('Romantic Inspiration'), findsNothing);
      expect(find.text('Unsaved draft found from earlier session'),
          findsNothing);
    });

    testWidgets('enforces strict 500-character limit and updates counter',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestHarness());
      await tester.pumpAndSettle();

      final messageField = find.byType(TextField).last;
      final overLimitText = 'A' * 560;

      await tester.enterText(messageField, overLimitText);
      await tester.pump();

      expect(find.text('500/500'), findsOneWidget);
      final textFieldWidget = tester.widget<TextField>(messageField);
      expect(textFieldWidget.controller?.text.length, 500);
    });

    testWidgets(
        'tapping inspiration icon opens sheet and inserts chosen message',
        (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.auto_awesome_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Words to spark yours'), findsOneWidget);
      expect(find.text('My Promise to You'), findsOneWidget);

      await tester.tap(find.text('My Promise to You'));
      await tester.pumpAndSettle();

      expect(find.text('Words to spark yours'), findsNothing);
      final titleField = tester.widget<TextField>(find.byType(TextField).first);
      final messageField =
          tester.widget<TextField>(find.byType(TextField).last);
      expect(titleField.controller?.text, 'My Promise to You');
      expect(messageField.controller?.text, contains('In your eyes'));
    });

    testWidgets(
        'tapping drafts icon displays saved drafts and continues editing selected draft',
        (WidgetTester tester) async {
      final savedDraft = PageDocument(
        id: 'draft_1',
        title: 'Midnight Letter',
        writtenMessage: 'You mean everything to me.',
        shareToken: 'abc1234567',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        updatedAt: DateTime.now().subtract(const Duration(minutes: 10)),
      );
      SharedPreferences.setMockInitialValues({
        'lovio_page_drafts_v1': jsonEncode([savedDraft.toJson()]),
      });

      await tester.pumpWidget(_buildTestHarness());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.history_edu_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Saved Drafts'), findsOneWidget);
      expect(find.text('Midnight Letter'), findsOneWidget);
      expect(find.text('Continue Writing'), findsOneWidget);

      await tester.tap(find.text('Continue Writing'));
      await tester.pumpAndSettle();

      final titleField = tester.widget<TextField>(find.byType(TextField).first);
      final messageField =
          tester.widget<TextField>(find.byType(TextField).last);
      expect(titleField.controller?.text, 'Midnight Letter');
      expect(messageField.controller?.text, 'You mean everything to me.');
      expect(find.text('26/500'), findsOneWidget);
    });
  });
}
