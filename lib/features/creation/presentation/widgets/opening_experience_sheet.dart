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
import 'lovio_card_canvas.dart';
import 'surprise_style_selector.dart';

/// Studio sheet for customizing the recipient's full-screen Opening Screen:
/// Occasion suggestions, personalized intro message, font, color, alignment,
/// reveal style, and live zero-spoiler preview.
class OpeningExperienceSheet extends ConsumerStatefulWidget {
  final VoidCallback? onTryOpening;

  const OpeningExperienceSheet({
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
      builder: (_) => OpeningExperienceSheet(onTryOpening: onTryOpening),
    );
  }

  @override
  ConsumerState<OpeningExperienceSheet> createState() =>
      _OpeningExperienceSheetState();
}

class _OpeningExperienceSheetState
    extends ConsumerState<OpeningExperienceSheet> {
  static const List<String> _fonts = [
    'Playfair Display',
    'Great Vibes',
    'Dancing Script',
    'Poppins',
    'Cormorant Garamond',
    'Montserrat',
    'Lora',
  ];

  static const List<int> _colors = [
    0xFFFFFFFF,
    0xFFFFD1DC,
    0xFFFDE68A,
    0xFFBAE6FD,
    0xFFC4B5FD,
    0xFFFF9EBB,
  ];

  late final TextEditingController _introController;

  @override
  void initState() {
    super.initState();
    final doc = ref.read(pageEditorProvider).document;
    _introController = TextEditingController(text: doc.openingIntroText);
  }

  @override
  void dispose() {
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final doc = ref.watch(pageEditorProvider.select((s) => s.document));
    final notifier = ref.read(pageEditorProvider.notifier);
    final meta = OpeningStyleVisualMeta.of(doc.openingStyle);
    final screenH = MediaQuery.of(context).size.height;

    final previewText = doc.openingIntroText.trim().isNotEmpty
        ? doc.openingIntroText.trim()
        : doc.occasion.defaultIntroText;
    final align = CardCanvasSpec.resolveTextAlign(doc.openingTextAlign);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: screenH * 0.84,
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            decoration: BoxDecoration(
              color: lovio.surface.withOpacity(0.96),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(color: Colors.white.withOpacity(0.45)),
              boxShadow: AppShadows.floating,
            ),
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: lovio.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 12),

                // Header
                Row(
                  children: [
                    SurpriseStyleMiniPreview(
                      style: doc.openingStyle,
                      size: 40,
                      isSelected: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Starting Surprise Screen',
                            style: GoogleFonts.playfairDisplay(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: lovio.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Shown full-screen before revealing the card',
                            style: AppTextStyles.labelSmall(
                                color: lovio.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (widget.onTryOpening != null)
                      AnimatedPressable(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onTryOpening!();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 11, vertical: 7),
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
                              SizedBox(width: 3),
                              Text(
                                'Test',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Live Zero-Spoiler Starting Screen Preview
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                const Color(0xFF0E0714),
                                meta.primary.withOpacity(0.42),
                                const Color(0xFF0A0C16),
                              ],
                            ),
                            border: Border.all(
                              color: meta.primary.withOpacity(0.45),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: meta.primary.withOpacity(0.22),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${doc.occasion.emoji} ${doc.occasion.label}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: Text(
                                  previewText,
                                  textAlign: align,
                                  style: CardCanvasSpec.resolveGoogleFontStyle(
                                          doc.openingFontFamily)
                                      .copyWith(
                                    fontSize: 15,
                                    height: 1.4,
                                    color: Color(doc.openingTextColor),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SurpriseStyleMiniPreview(
                                    style: doc.openingStyle,
                                    size: 40,
                                    isSelected: true,
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [meta.primary, meta.secondary],
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Text(
                                        '${doc.openingStyle.emoji} ${doc.occasion.defaultRevealButtonText}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Occasion Selector
                        Text(
                          'Occasion',
                          style: AppTextStyles.labelMedium(
                              color: lovio.textPrimary),
                        ),
                        const SizedBox(height: 7),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: CardOccasion.values.map((occ) {
                              final selected = occ == doc.occasion;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: AnimatedPressable(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    notifier.setOccasion(occ);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? lovio.accent.withOpacity(0.14)
                                          : lovio.background,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? lovio.accent
                                            : lovio.border,
                                        width: selected ? 1.6 : 1.0,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(occ.emoji,
                                            style:
                                                const TextStyle(fontSize: 15)),
                                        const SizedBox(width: 5),
                                        Text(
                                          occ.label,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: selected
                                                ? lovio.accent
                                                : lovio.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Suggested Animations for Chosen Occasion (Non-forcing)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Suggested for ${doc.occasion.label}',
                                style: AppTextStyles.labelMedium(
                                    color: lovio.textPrimary),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.of(context).pop();
                                SurpriseStyleSheet.show(
                                  context,
                                  onTryOpening: widget.onTryOpening,
                                );
                              },
                              child: Text(
                                'All ${OpeningRevealStyle.values.length} styles ➔',
                                style: AppTextStyles.labelSmall(
                                    color: lovio.accent),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children:
                                doc.occasion.suggestedStyles.map((style) {
                              final selected = style == doc.openingStyle;
                              final sMeta = OpeningStyleVisualMeta.of(style);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: AnimatedPressable(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    notifier.setOpeningStyle(style);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? sMeta.primary.withOpacity(0.14)
                                          : lovio.background,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? sMeta.primary
                                            : lovio.border,
                                        width: selected ? 1.6 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(style.emoji,
                                            style:
                                                const TextStyle(fontSize: 16)),
                                        const SizedBox(width: 6),
                                        Text(
                                          style.label,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: selected
                                                ? sMeta.primary
                                                : lovio.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Personalized Opening Intro Message
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Opening Greeting Message',
                                style: AppTextStyles.labelMedium(
                                    color: lovio.textPrimary),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                final line = doc.occasion.defaultIntroText;
                                _introController.text = line;
                                notifier.setOpeningScreenConfig(
                                    introText: line);
                              },
                              child: Text(
                                'Use sample ✨',
                                style: AppTextStyles.labelSmall(
                                    color: lovio.accent),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _introController,
                          maxLength: 180,
                          maxLines: 2,
                          style: TextStyle(
                              fontSize: 13.5, color: lovio.textPrimary),
                          decoration: InputDecoration(
                            hintText: doc.occasion.defaultIntroText,
                            hintStyle: TextStyle(
                                fontSize: 12.5,
                                color: lovio.textSecondary.withOpacity(0.6)),
                            filled: true,
                            fillColor: lovio.background,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: lovio.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: lovio.border),
                            ),
                            suffixIcon: _introController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded,
                                        size: 18),
                                    onPressed: () {
                                      _introController.clear();
                                      notifier.setOpeningScreenConfig(
                                          introText: '');
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (val) {
                            notifier.setOpeningScreenConfig(
                              introText: val,
                              pushHistory: false,
                            );
                            setState(() {});
                          },
                        ),

                        const SizedBox(height: 6),

                        // Font Family Selector
                        Text(
                          'Intro Text Font',
                          style: AppTextStyles.labelMedium(
                              color: lovio.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: _fonts.map((font) {
                              final selected = doc.openingFontFamily == font;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: AnimatedPressable(
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    notifier.setOpeningScreenConfig(
                                        fontFamily: font);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? lovio.accent.withOpacity(0.14)
                                          : lovio.background,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: selected
                                            ? lovio.accent
                                            : lovio.border,
                                      ),
                                    ),
                                    child: Text(
                                      font,
                                      style: CardCanvasSpec
                                              .resolveGoogleFontStyle(font)
                                          .copyWith(
                                        fontSize: 13,
                                        color: selected
                                            ? lovio.accent
                                            : lovio.textPrimary,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Text Color + Alignment Row
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: _colors.map((colorVal) {
                                  final selected =
                                      doc.openingTextColor == colorVal;
                                  return GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      notifier.setOpeningScreenConfig(
                                          textColor: colorVal);
                                    },
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: Color(colorVal),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? lovio.accent
                                              : lovio.border,
                                          width: selected ? 2.5 : 1.2,
                                        ),
                                        boxShadow: AppShadows.softCard,
                                      ),
                                      child: selected
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: colorVal == 0xFFFFFFFF
                                                  ? lovio.accent
                                                  : const Color(0xFF0F172A),
                                            )
                                          : null,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: lovio.background,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: lovio.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _AlignChip(
                                    icon: Icons.format_align_left_rounded,
                                    selected: doc.openingTextAlign == 'left',
                                    onTap: () =>
                                        notifier.setOpeningScreenConfig(
                                            textAlign: 'left'),
                                  ),
                                  _AlignChip(
                                    icon: Icons.format_align_center_rounded,
                                    selected: doc.openingTextAlign == 'center',
                                    onTap: () =>
                                        notifier.setOpeningScreenConfig(
                                            textAlign: 'center'),
                                  ),
                                  _AlignChip(
                                    icon: Icons.format_align_right_rounded,
                                    selected: doc.openingTextAlign == 'right',
                                    onTap: () =>
                                        notifier.setOpeningScreenConfig(
                                            textAlign: 'right'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: AnimatedPressable(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: lovio.glow,
                      ),
                      child: const Center(
                        child: Text(
                          'Done',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlignChip extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AlignChip({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected ? lovio.accent.withOpacity(0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(
          icon,
          size: 16,
          color: selected ? lovio.accent : lovio.textSecondary,
        ),
      ),
    );
  }
}
