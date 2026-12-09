import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';

/// Shared visual palette + animated mini scene metadata for each [OpeningRevealStyle].
class OpeningStyleVisualMeta {
  final Color primary;
  final Color secondary;
  final String badgeTag;

  const OpeningStyleVisualMeta({
    required this.primary,
    required this.secondary,
    required this.badgeTag,
  });

  static OpeningStyleVisualMeta of(OpeningRevealStyle style) {
    return switch (style) {
      OpeningRevealStyle.classicEnvelope => const OpeningStyleVisualMeta(
          primary: Color(0xFFB45309),
          secondary: Color(0xFFFDE68A),
          badgeTag: 'Wax Seal',
        ),
      OpeningRevealStyle.romanticPinkEnvelope => const OpeningStyleVisualMeta(
          primary: Color(0xFFFF4B8B),
          secondary: Color(0xFFA855F7),
          badgeTag: 'Popular',
        ),
      OpeningRevealStyle.luxuryGiftBox => const OpeningStyleVisualMeta(
          primary: Color(0xFF9333EA),
          secondary: Color(0xFFF59E0B),
          badgeTag: 'Luxury',
        ),
      OpeningRevealStyle.floralSurprise => const OpeningStyleVisualMeta(
          primary: Color(0xFFEC4899),
          secondary: Color(0xFF10B981),
          badgeTag: 'Bloom',
        ),
      OpeningRevealStyle.elegantLetter => const OpeningStyleVisualMeta(
          primary: Color(0xFF92400E),
          secondary: Color(0xFFFBBF24),
          badgeTag: 'Royal',
        ),
      OpeningRevealStyle.minimalCard => const OpeningStyleVisualMeta(
          primary: Color(0xFF0284C7),
          secondary: Color(0xFF6366F1),
          badgeTag: '3D Fold',
        ),
      OpeningRevealStyle.midnightStarlight => const OpeningStyleVisualMeta(
          primary: Color(0xFF1E3A8A),
          secondary: Color(0xFF38BDF8),
          badgeTag: 'Cosmic',
        ),
      OpeningRevealStyle.confettiCelebration => const OpeningStyleVisualMeta(
          primary: Color(0xFFEF4444),
          secondary: Color(0xFFF59E0B),
          badgeTag: 'Party',
        ),
      OpeningRevealStyle.secretHeartLock => const OpeningStyleVisualMeta(
          primary: Color(0xFFE11D48),
          secondary: Color(0xFFFBBF24),
          badgeTag: 'Secret',
        ),
      OpeningRevealStyle.crystalGemMagic => const OpeningStyleVisualMeta(
          primary: Color(0xFF06B6D4),
          secondary: Color(0xFFA855F7),
          badgeTag: 'Prism',
        ),
      OpeningRevealStyle.cupidArrow => const OpeningStyleVisualMeta(
          primary: Color(0xFFF43F5E),
          secondary: Color(0xFFFB7185),
          badgeTag: 'Love',
        ),
      OpeningRevealStyle.polaroidMemoryString => const OpeningStyleVisualMeta(
          primary: Color(0xFFD97706),
          secondary: Color(0xFFFB923C),
          badgeTag: 'Memories',
        ),
      OpeningRevealStyle.floatingHeartReveal => const OpeningStyleVisualMeta(
          primary: Color(0xFFE11D48),
          secondary: Color(0xFFFF4B8B),
          badgeTag: '3D Heart',
        ),
      OpeningRevealStyle.velvetCurtainReveal => const OpeningStyleVisualMeta(
          primary: Color(0xFF991B1B),
          secondary: Color(0xFFFBBF24),
          badgeTag: 'Cinema',
        ),
      OpeningRevealStyle.silkRibbonWrap => const OpeningStyleVisualMeta(
          primary: Color(0xFFDB2777),
          secondary: Color(0xFFF472B6),
          badgeTag: 'Silk Bow',
        ),
      OpeningRevealStyle.magicalSparklePortal => const OpeningStyleVisualMeta(
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF38BDF8),
          badgeTag: 'Portal',
        ),
      OpeningRevealStyle.birthdayCakeReveal => const OpeningStyleVisualMeta(
          primary: Color(0xFFF59E0B),
          secondary: Color(0xFFEC4899),
          badgeTag: 'Birthday',
        ),
      OpeningRevealStyle.flowerBouquetBloom => const OpeningStyleVisualMeta(
          primary: Color(0xFFE11D48),
          secondary: Color(0xFF10B981),
          badgeTag: 'Bouquet',
        ),
      OpeningRevealStyle.floatingBalloons => const OpeningStyleVisualMeta(
          primary: Color(0xFF3B82F6),
          secondary: Color(0xFFF43F5E),
          badgeTag: 'Balloons',
        ),
    };
  }
}

/// Live animated miniature stage preview for an [OpeningRevealStyle].
class SurpriseStyleMiniPreview extends StatefulWidget {
  final OpeningRevealStyle style;
  final double size;
  final bool isSelected;

  const SurpriseStyleMiniPreview({
    super.key,
    required this.style,
    this.size = 46,
    this.isSelected = false,
  });

  @override
  State<SurpriseStyleMiniPreview> createState() =>
      _SurpriseStyleMiniPreviewState();
}

class _SurpriseStyleMiniPreviewState extends State<SurpriseStyleMiniPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meta = OpeningStyleVisualMeta.of(widget.style);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        final floatY = (t - 0.5) * (widget.isSelected ? 5.0 : 3.0);
        final scale = widget.isSelected ? (1.0 + t * 0.08) : (0.96 + t * 0.05);
        final shimmerAngle = _controller.value * math.pi * 0.14 - 0.07;

        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.size * 0.32),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                meta.primary,
                meta.secondary,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: meta.primary.withOpacity(widget.isSelected ? 0.48 : 0.24),
                blurRadius: widget.isSelected ? 16 : 8,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(
              color: Colors.white.withOpacity(widget.isSelected ? 0.65 : 0.25),
              width: widget.isSelected ? 1.5 : 0.8,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Luminous orbital sheen ring inside mini tile
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.18 + t * 0.22),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4 + t * 4,
                right: 5,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.6 + t * 0.35),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, floatY),
                child: Transform.rotate(
                  angle: shimmerAngle,
                  child: Transform.scale(
                    scale: scale,
                    child: Icon(
                      _iconForStyle(widget.style),
                      color: Colors.white,
                      size: widget.size * 0.48,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _iconForStyle(OpeningRevealStyle style) {
    return switch (style) {
      OpeningRevealStyle.classicEnvelope => Icons.mail_rounded,
      OpeningRevealStyle.romanticPinkEnvelope => Icons.mark_email_unread_rounded,
      OpeningRevealStyle.luxuryGiftBox => Icons.card_giftcard_rounded,
      OpeningRevealStyle.floralSurprise => Icons.local_florist_rounded,
      OpeningRevealStyle.elegantLetter => Icons.history_edu_rounded,
      OpeningRevealStyle.minimalCard => Icons.view_in_ar_rounded,
      OpeningRevealStyle.midnightStarlight => Icons.nights_stay_rounded,
      OpeningRevealStyle.confettiCelebration => Icons.celebration_rounded,
      OpeningRevealStyle.secretHeartLock => Icons.lock_rounded,
      OpeningRevealStyle.crystalGemMagic => Icons.diamond_rounded,
      OpeningRevealStyle.cupidArrow => Icons.favorite_rounded,
      OpeningRevealStyle.polaroidMemoryString => Icons.photo_camera_rounded,
      OpeningRevealStyle.floatingHeartReveal => Icons.favorite_border_rounded,
      OpeningRevealStyle.velvetCurtainReveal => Icons.theater_comedy_rounded,
      OpeningRevealStyle.silkRibbonWrap => Icons.redeem_rounded,
      OpeningRevealStyle.magicalSparklePortal => Icons.auto_fix_high_rounded,
      OpeningRevealStyle.birthdayCakeReveal => Icons.cake_rounded,
      OpeningRevealStyle.flowerBouquetBloom => Icons.spa_rounded,
      OpeningRevealStyle.floatingBalloons => Icons.bubble_chart_rounded,
    };
  }
}

/// Interactive Glassmorphic Studio Sheet for exploring, previewing & selecting
/// any of Lovio's Surprise Opening Styles.
class SurpriseStyleSheet extends ConsumerWidget {
  final VoidCallback? onTryOpening;

  const SurpriseStyleSheet({
    super.key,
    this.onTryOpening,
  });

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onTryOpening,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SurpriseStyleSheet(onTryOpening: onTryOpening),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lovio = context.lovioColors;
    final selectedStyle =
        ref.watch(pageEditorProvider.select((s) => s.document.openingStyle));
    final screenH = MediaQuery.of(context).size.height;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: math.min(screenH * 0.76, 620),
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.of(context).padding.bottom + 16,
          ),
          decoration: BoxDecoration(
            color: lovio.surface.withOpacity(0.95),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(color: Colors.white.withOpacity(0.4)),
            boxShadow: AppShadows.floating,
          ),
          child: Column(
            children: [
              // Drag Handle
              Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: lovio.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 14),

              // Header
              Row(
                children: [
                  SurpriseStyleMiniPreview(
                    style: selectedStyle,
                    size: 42,
                    isSelected: true,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Surprise Opening Styles',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: lovio.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Active: ${selectedStyle.label}',
                          style: AppTextStyles.labelSmall(color: lovio.accent),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (onTryOpening != null)
                    AnimatedPressable(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onTryOpening!();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: lovio.primaryGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: lovio.glow,
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded,
                                color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'Try Reveal',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Responsive Grid / List of All 16 Working Styles
              Expanded(
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: OpeningRevealStyle.values.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount:
                        MediaQuery.of(context).size.width < 360 ? 1 : 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio:
                        MediaQuery.of(context).size.width < 360 ? 3.5 : 1.72,
                  ),
                  itemBuilder: (context, index) {
                    final style = OpeningRevealStyle.values[index];
                    final isSelected = style == selectedStyle;
                    final meta = OpeningStyleVisualMeta.of(style);

                    return AnimatedPressable(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(pageEditorProvider.notifier)
                            .setOpeningStyle(style);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? meta.primary.withOpacity(0.1)
                              : lovio.background,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected ? meta.primary : lovio.border,
                            width: isSelected ? 1.8 : 1.0,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: meta.primary.withOpacity(0.22),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : AppShadows.softCard,
                        ),
                        child: Row(
                          children: [
                            SurpriseStyleMiniPreview(
                              style: style,
                              size: 44,
                              isSelected: isSelected,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          style.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: isSelected
                                                ? meta.primary
                                                : lovio.textPrimary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 15,
                                          color: meta.primary,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    style.description,
                                    style: TextStyle(
                                      fontSize: 10,
                                      height: 1.25,
                                      color: lovio.textSecondary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
