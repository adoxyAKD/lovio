import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lovio/app/router/routes.dart';
import 'package:lovio/app/theme/app_theme.dart';
import 'package:lovio/app/theme/theme_palette.dart';
import 'package:lovio/features/creation/data/data_sources/local_creations_data_source.dart';
import 'package:lovio/features/creation/data/data_sources/remote/creations_remote_data_source.dart';
import 'package:lovio/features/creation/data/repositories/creations_repository_impl.dart';
import 'package:lovio/features/creation/domain/entities/creation_document.dart';
import 'package:lovio/features/creation/domain/entities/creation_item.dart';
import 'package:lovio/features/creation/domain/entities/page_document.dart';
import 'package:lovio/features/creation/domain/repositories/creations_repository.dart';
import 'package:lovio/features/creation/presentation/screens/complete_preview_screen.dart';
import 'package:lovio/features/creation/presentation/screens/create_hub_screen.dart';
import 'package:lovio/features/creation/presentation/screens/final_share_preview_screen.dart';
import 'package:lovio/features/creation/presentation/screens/page_content_write_screen.dart';
import 'package:lovio/features/creation/presentation/screens/page_editor_screen.dart';
import 'package:lovio/features/creation/presentation/screens/page_preview_screen.dart';
import 'package:lovio/features/creation/presentation/screens/shared_card_viewer_screen.dart';
import 'package:lovio/features/creation/presentation/screens/surprise_customization_screen.dart';
import 'package:lovio/features/creation/presentation/view_models/creations_view_model.dart';
import 'package:lovio/features/creation/presentation/view_models/page_editor_view_model.dart';
import 'package:lovio/features/creation/presentation/widgets/creation_step_indicator.dart';
import 'package:lovio/features/creation/presentation/widgets/lovio_card_canvas.dart';
import 'package:lovio/features/creation/presentation/widgets/page_share_sheet.dart';
import 'package:lovio/features/creation/presentation/widgets/slide_to_share_bar.dart';
import 'package:lovio/features/creation/presentation/widgets/surprise_opening_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

GoRouter _buildCreationFlowRouter({String initialLocation = AppRoutes.createPagePreview}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.create,
        builder: (_, __) => const CreateHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPageWrite,
        builder: (_, __) => const PageContentWriteScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPageEditor,
        builder: (_, __) => const PageEditorScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPagePreview,
        builder: (_, __) => const PagePreviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPageCustomizeSurprise,
        builder: (_, state) {
          final extra = state.extra;
          final initialStepOne =
              extra is Map && extra['initialStepOne'] == true;
          return SurpriseCustomizationScreen(initialStepOne: initialStepOne);
        },
      ),
      GoRoute(
        path: AppRoutes.createPageCompletePreview,
        builder: (_, __) => const CompletePreviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.createPageFinalShare,
        builder: (_, __) => const FinalSharePreviewScreen(),
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SurpriseConfig, ShareCustomization & 19 Opening Styles Tests', () {
    test('All 19 OpeningRevealStyle, SurpriseConfig & ShareCustomization serialize/restore accurately', () {
      expect(OpeningRevealStyle.values.length, 19);
      for (final style in OpeningRevealStyle.values) {
        expect(style.label.isNotEmpty, isTrue);
        expect(style.emoji.isNotEmpty, isTrue);
        expect(style.description.isNotEmpty, isTrue);

        final doc = PageDocument(
          id: 'doc-${style.id}',
          title: 'Secret Card Title',
          writtenMessage: 'Secret Body Message',
          shareToken: 'tok12345',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          openingStyle: style,
          occasion: CardOccasion.birthday,
          openingIntroText: 'Custom intro greeting',
          openingFontFamily: 'Great Vibes',
          openingTextColor: 0xFFFDE68A,
          openingTextAlign: 'left',
          surpriseConfig: const SurpriseConfig(
            introFontSize: 22.0,
            introTextPosition: 'center',
            introTextAnimation: 'pulseGlow',
            themePresetId: 'birthdayConfetti',
            backgroundType: 'solid',
            backgroundColor: 0xFF3B0764,
            backgroundImageOpacity: 0.7,
            backgroundBlur: 8.0,
            glowIntensity: 0.9,
            particleEffect: BackgroundAnimationEffect.confettiCelebration,
            idleAnimation: 'gentleBounce',
            animationSpeed: 1.3,
            objectScale: 1.15,
            objectOffsetY: -12.0,
            revealTransition: 'sparkleBurst',
            buttonText: 'Reveal My Gift',
            buttonStyle: 'glass',
            buttonColor: 0xFFF59E0B,
            buttonShape: 'rounded',
            buttonGlowIntensity: 0.85,
            buttonAnimation: 'bounce',
            buttonAnimationIntensity: 0.8,
          ),
          shareConfig: const ShareCustomization(
            customMessage: 'I made something special for you ❤️',
            bannerId: 'birthday',
            bannerHeadline: 'Birthday Surprise Inside!',
          ),
        );

        final decoded = PageDocument.fromJson(doc.toJson());
        expect(decoded.openingStyle, style);
        expect(decoded.occasion, CardOccasion.birthday);
        expect(decoded.openingIntroText, 'Custom intro greeting');
        expect(decoded.surpriseConfig.introFontSize, 22.0);
        expect(decoded.surpriseConfig.introTextPosition, 'center');
        expect(decoded.surpriseConfig.buttonText, 'Reveal My Gift');
        expect(decoded.surpriseConfig.buttonStyle, 'glass');
        expect(decoded.surpriseConfig.animationSpeed, 1.3);
        expect(decoded.shareConfig.customMessage, 'I made something special for you ❤️');
        expect(decoded.shareConfig.bannerId, 'birthday');
        expect(decoded.shareConfig.bannerHeadline, 'Birthday Surprise Inside!');
      }
    });

    testWidgets('SurpriseOpeningView hides card content & applies customized button + intro',
        (WidgetTester tester) async {
      final doc = PageDocument(
        id: 'secret-id-1',
        title: 'Hidden Anniversary Title',
        writtenMessage: 'Top Secret Card Message',
        shareToken: 'tok77777',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
        openingStyle: OpeningRevealStyle.floatingBalloons,
        occasion: CardOccasion.birthday,
        openingIntroText: 'Tap gently to see your birthday surprise!',
        surpriseConfig: const SurpriseConfig(
          buttonText: 'Reveal My Gift',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SurpriseOpeningView(
            document: doc,
            onRevealed: () {},
            onBack: () {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 180));

      expect(find.text('Tap gently to see your birthday surprise!'), findsOneWidget);
      expect(find.text('Reveal My Gift'), findsOneWidget);
      expect(find.text('Hidden Anniversary Title'), findsNothing);
      expect(find.text('Top Secret Card Message'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Multi-Step Card Preview, Surprise Customization & Share Workflow Tests', () {
    testWidgets(
        'Step 1 shows card preview with Back to Edit, Save to Library, Slide to Continue (no sharing) & slides to Step 2',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(pageEditorProvider.notifier).startNewPage(
            title: 'Forever Us',
            message: 'You make every moment luminous.',
          );

      final router = _buildCreationFlowRouter(
        initialLocation: AppRoutes.createPagePreview,
      );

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
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.takeException(), isNull);
      expect(find.byType(LovioLogicalCardLayer), findsOneWidget);
      expect(find.text('Back to Edit'), findsOneWidget);
      expect(find.text('Save to Library'), findsOneWidget);
      expect(find.text('Slide to Continue'), findsOneWidget);
      // Confirm ZERO sharing options exist on Step 1
      expect(find.text('WhatsApp'), findsNothing);
      expect(find.text('Telegram'), findsNothing);
      expect(find.byType(PageShareSheet), findsNothing);

      // Short drag snaps back safely without navigating
      final sliderFinder = find.byType(SlideToShareBar);
      await tester.drag(sliderFinder, const Offset(60, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byType(SurpriseCustomizationScreen), findsNothing);

      // Complete Slide to Continue -> navigates to Step 2 (SurpriseCustomizationScreen)
      await tester.drag(sliderFinder, const Offset(320, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 520));

      expect(find.byType(SurpriseCustomizationScreen), findsOneWidget);
      expect(find.text('Customize Surprise'), findsOneWidget);
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Object'), findsOneWidget);
      expect(find.text('Motion'), findsOneWidget);
      expect(find.text('Effects'), findsOneWidget);
      expect(find.text('Button'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Complete Preview actions (Save, direct Share, Full Screen) & Modern Share Sheet (Copy Link, Quick Apps, Slide to Share native, zero editing)',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;

      final methodCalls = <String>[];
      const shareChannel = MethodChannel('app.lovio/native_share');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        shareChannel,
        (call) async {
          methodCalls.add(call.method);
          return true;
        },
      );

      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(shareChannel, null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(pageEditorProvider.notifier);
      notifier.startNewPage(
        title: 'Secret Revealed Card',
        message: 'Only visible after opening!',
      );
      notifier.setOpeningScreenConfig(
        introText: 'Before you open, close your eyes...',
      );

      final router = _buildCreationFlowRouter(
        initialLocation: AppRoutes.createPageCompletePreview,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Before reveal: intro visible, compact top-bar Save to Library icon & Full Screen available, card body hidden
      expect(find.byType(CompletePreviewScreen), findsOneWidget);
      expect(find.text('Before you open, close your eyes...'), findsOneWidget);
      expect(find.text('Only visible after opening!'), findsNothing);
      expect(find.byTooltip('Save to Library'), findsOneWidget);
      expect(find.byTooltip('Full Screen'), findsOneWidget);

      // Test Full Screen toggle & Collapse
      await tester.tap(find.byTooltip('Full Screen'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Collapse'), findsOneWidget);
      await tester.tap(find.text('Collapse'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byTooltip('Save to Library'), findsOneWidget);

      // Trigger reveal via Skip/Reveal
      await tester.tap(find.text('Skip animation ➔'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));

      // Card body revealed with top Save to Library icon & single bottom Slide to Share bar
      expect(find.text('Only visible after opening!'), findsOneWidget);
      expect(find.byTooltip('Save to Library'), findsOneWidget);
      expect(find.byType(SlideToShareBar), findsOneWidget);
      expect(find.text('Slide to Share'), findsOneWidget);
      expect(find.text('Continue to Share'), findsNothing);
      expect(find.widgetWithText(ElevatedButton, 'Share'), findsNothing);

      // Slide to Share -> opens Share Sheet directly (zero intermediate screen)
      await tester.drag(find.byType(SlideToShareBar), const Offset(320, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.byType(FinalSharePreviewScreen), findsNothing);
      expect(find.byType(PageShareSheet), findsOneWidget);

      // Verify clean modern Share Sheet contents: link, editable message, quick apps, normal Share button
      final inSheet = find.descendant(
        of: find.byType(PageShareSheet),
        matching: find.byType(TextField),
      );
      expect(
        find.descendant(
          of: find.byType(PageShareSheet),
          matching: find.text('Share Card'),
        ),
        findsOneWidget,
      );
      expect(find.text('Card Link'), findsOneWidget);
      expect(find.textContaining('https://lovio-e5990.web.app/p/'),
          findsOneWidget);
      expect(find.text('Copy Link'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      expect(inSheet, findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('Telegram'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PageShareSheet),
          matching: find.text('Share'),
        ),
        findsOneWidget,
      );

      // Strictly NO SlideToShareBar inside the Share Sheet
      expect(
        find.descendant(
          of: find.byType(PageShareSheet),
          matching: find.byType(SlideToShareBar),
        ),
        findsNothing,
      );

      // Edit custom share message & test Reset
      await tester.enterText(inSheet, 'Open this special card I made for you!');
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        container.read(pageEditorProvider).document.shareConfig.customMessage,
        'Open this special card I made for you!',
      );
      expect(find.text('Reset'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        container.read(pageEditorProvider).document.shareConfig.customMessage,
        PageShareSheet.defaultShareMessage,
      );

      // Test Copy Link success state
      await tester.tap(find.text('Copy Link'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      expect(find.text('Copied'), findsOneWidget);

      // Test Quick App share triggers WhatsApp method channel
      await tester.tap(find.text('WhatsApp'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(methodCalls, contains('shareWhatsApp'));

      // Test normal prominent Share button triggers native Android share sheet
      await tester.tap(
        find.descendant(
          of: find.byType(PageShareSheet),
          matching: find.text('Share'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(methodCalls, contains('shareText'));
      expect(tester.takeException(), isNull);
    });

    test('PageBackgroundConfig & PageElementModel preserve new visual animation fields & backward defaults', () {
      final legacyBg = PageBackgroundConfig.fromJson(const {});
      expect(legacyBg.ambientGlowIntensity, 0.45);
      expect(legacyBg.backgroundOverlayStyle, 'softSilk');

      const modernBg = PageBackgroundConfig(
        ambientGlowIntensity: 0.78,
        ambientGlowColor: 0xFFFFB6C1,
        backgroundOverlayStyle: 'romanticAura',
      );
      final decodedBg = PageBackgroundConfig.fromJson(modernBg.toJson());
      expect(decodedBg.ambientGlowIntensity, 0.78);
      expect(decodedBg.ambientGlowColor, 0xFFFFB6C1);
      expect(decodedBg.backgroundOverlayStyle, 'romanticAura');

      final legacyElem = PageElementModel.fromJson(const {
        'id': 'legacy-1',
        'type': 'text',
        'x': 20,
        'y': 40,
      });
      expect(legacyElem.entranceAnimation, 'fadeSlideUp');
      expect(legacyElem.motionEffect, 'none');
      expect(legacyElem.glowIntensity, 0.0);

      const modernElem = PageElementModel(
        id: 'modern-1',
        type: PageElementType.photo,
        x: 30,
        y: 80,
        entranceAnimation: 'cinematicReveal',
        motionEffect: 'shimmerGlow',
        glowIntensity: 0.65,
      );
      final decodedElem = PageElementModel.fromJson(modernElem.toJson());
      expect(decodedElem.entranceAnimation, 'cinematicReveal');
      expect(decodedElem.motionEffect, 'shimmerGlow');
      expect(decodedElem.glowIntensity, 0.65);
    });

    test('LocalCreationsDataSource persists complete card atomically on disk & reloads intact', () async {
      final tempDir = await Directory.systemTemp.createTemp('lovio_save_disk_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final repo = CreationsRepositoryImpl(
        localDataSource: LocalCreationsDataSource(customDirectory: tempDir),
        remoteDataSource: _NoopRemoteDataSource(),
      );
      final container = ProviderContainer(
        overrides: [creationsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final editor = container.read(pageEditorProvider.notifier);
      editor.startNewPage(
        title: 'Complete Cosmic Anniversary',
        message: 'Every star reminds me of us.',
      );
      editor.setOpeningStyle(OpeningRevealStyle.midnightStarlight);
      editor.setOpeningScreenConfig(introText: 'Tap gently to open...');
      editor.setBackground(
        const PageBackgroundConfig(
          gradientColors: [0xFF0A0F2C, 0xFF1E1B4B],
          animationEffect: BackgroundAnimationEffect.starryNight,
          ambientGlowIntensity: 0.85,
          backgroundOverlayStyle: 'starlightHalo',
          animationSpeed: 1.4,
        ),
      );

      final doc = editor.state.document;
      final creation = CreationDocument(
        id: doc.id,
        title: doc.title,
        type: CreationType.page,
        content: doc.toJson(),
        createdAt: doc.createdAt,
        updatedAt: doc.updatedAt,
        pageCount: 1,
      );

      // Concurrent saves & reads on the same ID must stay serialized and intact
      await Future.wait([
        repo.saveCreationLocally(creation),
        repo.getCreations(),
        repo.saveCreationLocally(creation.copyWith(title: 'Complete Cosmic Anniversary v2')),
      ]);

      final reloaded = await repo.getCreations();
      expect(reloaded.length, 1);
      expect(reloaded.first.title, 'Complete Cosmic Anniversary v2');
      final parsedDoc = PageDocument.fromJson(reloaded.first.content);
      expect(parsedDoc.title, 'Complete Cosmic Anniversary');
      expect(parsedDoc.openingStyle, OpeningRevealStyle.midnightStarlight);
      expect(parsedDoc.openingIntroText, 'Tap gently to open...');
      expect(parsedDoc.background.animationEffect,
          BackgroundAnimationEffect.starryNight);
      expect(parsedDoc.background.backgroundOverlayStyle, 'starlightHalo');
      expect(parsedDoc.background.animationSpeed, 1.4);
    });

    testWidgets(
        'Save button on CompletePreviewScreen saves card and displays PageSaveSuccessSheet',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _InMemoryCreationsRepository();
      addTearDown(repo.dispose);
      final container = ProviderContainer(
        overrides: [
          creationsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(pageEditorProvider.notifier);
      notifier.startNewPage(
        title: 'Saved From Complete Preview',
        message: 'You are my favorite adventure.',
      );
      notifier.setOpeningStyle(OpeningRevealStyle.midnightStarlight);

      final router = _buildCreationFlowRouter(
        initialLocation: AppRoutes.createPageCompletePreview,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Reveal complete card, then tap Save button on top bar
      await tester.tap(find.text('Skip animation ➔'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Save'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Verify PageSaveSuccessSheet opened & Save button reflects Saved state
      expect(repo.saved.length, 1);
      expect(repo.saved.first.title, 'Saved From Complete Preview');
      expect(
        container.read(pageEditorProvider).statusMessage,
        'Saved to My Library successfully! ✨',
      );
      expect(find.text('Saved to My Library! 📖✨'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Create Studio presents Direct Card (4-step) and Surprise Intro (5-step) modes and skips surprise for Direct Cards',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = _InMemoryCreationsRepository();
      addTearDown(repo.dispose);
      final container = ProviderContainer(
        overrides: [creationsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final router = _buildCreationFlowRouter(initialLocation: AppRoutes.create);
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
      await tester.pump(const Duration(milliseconds: 350));

      // Tapping Create a Page opens the 2-mode selector
      await tester.tap(find.text('Create a Page'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Choose Card Experience'), findsOneWidget);
      expect(find.text('Create a Direct Card'), findsOneWidget);
      expect(find.text('Create a Card with a Surprise Intro'), findsOneWidget);

      // Select Direct Card -> starts Step 1 of 4 at PageContentWriteScreen
      await tester.tap(find.text('Create a Direct Card'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(container.read(pageEditorProvider).document.hasSurpriseIntro, isFalse);
      expect(find.byType(PageContentWriteScreen), findsOneWidget);
      expect(find.byType(CreationStepIndicator), findsOneWidget);
      expect(find.text('Step 1 of 4'), findsOneWidget);
      expect(find.text('3 left'), findsOneWidget);

      // Enter content & advance -> Edit Card (Step 2 of 4)
      await tester.enterText(find.byType(TextField).last, 'Direct instant card!');
      await tester.tap(find.text('Next Step'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(PageEditorScreen), findsOneWidget);
      expect(find.text('Step 2 of 4'), findsOneWidget);

      // Tap Preview -> Direct Full Preview shows actual card immediately without SurpriseOpeningView
      await tester.tap(find.byIcon(Icons.visibility_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(CompletePreviewScreen), findsOneWidget);
      expect(find.byType(SurpriseOpeningView), findsNothing);
      expect(find.text('Direct instant card!'), findsOneWidget);
      expect(find.text('Step 3 of 4'), findsOneWidget);
      expect(find.text('Edit Again'), findsOneWidget);
      expect(find.byType(SlideToShareBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Card with Surprise Intro starts at Step 1 of 5, preserves surprise settings through Step 2 Content, and SharedCardViewer respects Direct mode',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(pageEditorProvider.notifier);
      notifier.startNewPage(hasSurpriseIntro: true);
      notifier.setOpeningStyle(OpeningRevealStyle.luxuryGiftBox);
      notifier.setOpeningScreenConfig(introText: 'Unwrap your gift!');

      final router = _buildCreationFlowRouter(initialLocation: AppRoutes.create);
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
      await tester.pump(const Duration(milliseconds: 350));

      // Open Surprise Intro Mode from Create Studio -> Step 1 of 5
      await tester.tap(find.text('Create a Page'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Create a Card with a Surprise Intro'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(SurpriseCustomizationScreen), findsOneWidget);
      expect(find.text('Step 1 of 5'), findsOneWidget);
      expect(find.text('4 left'), findsOneWidget);
      expect(find.text('Next Step'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Change style during Step 1, then advance to Step 2 Create Content
      notifier.setOpeningStyle(OpeningRevealStyle.luxuryGiftBox);
      notifier.setOpeningScreenConfig(introText: 'Step 1 kept intact');
      await tester.tap(find.text('Next Step'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(PageContentWriteScreen), findsOneWidget);
      expect(find.text('Step 2 of 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.enterText(find.byType(TextField).last, 'Surprise message body');
      await tester.tap(find.text('Next Step'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Step 3 Edit Card still retains Step 1 surprise intro configuration!
      expect(find.byType(PageEditorScreen), findsOneWidget);
      expect(find.text('Step 3 of 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final activeDoc = container.read(pageEditorProvider).document;
      expect(activeDoc.hasSurpriseIntro, isTrue);
      expect(activeDoc.openingStyle, OpeningRevealStyle.luxuryGiftBox);
      expect(activeDoc.openingIntroText, 'Step 1 kept intact');

      // Also verify SharedCardViewerScreen opens Direct Card directly (zero SurpriseOpeningView)
      notifier.startNewPage(
        title: 'Direct Recipient Link',
        message: 'Opened right away!',
        hasSurpriseIntro: false,
      );
      final directToken = container.read(pageEditorProvider).document.shareToken;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: SharedCardViewerScreen(token: directToken),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(SurpriseOpeningView), findsNothing);
      expect(find.text('Opened right away!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _InMemoryCreationsRepository implements CreationsRepository {
  final List<CreationDocument> saved = [];
  final StreamController<List<CreationDocument>> _controller =
      StreamController<List<CreationDocument>>.broadcast();

  @override
  Future<List<CreationDocument>> getCreations() async {
    return List<CreationDocument>.unmodifiable(saved);
  }

  @override
  Future<CreationDocument> saveCreationLocally(CreationDocument doc) async {
    final index = saved.indexWhere((c) => c.id == doc.id);
    if (index >= 0) {
      saved[index] = doc;
    } else {
      saved.insert(0, doc);
    }
    _controller.add(List<CreationDocument>.unmodifiable(saved));
    return doc;
  }

  @override
  Future<CreationDocument> syncToCloud(String id) async {
    final index = saved.indexWhere((c) => c.id == id);
    if (index < 0) {
      throw StateError('Missing creation $id');
    }
    final synced = saved[index].copyWith(
      syncStatus: SyncStatus.synced,
      cloudDocId: id,
      lastSyncedAt: DateTime.now(),
    );
    saved[index] = synced;
    _controller.add(List<CreationDocument>.unmodifiable(saved));
    return synced;
  }

  @override
  Future<void> deleteCreation(String id) async {
    saved.removeWhere((c) => c.id == id);
    _controller.add(List<CreationDocument>.unmodifiable(saved));
  }

  @override
  Stream<List<CreationDocument>> watchCreations() => _controller.stream;

  void dispose() {
    _controller.close();
  }
}

class _NoopRemoteDataSource implements CreationsRemoteDataSource {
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
