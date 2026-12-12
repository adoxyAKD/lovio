import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovio/app/router/routes.dart';
import 'package:lovio/app/theme/app_theme.dart';
import 'package:lovio/app/theme/theme_palette.dart';
import 'package:lovio/features/creation/constants/mini_book_templates.dart';
import 'package:lovio/features/creation/constants/sample_gallery_presets.dart';
import 'package:lovio/features/creation/data/data_sources/remote/creations_remote_data_source.dart';
import 'package:lovio/features/creation/domain/entities/creation_document.dart';
import 'package:lovio/features/creation/domain/entities/mini_book_document.dart';
import 'package:lovio/features/creation/domain/entities/page_document.dart';
import 'package:lovio/features/creation/domain/repositories/creations_repository.dart';
import 'package:lovio/features/creation/presentation/screens/create_hub_screen.dart';
import 'package:lovio/features/creation/presentation/screens/page_editor_screen.dart';
import 'package:lovio/features/creation/presentation/screens/sample_preview_gallery_screen.dart';
import 'package:lovio/features/creation/presentation/screens/shared_card_viewer_screen.dart';
import 'package:lovio/features/creation/presentation/screens/short_book_creator_screen.dart';
import 'package:lovio/features/creation/presentation/view_models/creations_view_model.dart';
import 'package:lovio/features/creation/presentation/view_models/page_editor_view_model.dart';
import 'package:lovio/features/creation/presentation/view_models/short_book_view_model.dart';
import 'package:lovio/features/creation/presentation/widgets/interactive_mini_book_view.dart';

GoRouter _buildTestRouter() {
  return GoRouter(
    initialLocation: AppRoutes.create,
    routes: [
      GoRoute(
        path: AppRoutes.create,
        builder: (_, __) => const CreateHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.createSamples,
        builder: (_, state) {
          final extra = state.extra;
          final cat = extra is Map && extra['category'] is String
              ? extra['category'] as String
              : 'page';
          return SamplePreviewGalleryScreen(initialCategory: cat);
        },
      ),
      GoRoute(
        path: AppRoutes.createShortBook,
        builder: (_, __) => const ShortBookCreatorScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPageEditor,
        builder: (_, __) => const PageEditorScreen(),
      ),
    ],
  );
}

void main() {
  group('Sample Presets & Mini Book Model Tests', () {
    test('All categories provide 10 curated samples and templates', () {
      expect(SampleGalleryPresets.pageSamples.length, 10);
      expect(SampleGalleryPresets.cardSamples.length, 10);
      expect(SampleGalleryPresets.letterSamples.length, 10);
      expect(MiniBookTemplates.allTemplates.length, 10);
    });

    test('MiniBookDocument serializes & restores front cover, inner pages & back cover', () {
      final src = MiniBookTemplates.allTemplates.first;
      final json = src.toJson();
      expect(json['kind'], 'miniBook');

      final restored = MiniBookDocument.fromJson(json);
      expect(restored.id, src.id);
      expect(restored.title, src.title);
      expect(restored.frontCover.title, src.frontCover.title);
      expect(restored.backCover.headline, src.backCover.headline);
      expect(restored.pages.length, src.pages.length);
      expect(restored.totalSpreads, src.pages.length + 2);
    });

    test('ShortBookNotifier supports add, duplicate, reorder, delete & Undo/Redo', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(shortBookProvider.notifier);

      final initialCount = container.read(shortBookProvider).document.pages.length;
      notifier.addInnerPage(layout: MiniBookPageLayout.splitMemory);
      expect(container.read(shortBookProvider).document.pages.length, initialCount + 1);
      expect(container.read(shortBookProvider).canUndo, isTrue);

      notifier.undo();
      expect(container.read(shortBookProvider).document.pages.length, initialCount);
      expect(container.read(shortBookProvider).canRedo, isTrue);

      notifier.redo();
      expect(container.read(shortBookProvider).document.pages.length, initialCount + 1);

      notifier.duplicateInnerPage(0);
      expect(container.read(shortBookProvider).document.pages.length, initialCount + 2);

      notifier.reorderInnerPages(0, 2);
      expect(container.read(shortBookProvider).document.pages.length, initialCount + 2);

      notifier.deleteInnerPage(0);
      expect(container.read(shortBookProvider).document.pages.length, initialCount + 1);
    });

    test('Back cover stays theme-synced with front cover & inner pages edit independently', () async {
      final repo = _InMemoryCreationsRepo();
      final container = ProviderContainer(
        overrides: [
          creationsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(shortBookProvider.notifier);
      final tpl = MiniBookTemplates.allTemplates.first;
      notifier.startFromTemplate(tpl);

      // Update Front Cover visual identity
      notifier.updateFrontCover(
        (c) => c.copyWith(
          title: 'Starlit Vows',
          coverStyle: MiniBookCoverStyle.velvetNoir,
          themeColors: const [0xFF0F172A, 0xFF312E81],
          textColor: 0xFFF8FAFC,
          accentColor: 0xFFFBBF24,
          fontFamily: 'Playfair Display',
          badgeEmoji: '🌙',
        ),
      );

      var doc = container.read(shortBookProvider).document;
      expect(doc.backCover.themeColors, const [0xFF0F172A, 0xFF312E81]);
      expect(doc.backCover.coverStyle, MiniBookCoverStyle.velvetNoir);
      expect(doc.backCover.textColor, 0xFFF8FAFC);
      expect(doc.backCover.accentColor, 0xFFFBBF24);
      expect(doc.backCover.fontFamily, 'Playfair Display');
      expect(doc.backCover.badgeEmoji, '🌙');

      // Editing Back Cover copy keeps front cover visual theme intact
      notifier.updateBackCover(
        (b) => b.copyWith(
          headline: 'Forever Under the Stars',
          blurb: 'Chapter by chapter, always together.',
          signature: 'With all my love',
          themeColors: const [0xFF000000, 0xFF111111],
        ),
      );
      doc = container.read(shortBookProvider).document;
      expect(doc.backCover.headline, 'Forever Under the Stars');
      expect(doc.backCover.themeColors, const [0xFF0F172A, 0xFF312E81]);

      // Independent Page 0 element CRUD, positioning, layering, and borders
      final page1Before = doc.pages[1];
      notifier.addPageTextElement(0, text: 'Page Zero Note');
      final textId = container.read(shortBookProvider).selectedElementId!;
      notifier.updatePageElement(
        0,
        textId,
        (e) => e.copyWith(
          isBold: true,
          isItalic: true,
          fontSize: 20,
          scale: 1.35,
          rotation: 0.25,
        ),
      );
      notifier.movePageElementLive(0, textId, 18, -12);

      notifier.addPagePhotoElement(0, 'data:image/png;base64,abc', shape: PhotoShape.heart);
      notifier.addPageStickerElement(0, '✨');
      final stickerId = container.read(shortBookProvider).selectedElementId!;

      notifier.duplicatePageElement(0, stickerId);
      final dupStickerId = container.read(shortBookProvider).selectedElementId!;
      expect(dupStickerId, isNot(stickerId));

      notifier.sendPageElementBack(0, dupStickerId);
      notifier.bringPageElementFront(0, textId);
      notifier.deletePageElement(0, dupStickerId);

      notifier.updateInnerPage(
        0,
        (p) => p.copyWith(
          borderStyle: MiniBookPageBorderStyle.doubleGold,
          borderColor: 0xFFD97706,
          backgroundConfig: const PageBackgroundConfig(
            gradientColors: [0xFFFFFBF7, 0xFFFFE4E6],
            animationEffect: BackgroundAnimationEffect.starryNight,
          ),
        ),
      );

      doc = container.read(shortBookProvider).document;
      expect(doc.pages[0].elements.length, 3);
      expect(doc.pages[0].borderStyle, MiniBookPageBorderStyle.doubleGold);
      expect(doc.pages[0].backgroundConfig?.animationEffect, BackgroundAnimationEffect.starryNight);
      expect(doc.pages[1].elements.length, page1Before.elements.length);
      expect(doc.pages[1].borderStyle, page1Before.borderStyle);

      // Verify full JSON persistence round-trip
      final restored = MiniBookDocument.fromJson(doc.toJson());
      expect(restored.backCover.themeColors, const [0xFF0F172A, 0xFF312E81]);
      expect(restored.backCover.coverStyle, MiniBookCoverStyle.velvetNoir);
      expect(restored.pages[0].elements.length, 3);
      expect(restored.pages[0].borderStyle, MiniBookPageBorderStyle.doubleGold);
      expect(
        restored.pages[0].backgroundConfig?.animationEffect,
        BackgroundAnimationEffect.starryNight,
      );
    });

    test('Photo crop/pan/fit & page typography spacing serialize cleanly and alignment helpers position elements', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(shortBookProvider.notifier);
      notifier.startFromTemplate(MiniBookTemplates.allTemplates.first);

      // Update inner page typography spacing & styling
      notifier.updateInnerPage(
        0,
        (p) => p.copyWith(
          letterSpacing: 1.8,
          lineHeight: 1.75,
          isBold: true,
          isItalic: true,
        ),
      );

      // Add Photo with crop/zoom/pan/fit + test nudge & alignment
      notifier.addPagePhotoElement(0, 'data:image/png;base64,abc', shape: PhotoShape.polaroidFrame);
      final photoId = container.read(shortBookProvider).selectedElementId!;
      notifier.updatePageElement(
        0,
        photoId,
        (e) => e.copyWith(
          imageScale: 1.85,
          imageOffsetX: -0.35,
          imageOffsetY: 0.42,
          imageFit: 'contain',
        ),
      );
      notifier.alignPageElement(0, photoId, 'centerH');
      final alignedX = container.read(shortBookProvider).document.pages[0].elements.last.x;
      expect(alignedX, closeTo((280.0 - 132.0) / 2, 0.5));

      notifier.nudgePageElement(0, photoId, 6, -4);
      final nudged = container.read(shortBookProvider).document.pages[0].elements.last;
      expect(nudged.x, closeTo(alignedX + 6, 0.5));

      final restored = MiniBookDocument.fromJson(
        container.read(shortBookProvider).document.toJson(),
      );
      expect(restored.pages[0].letterSpacing, closeTo(1.8, 0.01));
      expect(restored.pages[0].lineHeight, closeTo(1.75, 0.01));
      expect(restored.pages[0].isBold, isTrue);
      expect(restored.pages[0].isItalic, isTrue);
      final restoredPhoto = restored.pages[0].elements.last;
      expect(restoredPhoto.imageScale, closeTo(1.85, 0.01));
      expect(restoredPhoto.imageOffsetX, closeTo(-0.35, 0.01));
      expect(restoredPhoto.imageOffsetY, closeTo(0.42, 0.01));
      expect(restoredPhoto.imageFit, 'contain');
    });
  });

  group('Create Studio Dual Buttons, Sample Gallery & Mini Book Creator UI Tests', () {
    testWidgets('Create Studio shows Sample Preview & Create Own on cards and opens 10-sample gallery',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _InMemoryCreationsRepo();
      addTearDown(repo.dispose);
      final router = _buildTestRouter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            creationsRepositoryProvider.overrideWithValue(repo),
            creationsRemoteDataSourceProvider
                .overrideWithValue(_NoopRemote()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Sample Preview'), findsWidgets);
      expect(find.text('Create Own'), findsWidgets);

      // Tap Sample Preview on the first card (Create a Page)
      await tester.tap(find.text('Sample Preview').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(SamplePreviewGalleryScreen), findsOneWidget);
      expect(find.text('10 Samples'), findsOneWidget);
      expect(find.text('My Promise to You'), findsOneWidget);

      // Tap Customize on the first visible sample -> clones & opens PageEditorScreen
      await tester.tap(find.text('Customize').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(PageEditorScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Create Short Book opens Interactive Mini Book Creator with Front Cover, Inner Pages, Back Cover & Save',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _InMemoryCreationsRepo();
      addTearDown(repo.dispose);
      final container = ProviderContainer(
        overrides: [
          creationsRepositoryProvider.overrideWithValue(repo),
          creationsRemoteDataSourceProvider.overrideWithValue(_NoopRemote()),
        ],
      );
      addTearDown(container.dispose);

      final router = _buildTestRouter();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap Create Own on the 2nd card (Create Short Book)
      await tester.tap(find.text('Create Own').at(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(ShortBookCreatorScreen), findsOneWidget);
      expect(find.text('Front Cover'), findsWidgets);

      // Turn page to Page 1 -> then add a page -> then switch to Back Cover
      await tester.tap(find.text('Page 1').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 560));

      await tester.tap(find.text('+ Add Page'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 560));
      expect(container.read(shortBookProvider).document.pages.length, 4);

      // Turn forward from Page 4 to Back Cover via the next-page chevron button
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 560));
      expect(container.read(shortBookProvider).isBackCover, isTrue);

      // Save Mini Book to Library
      await tester.tap(find.byTooltip('Save to Library'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(repo.saved.length, 1);
      expect(repo.saved.first.content['kind'], 'miniBook');

      // Also verify SharedCardViewerScreen renders Mini Book cleanly via its token
      final token = container.read(shortBookProvider).document.shareToken;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: SharedCardViewerScreen(token: token),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(SharedCardViewerScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Book front cover with photo & Photo Element bottom sheet on PageEditor have zero overflow on compact screens',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 680);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // 1. Mini Book with cover photo & long title on 360x680
      const tinyPngDataUri =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
      container.read(shortBookProvider.notifier).updateFrontCover(
            (c) => c.copyWith(
              title: 'Our Forever Keepsake Book',
              subtitle: 'Every laugh and quiet moment collected together',
              imagePath: tinyPngDataUri,
            ),
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 680),
              textScaler: TextScaler.linear(1.20),
            ),
            child: MaterialApp(
              theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
              home: const ShortBookCreatorScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Check Book Inner Page & Back Cover on compact 360x680 viewport with 1.2x font scale
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 560));

      // 2. PageEditorScreen with Photo added & selected -> test Photo Shapes sheet & scroll Photo Element sheet to bottom
      final pageNotifier = container.read(pageEditorProvider.notifier);
      pageNotifier.startNewPage(title: 'Photo Card', message: 'Memories');
      pageNotifier.addPhoto(tinyPngDataUri, shape: PhotoShape.roundedRectangle);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 680),
              textScaler: TextScaler.linear(1.20),
            ),
            child: MaterialApp(
              theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
              home: const PageEditorScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Style tab for selected Photo Element (opens Photo Element bottom dock)
      await tester.tap(find.text('Style'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Open View All Photo Shapes bottom sheet & verify zero overflow
      await tester.ensureVisible(find.text('View All'));
      await tester.tap(find.text('View All'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Photo Shapes & Frames (17)'), findsOneWidget);

      // Dismiss Photo Shapes sheet
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Scroll Photo Element sheet all the way to the bottom
      await tester.drag(
        find.text('Photo Frame & Shape (17 Options)'),
        const Offset(0, -450),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Entrance, Size & Rotation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ShortBookCreatorScreen Elements tab adds and inspects inner page elements cleanly', (tester) async {
      final repo = _InMemoryCreationsRepo();
      final container = ProviderContainer(
        overrides: [
          creationsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.read(shortBookProvider.notifier).startFromTemplate(MiniBookTemplates.allTemplates.first);
      container.read(shortBookProvider.notifier).setCurrentSpread(1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(390, 820)),
            child: MaterialApp(
              theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
              home: const ShortBookCreatorScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Switch to Elements tab and add a custom Text element on Page 1
      await tester.tap(find.text('Elements'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('+ Add Text'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Text Element'), findsOneWidget);
      expect(find.text('Duplicate'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      // Return from selected Element Inspector back to tab bar via Done, then check Page & BG
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Page & BG'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Double Frame'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Book Creator Expand/Compact dock, redesigned 3-field Text Sheet, Photo Crop & Responsive Recipient Book View work cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _InMemoryCreationsRepo();
      addTearDown(repo.dispose);
      final container = ProviderContainer(
        overrides: [
          creationsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(shortBookProvider.notifier);
      notifier.startFromTemplate(MiniBookTemplates.allTemplates.first);
      notifier.setCurrentSpread(1);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: const ShortBookCreatorScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 1. Expand dock up to 60% and back to Compact (40%)
      expect(find.text('Expand'), findsOneWidget);
      await tester.tap(find.text('Expand'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));
      expect(find.text('Compact'), findsOneWidget);

      await tester.tap(find.text('Compact'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));
      expect(find.text('Expand'), findsOneWidget);

      // 2. Open redesigned 3-field Text Editor Bottom Sheet
      await tester.ensureVisible(find.text('Text Sheet'));
      await tester.tap(find.text('Text Sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Words (3 Fields)'), findsOneWidget);
      expect(find.text('1 • Page Heading'), findsOneWidget);
      expect(find.text('2 • Story / Message'), findsOneWidget);
      expect(find.text('3 • Top Chapter Label'), findsOneWidget);

      await tester.tap(find.text('Style & Align'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Format, Align & Spacing'), findsOneWidget);

      await tester.tap(find.text('Done Editing'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 3. Add Photo element on inner page & verify Crop + Position/Align controls appear
      const tinyPng =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
      notifier.addPagePhotoElement(0, tinyPng, shape: PhotoShape.heart);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Photo Element'), findsOneWidget);
      await tester.ensureVisible(find.text('Crop, Zoom & Framing'));
      expect(find.text('Crop, Zoom & Framing'), findsOneWidget);
      expect(find.text('Position & Align on Page'), findsOneWidget);

      // 4. Verify Responsive Recipient Full-Screen Book View across phone & tablet
      final token = container.read(shortBookProvider).document.shareToken;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: SharedCardViewerScreen(token: token),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(BookAmbientBackdrop), findsOneWidget);
      expect(find.byType(InteractiveMiniBookView), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Resize to tablet viewport (800x1200) and verify book adapts without overflow
      tester.view.physicalSize = const Size(800, 1200);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(BookAmbientBackdrop), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _InMemoryCreationsRepo implements CreationsRepository {
  final List<CreationDocument> saved = [];
  final StreamController<List<CreationDocument>> _ctrl =
      StreamController<List<CreationDocument>>.broadcast();

  @override
  Future<List<CreationDocument>> getCreations() async =>
      List<CreationDocument>.unmodifiable(saved);

  @override
  Future<CreationDocument> saveCreationLocally(CreationDocument doc) async {
    final idx = saved.indexWhere((c) => c.id == doc.id);
    if (idx >= 0) {
      saved[idx] = doc;
    } else {
      saved.insert(0, doc);
    }
    _ctrl.add(List<CreationDocument>.unmodifiable(saved));
    return doc;
  }

  @override
  Future<CreationDocument> syncToCloud(String id) async {
    final idx = saved.indexWhere((c) => c.id == id);
    if (idx < 0) throw StateError('Missing $id');
    final synced = saved[idx].copyWith(syncStatus: SyncStatus.synced);
    saved[idx] = synced;
    _ctrl.add(List<CreationDocument>.unmodifiable(saved));
    return synced;
  }

  @override
  Future<void> deleteCreation(String id) async {
    saved.removeWhere((c) => c.id == id);
    _ctrl.add(List<CreationDocument>.unmodifiable(saved));
  }

  @override
  Stream<List<CreationDocument>> watchCreations() => _ctrl.stream;

  void dispose() => _ctrl.close();
}

class _NoopRemote implements CreationsRemoteDataSource {
  @override
  Future<void> deleteFromCloud(String id) async {}
  @override
  Future<List<CreationDocument>> fetchAllCreations() async => const [];
  @override
  Future<CreationDocument?> fetchCreationById(String id) async => null;
  @override
  Future<Map<String, dynamic>> uploadCreation(CreationDocument doc) async => {
        'cloudDocId': doc.id,
        'lastSyncedAt': DateTime.now(),
      };
}
