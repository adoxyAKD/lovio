import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../view_models/page_editor_view_model.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/page_save_success_dialog.dart';
import '../widgets/slide_to_share_bar.dart';

/// STEP 1: Initial Card Preview Screen
/// Displays a clean, distraction-free canonical card preview with zero sharing
/// options and strictly the three primary actions:
///   1. Back to Edit
///   2. Save to Library
///   3. Slide to Continue -> Surprise Opening Page Customization (Step 2)
class PagePreviewScreen extends ConsumerStatefulWidget {
  const PagePreviewScreen({super.key});

  @override
  ConsumerState<PagePreviewScreen> createState() => _PagePreviewScreenState();
}

class _PagePreviewScreenState extends ConsumerState<PagePreviewScreen>
    with SingleTickerProviderStateMixin {
  bool _isSavingToLibrary = false;

  late final AnimationController _entranceController;
  late final Animation<double> _cardFade;
  late final Animation<double> _cardScale;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..forward();
    _cardFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _cardScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutBack,
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _backToEdit({String? selectElementId}) {
    HapticFeedback.selectionClick();
    if (selectElementId != null) {
      ref.read(pageEditorProvider.notifier).selectElement(selectElementId);
      context.push(AppRoutes.createPageEditor);
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.push(AppRoutes.createPageEditor);
    }
  }

  Future<void> _saveToLibrary() async {
    if (_isSavingToLibrary) return;
    HapticFeedback.lightImpact();
    setState(() => _isSavingToLibrary = true);
    try {
      final ok =
          await ref.read(pageEditorProvider.notifier).saveToLibrary(ref);
      if (mounted) {
        setState(() => _isSavingToLibrary = false);
        if (ok && context.mounted) {
          PageSaveSuccessSheet.show(
            context,
            ref,
            showShareButton: false,
            onContinue: _goToSurpriseCustomization,
            continueLabel: 'Customize Surprise Experience ✨',
          );
        } else if (!ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save card to Library. Please try again.'),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSavingToLibrary = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save card to Library. Please try again.'),
          ),
        );
      }
    }
  }

  void _goToSurpriseCustomization() {
    context.push(AppRoutes.createPageCustomizeSurprise);
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final state = ref.watch(pageEditorProvider);
    final doc = state.document;
    final screenH = MediaQuery.of(context).size.height;
    final isCompactHeight = screenH < 640;

    return Scaffold(
      backgroundColor: lovio.background,
      body: Stack(
        children: [
          // Subtle futuristic ambient aura
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.15),
                    radius: 0.95,
                    colors: [
                      lovio.accent.withOpacity(0.11),
                      lovio.primary.withOpacity(0.05),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // 1. Minimal Step-1 Top Header (No clutter or sharing buttons)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    isCompactHeight ? 4 : 8,
                    16,
                    isCompactHeight ? 2 : 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: lovio.surface.withOpacity(0.92),
                          shape: BoxShape.circle,
                          boxShadow: AppShadows.softCard,
                          border: Border.all(color: lovio.border),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 17),
                          color: lovio.textPrimary,
                          tooltip: 'Back to Edit',
                          onPressed: _backToEdit,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              doc.title.isNotEmpty
                                  ? doc.title
                                  : 'Card Preview',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: isCompactHeight ? 15 : 17,
                                fontWeight: FontWeight.w700,
                                color: lovio.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Card Preview',
                              style: AppTextStyles.labelSmall(
                                  color: lovio.accent),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: lovio.surface.withOpacity(0.92),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: lovio.accent.withOpacity(0.24)),
                          boxShadow: AppShadows.softCard,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.auto_awesome_rounded,
                                size: 13, color: lovio.accent),
                            const SizedBox(width: 4),
                            Text(
                              'Step 1 / 3',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: lovio.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Clean Canonical 1:1 WYSIWYG Card Preview
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: isCompactHeight ? 4 : 10,
                    ),
                    child: FadeTransition(
                      opacity: _cardFade,
                      child: ScaleTransition(
                        scale: _cardScale,
                        child: InteractiveViewer(
                          minScale: 0.85,
                          maxScale: 3.0,
                          clipBehavior: Clip.none,
                          child: Center(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  ...AppShadows.floating,
                                  BoxShadow(
                                    color: lovio.accent.withOpacity(0.16),
                                    blurRadius: 28,
                                    spreadRadius: 1,
                                  ),
                                ],
                                border: Border.all(
                                  color: lovio.accent.withOpacity(0.28),
                                  width: 1.5,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AspectRatio(
                                aspectRatio: CardCanvasSpec.logicalWidth /
                                    CardCanvasSpec.logicalHeight,
                                child: LovioLogicalCardLayer(
                                  document: doc,
                                  includeBackground: true,
                                  onElementTap: (elem) =>
                                      _backToEdit(selectElementId: elem.id),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. Modern Glass Action Sheet Dock with Strictly Three Actions:
                //    Back to Edit, Save to Library, Slide to Continue
                FadeTransition(
                  opacity: _cardFade,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      0,
                      16,
                      isCompactHeight ? 8 : 14,
                    ),
                    child: Container(
                      padding: EdgeInsets.all(isCompactHeight ? 10 : 12),
                      decoration: BoxDecoration(
                        color: lovio.surface.withOpacity(0.96),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: AppShadows.floating,
                        border: Border.all(
                          color: lovio.accent.withOpacity(0.16),
                          width: 1.2,
                        ),
                      ),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                // Action 1: Back to Edit
                                Expanded(
                                  flex: 2,
                                  child: AnimatedPressable(
                                    onPressed: () => _backToEdit(),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: isCompactHeight ? 10 : 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: lovio.background,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: lovio.border),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.brush_rounded,
                                                size: 16, color: lovio.accent),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Back to Edit',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: lovio.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 10),

                                // Action 2: Save to Library
                                Expanded(
                                  flex: 2,
                                  child: AnimatedPressable(
                                    onPressed: _isSavingToLibrary
                                        ? null
                                        : _saveToLibrary,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: isCompactHeight ? 10 : 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: lovio.accent.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: lovio.accent.withOpacity(0.38),
                                        ),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (_isSavingToLibrary) ...[
                                              SizedBox(
                                                width: 15,
                                                height: 15,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: lovio.accent,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Saving...',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: lovio.accent,
                                                ),
                                              ),
                                            ] else ...[
                                              Icon(
                                                Icons.bookmark_add_rounded,
                                                size: 17,
                                                color: lovio.accent,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'Save to Library',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: lovio.accent,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: isCompactHeight ? 8 : 10),

                            // Action 3: Slide to Continue -> Surprise Customization
                            SlideToShareBar(
                              height: isCompactHeight ? 48 : 52,
                              label: 'Slide to Continue',
                              releaseLabel: 'Release to Customize Surprise ✨',
                              thumbIcon: Icons.arrow_forward_rounded,
                              onSlideComplete: () {
                                if (mounted) {
                                  _goToSurpriseCustomization();
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
      ),
    );
  }
}
