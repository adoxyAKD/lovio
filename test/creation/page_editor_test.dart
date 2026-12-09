import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lovio/app/theme/app_theme.dart';
import 'package:lovio/app/theme/theme_palette.dart';
import 'package:lovio/features/creation/domain/entities/page_document.dart';
import 'package:lovio/features/creation/presentation/screens/page_editor_screen.dart';
import 'package:lovio/features/creation/presentation/screens/page_preview_screen.dart';
import 'package:lovio/features/creation/presentation/view_models/page_editor_view_model.dart';
import 'package:lovio/features/creation/presentation/widgets/background_customization_sheet.dart';
import 'package:lovio/features/creation/presentation/widgets/lovio_card_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PageEditorViewModel - Resizing, Rotation & Alignment Tests', () {
    late ProviderContainer container;
    late PageEditorNotifier notifier;

    setUp(() {
      container = ProviderContainer();
      notifier = container.read(pageEditorProvider.notifier);
      notifier.startNewPage(
        title: 'Anniversary Love',
        message: 'Forever and always in my heart',
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('Initial page contains message text element', () {
      final state = container.read(pageEditorProvider);
      expect(state.document.elements.length, 1);
      final textElem = state.document.elements.first;
      expect(textElem.type, PageElementType.text);
      expect(textElem.text, 'Forever and always in my heart');
      expect(textElem.scale, 1.0);
      expect(textElem.rotation, 0.0);
    });

    test('updateElementScaleLive scales smoothly within bounds [0.25, 4.0]', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;

      // Scale up to 2.5x
      notifier.updateElementScaleLive(elemId, 2.5);
      var current = container.read(pageEditorProvider).document.elements.first;
      expect(current.scale, 2.5);

      // Clamp upper bound
      notifier.updateElementScaleLive(elemId, 5.0);
      current = container.read(pageEditorProvider).document.elements.first;
      expect(current.scale, 4.0);

      // Clamp lower bound
      notifier.updateElementScaleLive(elemId, 0.1);
      current = container.read(pageEditorProvider).document.elements.first;
      expect(current.scale, 0.25);
    });

    test('updateElementRotationLive updates rotation angle smoothly', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;

      notifier.updateElementRotationLive(elemId, math.pi / 2);
      final current =
          container.read(pageEditorProvider).document.elements.first;
      expect(current.rotation, closeTo(math.pi / 2, 0.001));
    });

    test('rotateElementStep increments rotation by degrees', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;

      notifier.rotateElementStep(elemId, 45);
      var current = container.read(pageEditorProvider).document.elements.first;
      expect(current.rotation, closeTo(math.pi / 4, 0.001));

      notifier.rotateElementStep(elemId, 45);
      current = container.read(pageEditorProvider).document.elements.first;
      expect(current.rotation, closeTo(math.pi / 2, 0.001));
    });

    test('nudgeElement moves element by precise delta pixels', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;
      final startX = state.document.elements.first.x;
      final startY = state.document.elements.first.y;

      notifier.nudgeElement(elemId, 5.0, -10.0);
      final current =
          container.read(pageEditorProvider).document.elements.first;
      expect(current.x, closeTo(startX + 5.0, 0.001));
      expect(current.y, closeTo(startY - 10.0, 0.001));
    });

    test('alignElementCenterHorizontal centers element on canvas width', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;
      const canvasWidth = 360.0;
      const elementWidth = 200.0;

      notifier.alignElementCenterHorizontal(elemId, canvasWidth, elementWidth);
      final current =
          container.read(pageEditorProvider).document.elements.first;
      // targetX = (360 - 200) / 2 = 80
      expect(current.x, 80.0);
    });

    test('alignElementCenterVertical centers element on canvas height', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;
      const canvasHeight = 600.0;
      const elementHeight = 100.0;

      notifier.alignElementCenterVertical(elemId, canvasHeight, elementHeight);
      final current =
          container.read(pageEditorProvider).document.elements.first;
      // targetY = (600 - 100) / 2 = 250
      expect(current.y, 250.0);
    });

    test('setElementExactPosition snaps position during magnetic alignment', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;

      notifier.setElementExactPosition(elemId, 180.0, 320.0);
      final current =
          container.read(pageEditorProvider).document.elements.first;
      expect(current.x, 180.0);
      expect(current.y, 320.0);
    });

    test('duplicateElement creates independent copy with offset', () {
      final state = container.read(pageEditorProvider);
      final elemId = state.document.elements.first.id;

      notifier.duplicateElement(elemId);
      final elements = container.read(pageEditorProvider).document.elements;
      expect(elements.length, 2);
      expect(elements[1].text, elements[0].text);
      expect(elements[1].x, elements[0].x + 20);
      expect(elements[1].y, elements[0].y + 20);
    });

    test('commitElementTransform snapshots pre-gesture state for Undo/Redo and ignores no-ops', () {
      final initial = container.read(pageEditorProvider).document.elements.first;

      // No-op commit should not pollute undo stack
      notifier.commitElementTransform(
        initial.id,
        x: initial.x,
        y: initial.y,
        scale: initial.scale,
        rotation: initial.rotation,
      );
      expect(container.read(pageEditorProvider).canUndo, isFalse);

      // Actual transform commit should push pre-gesture state and mutate
      notifier.commitElementTransform(
        initial.id,
        x: 110.0,
        y: 220.0,
        scale: 1.5,
        rotation: math.pi / 4,
      );
      var state = container.read(pageEditorProvider);
      expect(state.canUndo, isTrue);
      expect(state.document.elements.first.x, 110.0);
      expect(state.document.elements.first.y, 220.0);
      expect(state.document.elements.first.scale, 1.5);
      expect(state.document.elements.first.rotation, closeTo(math.pi / 4, 0.001));

      // Undo restores exact pre-gesture coordinates
      notifier.undo();
      state = container.read(pageEditorProvider);
      expect(state.document.elements.first.x, initial.x);
      expect(state.document.elements.first.y, initial.y);
      expect(state.document.elements.first.scale, initial.scale);
      expect(state.document.elements.first.rotation, initial.rotation);

      // Redo reapplies transform
      notifier.redo();
      state = container.read(pageEditorProvider);
      expect(state.document.elements.first.x, 110.0);
      expect(state.document.elements.first.y, 220.0);
    });

    test('CardCanvasSpec logical size and measurements stay device-independent', () {
      const bg = PageBackgroundConfig();
      const sticker = PageElementModel(
        id: 's1',
        type: PageElementType.sticker,
        x: 100,
        y: 120,
        stickerSymbol: '💖',
      );
      const photo = PageElementModel(
        id: 'p1',
        type: PageElementType.photo,
        x: 90,
        y: 160,
        width: 180,
        height: 120,
      );

      final stickerSize = CardCanvasSpec.measureLogicalElementSize(sticker, bg);
      final photoSize = CardCanvasSpec.measureLogicalElementSize(photo, bg);

      expect(stickerSize.width, greaterThanOrEqualTo(CardCanvasSpec.stickerBaseSize));
      expect(photoSize, const Size(180, 120));
      expect(CardCanvasSpec.logicalWidth, 360.0);
      expect(CardCanvasSpec.logicalHeight, 560.0);
    });
  });

  group('PageEditorScreen & Preview Responsive Layout Tests', () {
    for (final viewport in const [
      Size(320, 568), // Small phone
      Size(390, 844), // Standard phone
      Size(800, 1280), // Tablet portrait
      Size(844, 390), // Phone landscape
    ]) {
      testWidgets(
          'renders cleanly and preserves logical coordinates at ${viewport.width.toInt()}x${viewport.height.toInt()}',
          (WidgetTester tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final container = ProviderContainer();
        addTearDown(container.dispose);
        final notifier = container.read(pageEditorProvider.notifier);
        notifier.startNewPage(
          title: 'Forever',
          message: 'Always beside you',
        );
        final initialX =
            container.read(pageEditorProvider).document.elements.first.x;
        final initialY =
            container.read(pageEditorProvider).document.elements.first.y;

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.buildLightTheme(
                  AppThemePresets.defaultIndigoGradient),
              home: const PageEditorScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(tester.takeException(), isNull);
        expect(find.text('Forever'), findsOneWidget);
        expect(find.text('Always beside you'), findsOneWidget);

        // Element coordinates must remain strictly invariant across screen sizes
        final afterElem =
            container.read(pageEditorProvider).document.elements.first;
        expect(afterElem.x, initialX);
        expect(afterElem.y, initialY);
      });
    }

    testWidgets(
        'selecting element shows Done, Center H/V tools, and centers cleanly in 360x560 space',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(pageEditorProvider.notifier);
      notifier.startNewPage(
        title: 'My Note',
        message: 'Short Love Note',
      );
      final elemId =
          container.read(pageEditorProvider).document.elements.first.id;
      notifier.setElementExactPosition(elemId, 10, 10);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme:
                AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: const PageEditorScreen(),
          ),
        ),
      );
      await tester.pump();

      // Tap element to select it
      await tester.tap(find.text('Short Love Note'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Center H'), findsOneWidget);
      expect(find.text('Center V'), findsOneWidget);

      // Center horizontally relative to 360 logical width (not 412 screen width)
      await tester.tap(find.text('Center H'));
      await tester.pump();
      final centered =
          container.read(pageEditorProvider).document.elements.first;
      final size = CardCanvasSpec.measureLogicalElementSize(
        centered,
        container.read(pageEditorProvider).document.background,
      );
      expect(centered.x, closeTo((360.0 - size.width) / 2, 0.5));

      // Tapping Done deselects element cleanly
      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(container.read(pageEditorProvider).selectedElementId, isNull);
    });

    testWidgets('PagePreviewScreen renders shared LovioLogicalCardLayer cleanly',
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
            title: 'Preview Title',
            message: 'Exact WYSIWYG preview message',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme:
                AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: const PagePreviewScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      expect(find.byType(LovioLogicalCardLayer), findsOneWidget);
      expect(find.text('Exact WYSIWYG preview message'), findsOneWidget);
    });
  });

  group('Advanced Background Customization Tests', () {
    test('PageBackgroundConfig serializes & restores image, opacity, blur, zoom, and crop', () {
      const config = PageBackgroundConfig(
        type: PageBackgroundType.solid,
        solidColor: 0xFF1E293B,
        animationEffect: BackgroundAnimationEffect.starryNight,
        imagePath: 'data:image/png;base64,AAAA',
        imageOpacity: 0.72,
        blurSigma: 12.5,
        imageScale: 1.85,
        imageOffsetX: -0.35,
        imageOffsetY: 0.42,
        imageFit: 'contain',
      );

      final restored = PageBackgroundConfig.fromJson(config.toJson());
      expect(restored.type, PageBackgroundType.solid);
      expect(restored.solidColor, 0xFF1E293B);
      expect(restored.animationEffect, BackgroundAnimationEffect.starryNight);
      expect(restored.imagePath, 'data:image/png;base64,AAAA');
      expect(restored.imageOpacity, closeTo(0.72, 0.001));
      expect(restored.blurSigma, closeTo(12.5, 0.001));
      expect(restored.imageScale, closeTo(1.85, 0.001));
      expect(restored.imageOffsetX, closeTo(-0.35, 0.001));
      expect(restored.imageOffsetY, closeTo(0.42, 0.001));
      expect(restored.imageFit, 'contain');

      // Legacy JSON without new fields safely defaults
      final legacy = PageBackgroundConfig.fromJson({
        'type': 'gradient',
        'gradientColors': [0xFFF6B8C8, 0xFFEC8FA8],
        'animationEffect': 'floatingPetals',
      });
      expect(legacy.imagePath, isNull);
      expect(legacy.imageOpacity, 1.0);
      expect(legacy.blurSigma, 0.0);
      expect(legacy.imageScale, 1.0);
      expect(legacy.imageFit, 'cover');
    });

    test('Background edits and resets preserve all foreground elements independently', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(pageEditorProvider.notifier);

      notifier.startNewPage(title: 'Holiday', message: 'Foreground stays sharp');
      notifier.addSticker('💖');
      final elementsBefore = container.read(pageEditorProvider).document.elements;
      expect(elementsBefore.length, 2);

      // Apply gallery image + blur + opacity + zoom
      notifier.setBackground(
        container.read(pageEditorProvider).document.background.copyWith(
              imagePath: 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
              imageOpacity: 0.65,
              blurSigma: 14.0,
              imageScale: 2.0,
              imageOffsetX: 0.25,
              imageOffsetY: -0.25,
            ),
      );
      expect(container.read(pageEditorProvider).document.elements, elementsBefore);
      expect(container.read(pageEditorProvider).document.background.blurSigma, 14.0);

      // Remove image preserves foreground elements
      notifier.removeBackgroundImage();
      expect(container.read(pageEditorProvider).document.background.imagePath, isNull);
      expect(container.read(pageEditorProvider).document.elements, elementsBefore);

      // Reset background restores default gradient without touching foreground elements
      notifier.resetBackground();
      final bgAfterReset = container.read(pageEditorProvider).document.background;
      expect(bgAfterReset.blurSigma, 0.0);
      expect(bgAfterReset.imageOpacity, 1.0);
      expect(container.read(pageEditorProvider).document.elements, elementsBefore);
    });

    testWidgets('BackgroundCustomizationSheet opens from Background tab and updates blur & colors live',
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
      notifier.startNewPage(title: 'Card', message: 'Sharp foreground');
      // Use a valid 1x1 PNG data URI for live preview rendering
      notifier.setBackground(
        container.read(pageEditorProvider).document.background.copyWith(
              imagePath:
                  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
            ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme:
                AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: const PageEditorScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Blur & Crop •'), findsOneWidget);
      await tester.tap(find.text('Blur & Crop •'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(BackgroundCustomizationSheet), findsOneWidget);
      expect(find.text('Card Background'), findsOneWidget);
      expect(find.text('Photo & Crop'), findsOneWidget);
      expect(find.text('Blur & FX'), findsOneWidget);
      expect(find.text('Colors'), findsOneWidget);
      expect(find.text('Photo Opacity'), findsOneWidget);
      expect(find.text('Portrait Depth Blur'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Full-Screen Alignment Studio expands canvas, aligns elements & returns cleanly',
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
      notifier.startNewPage(title: 'Cosmic Card', message: 'Forever Yours');
      notifier.addSticker('💖');
      notifier.selectElement(null);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme:
                AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: const PageEditorScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify upgraded Background / Live Animation / Effects sections are visible in editor dock
      expect(find.text('Romantic & Cosmic Backdrops'), findsOneWidget);
      expect(find.text('Live Animation'), findsOneWidget);
      expect(find.text('Effects & Ambient Lighting'), findsOneWidget);

      // Enter Full-Screen Alignment Studio
      expect(find.text('Align'), findsOneWidget);
      await tester.tap(find.text('Align'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(find.text('Alignment Studio'), findsOneWidget);
      expect(find.text('Guides'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Center All Items'), findsOneWidget);
      expect(find.text('Tidy Stack'), findsOneWidget);

      // Run Tidy Stack & Center All Items
      await tester.tap(find.text('Center All Items'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.text('Tidy Stack'));
      await tester.pump(const Duration(milliseconds: 120));

      // Exit Full-Screen Alignment Studio back to normal editing layout
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(find.text('Alignment Studio'), findsNothing);
      expect(find.text('Align'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('PageBackgroundConfig preserves animationSpeed serialization', () {
      const cfg = PageBackgroundConfig(animationSpeed: 1.5);
      final roundTrip = PageBackgroundConfig.fromJson(cfg.toJson());
      expect(roundTrip.animationSpeed, 1.5);

      final legacy = PageBackgroundConfig.fromJson(const {});
      expect(legacy.animationSpeed, 1.0);
    });

    testWidgets(
        'Side panels (Opening, Layers, Save, Align, Tidy, BG FX) & 40% expandable bottom sheet resize card dynamically',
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
            title: 'Dynamic Workspace',
            message: 'Side rails and sheet resize cleanly.',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme:
                AppTheme.buildLightTheme(AppThemePresets.defaultIndigoGradient),
            home: const PageEditorScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // Top bar no longer carries Intro; Left & Right side rails provide logical actions
      expect(find.text('Intro'), findsNothing);
      expect(find.text('Opening'), findsOneWidget);
      expect(find.text('Layers'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Align'), findsOneWidget);
      expect(find.text('Tidy'), findsOneWidget);
      expect(find.text('BG FX'), findsOneWidget);

      // Bottom 4 core creative tabs
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Background'), findsOneWidget);
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('Stickers'), findsOneWidget);

      // Initial preview card size and bottom dock height at 40% split (~60% preview)
      final Size cardInitial =
          tester.getSize(find.byKey(const ValueKey('editor-card-stage-box')));
      final Size dockInitial =
          tester.getSize(find.byKey(const ValueKey('editor-bottom-dock')));
      // Body below top header (~50px) is ~794px -> 40% dock is ~317px
      expect(dockInitial.height / 794.0, closeTo(0.40, 0.04));

      // Expand sheet via Expand pill -> bottom dock grows & card preview smoothly shrinks
      expect(find.text('Expand'), findsOneWidget);
      await tester.tap(find.text('Expand'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));
      final Size cardExpanded =
          tester.getSize(find.byKey(const ValueKey('editor-card-stage-box')));
      final Size dockExpanded =
          tester.getSize(find.byKey(const ValueKey('editor-bottom-dock')));
      expect(dockExpanded.height, greaterThan(dockInitial.height * 1.45));
      expect(cardExpanded.height, lessThan(cardInitial.height));
      expect(find.text('Compact'), findsOneWidget);

      // Collapse sheet -> card preview expands well above initial 60% size
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));
      final Size cardCollapsed =
          tester.getSize(find.byKey(const ValueKey('editor-card-stage-box')));
      expect(cardCollapsed.height, greaterThan(cardInitial.height));

      // Switch to Text, Photos, Stickers, and Left-rail Layers cleanly
      await tester.tap(find.text('Text'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.text('Text & Typography'), findsOneWidget);

      await tester.tap(find.text('Photos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.text('Photos & Frames'), findsOneWidget);

      await tester.tap(find.text('Stickers'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.text('Stickers & Decorations'), findsOneWidget);

      await tester.tap(find.text('Layers'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.text('Canvas Layers (1)'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
