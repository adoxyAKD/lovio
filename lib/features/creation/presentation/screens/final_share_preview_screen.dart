import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../view_models/page_editor_view_model.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/page_share_sheet.dart';
import '../widgets/slide_to_share_bar.dart';
import '../widgets/surprise_style_selector.dart';

/// STEP 4: Final Preview and Sharing Page
/// Focused, modern final card preview with Slide-to-Share as the hero action
/// that opens the redesigned Sharing Bottom Sheet.
class FinalSharePreviewScreen extends ConsumerWidget {
  const FinalSharePreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lovio = context.lovioColors;
    final doc = ref.watch(pageEditorProvider.select((s) => s.document));
    final meta = OpeningStyleVisualMeta.of(doc.openingStyle);
    final screenH = MediaQuery.of(context).size.height;
    final isCompactH = screenH < 640;

    return Scaffold(
      backgroundColor: lovio.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.15),
                    radius: 0.95,
                    colors: [
                      meta.primary.withOpacity(0.12),
                      meta.secondary.withOpacity(0.05),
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
                // Minimal Header
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    isCompactH ? 4 : 8,
                    16,
                    isCompactH ? 4 : 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: lovio.surface,
                          shape: BoxShape.circle,
                          boxShadow: AppShadows.softCard,
                          border: Border.all(color: lovio.border),
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 17),
                          color: lovio.textPrimary,
                          tooltip: 'Back to Complete Preview',
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.push(AppRoutes.createPageCompletePreview);
                            }
                          },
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
                                  : 'Ready to Send',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: isCompactH ? 15 : 17,
                                fontWeight: FontWeight.w700,
                                color: lovio.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Final Preview',
                              style:
                                  AppTextStyles.labelSmall(color: lovio.accent),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Card Preview Centerpiece
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: isCompactH ? 4 : 10,
                    ),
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
                                color: meta.primary.withOpacity(0.18),
                                blurRadius: 28,
                                spreadRadius: 1,
                              ),
                            ],
                            border: Border.all(
                              color: meta.primary.withOpacity(0.32),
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
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Focused Bottom Action Dock with Slide-to-Share
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    isCompactH ? 8 : 14,
                  ),
                  child: Container(
                    padding: EdgeInsets.all(isCompactH ? 10 : 14),
                    decoration: BoxDecoration(
                      color: lovio.surface.withOpacity(0.96),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: AppShadows.floating,
                      border: Border.all(
                          color: Colors.white.withOpacity(0.65)),
                    ),
                    child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                SurpriseStyleMiniPreview(
                                  style: doc.openingStyle,
                                  size: 28,
                                  isSelected: true,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    'Includes "${doc.openingStyle.label}" reveal',
                                    style: AppTextStyles.labelSmall(
                                        color: lovio.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: isCompactH ? 8 : 10),
                            SlideToShareBar(
                              height: isCompactH ? 48 : 54,
                              label: 'Slide to Share',
                              releaseLabel: 'Release to Open Share Options ✨',
                              onSlideComplete: () {
                                HapticFeedback.heavyImpact();
                                if (context.mounted) {
                                  PageShareSheet.show(context);
                                }
                              },
                            ),
                          ],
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
