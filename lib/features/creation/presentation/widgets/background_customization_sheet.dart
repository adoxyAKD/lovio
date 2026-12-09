import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../constants/page_editor_assets.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';
import 'page_animated_background.dart';

enum _BgStudioSection { photo, effects, colors }

/// Modern, translucent-scrim Bottom Sheet for live Background Customization:
/// - Gallery image selection, replace & remove
/// - Smooth Opacity & Portrait DSLR-style Blur sliders
/// - Interactive Crop (Fill/Fit), Zoom (1x–3x) & Position pad
/// - Solid colors, Gradients & Animated particle effects
class BackgroundCustomizationSheet extends ConsumerStatefulWidget {
  const BackgroundCustomizationSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.black.withOpacity(0.14),
      backgroundColor: Colors.transparent,
      builder: (_) => const BackgroundCustomizationSheet(),
    );
  }

  @override
  ConsumerState<BackgroundCustomizationSheet> createState() =>
      _BackgroundCustomizationSheetState();
}

class _BackgroundCustomizationSheetState
    extends ConsumerState<BackgroundCustomizationSheet> {
  final ImagePicker _picker = ImagePicker();
  _BgStudioSection _section = _BgStudioSection.photo;
  bool _isPicking = false;

  // Interactive crop pad gesture state
  double _startScale = 1.0;
  double _gestureBaseScale = 1.0;
  Offset _lastFocal = Offset.zero;

  Future<void> _pickBackgroundImage() async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
        maxHeight: 1400,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        final base64Str = base64Encode(bytes);
        final mime = picked.path.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        final dataUri = 'data:$mime;base64,$base64Str';

        final notifier = ref.read(pageEditorProvider.notifier);
        final currentBg = ref.read(pageEditorProvider).document.background;
        notifier.setBackground(
          currentBg.copyWith(
            imagePath: dataUri,
            imageOpacity: 1.0,
            imageScale: 1.0,
            imageOffsetX: 0.0,
            imageOffsetY: 0.0,
            imageFit: 'cover',
          ),
        );
        HapticFeedback.lightImpact();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load background photo: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isPicking = false;
    }
  }

  String _blurLabel(double sigma) {
    if (sigma < 0.5) return 'Off';
    if (sigma < 6.0) return 'Soft (${sigma.round()})';
    if (sigma < 14.0) return 'Portrait (${sigma.round()})';
    return 'DSLR (${sigma.round()})';
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final bg = ref.watch(pageEditorProvider).document.background;
    final notifier = ref.read(pageEditorProvider.notifier);
    final maxH = MediaQuery.of(context).size.height * 0.56;

    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: AppShadows.floating,
        border: Border(top: BorderSide(color: lovio.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: lovio.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header Row: Title, Reset & Done
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: lovio.accent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.wallpaper_rounded,
                      size: 18,
                      color: lovio.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Card Background',
                          style: AppTextStyles.titleMedium(
                                  color: lovio.textPrimary)
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Live preview updates above • Foreground stays sharp',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSmall(
                                  color: lovio.textSecondary)
                              .copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      notifier.resetBackground();
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Reset',
                      style: AppTextStyles.labelMedium(color: Colors.red)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedPressable(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Segmented Section Selector
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: lovio.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: lovio.border),
                ),
                child: Row(
                  children: [
                    _sectionPill(
                      section: _BgStudioSection.photo,
                      icon: Icons.photo_library_rounded,
                      label: 'Photo & Crop',
                      lovio: lovio,
                    ),
                    _sectionPill(
                      section: _BgStudioSection.effects,
                      icon: Icons.blur_on_rounded,
                      label: 'Blur & FX',
                      lovio: lovio,
                    ),
                    _sectionPill(
                      section: _BgStudioSection.colors,
                      icon: Icons.palette_rounded,
                      label: 'Colors',
                      lovio: lovio,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Section Content
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                child: switch (_section) {
                  _BgStudioSection.photo => _buildPhotoSection(bg, notifier, lovio),
                  _BgStudioSection.effects => _buildEffectsSection(bg, notifier, lovio),
                  _BgStudioSection.colors => _buildColorsSection(bg, notifier, lovio),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionPill({
    required _BgStudioSection section,
    required IconData icon,
    required String label,
    required LovioColors lovio,
  }) {
    final isActive = _section == section;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _section = section);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? lovio.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isActive ? AppShadows.softCard : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: isActive ? lovio.accent : lovio.textSecondary,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? lovio.accent : lovio.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(PageBackgroundConfig bg,
      PageEditorNotifier notifier, LovioColors lovio) {
    final hasImg = bg.hasBackgroundImage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Gallery Actions Row
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _pickBackgroundImage,
                icon: Icon(
                  hasImg
                      ? Icons.change_circle_rounded
                      : Icons.add_photo_alternate_rounded,
                  size: 18,
                ),
                label: Text(
                  hasImg ? 'Replace Gallery Photo' : 'Choose from Gallery',
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: lovio.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            if (hasImg) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  notifier.removeBackgroundImage();
                },
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 17, color: Colors.red),
                label: const Text(
                  'Remove',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.withOpacity(0.4)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ],
        ),

        if (!hasImg) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: lovio.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: lovio.border),
            ),
            child: Column(
              children: [
                Icon(Icons.landscape_outlined,
                    size: 32, color: lovio.textMuted.withOpacity(0.6)),
                const SizedBox(height: 8),
                Text(
                  'No background photo set',
                  style: AppTextStyles.titleSmall(color: lovio.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pick any photo from your gallery to unlock opacity, DSLR portrait blur, zoom, and framing controls.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall(color: lovio.textSecondary),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 14),

          // Interactive Crop / Pan / Zoom Pad + Fit Mode
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 9:14 Mini Touch Crop Preview Pad
              GestureDetector(
                onScaleStart: (details) {
                  notifier.pushHistoryCheckpoint();
                  _startScale = bg.imageScale;
                  _gestureBaseScale = 1.0;
                  _lastFocal = details.localFocalPoint;
                },
                onScaleUpdate: (details) {
                  final current =
                      ref.read(pageEditorProvider).document.background;
                  double nextScale = current.imageScale;
                  double nextX = current.imageOffsetX;
                  double nextY = current.imageOffsetY;

                  if (details.pointerCount > 1) {
                    if (_gestureBaseScale == 1.0 && details.scale != 1.0) {
                      _gestureBaseScale = details.scale;
                    }
                    nextScale =
                        (_startScale * (details.scale / _gestureBaseScale))
                            .clamp(1.0, 3.0);
                  } else {
                    final delta = details.localFocalPoint - _lastFocal;
                    _lastFocal = details.localFocalPoint;
                    // Normalize delta relative to the 90×140 pad
                    nextX = (current.imageOffsetX + delta.dx / 45.0)
                        .clamp(-1.0, 1.0);
                    nextY = (current.imageOffsetY + delta.dy / 70.0)
                        .clamp(-1.0, 1.0);
                  }

                  notifier.updateBackgroundLive(
                    current.copyWith(
                      imageScale: nextScale,
                      imageOffsetX: nextX,
                      imageOffsetY: nextY,
                    ),
                  );
                },
                onScaleEnd: (_) => notifier.saveDraft(),
                child: Column(
                  children: [
                    Container(
                      width: 90,
                      height: 140,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: lovio.accent, width: 1.5),
                        boxShadow: AppShadows.softCard,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: PageAnimatedBackground(
                        config: bg.copyWith(
                          animationEffect: BackgroundAnimationEffect.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Drag to position',
                      style: AppTextStyles.labelSmall(color: lovio.textMuted)
                          .copyWith(fontSize: 9.5),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // Fit Mode, Zoom Slider & Quick Crop Reset
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Framing & Crop',
                      style: AppTextStyles.labelMedium(
                          color: lovio.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Fill Card',
                                  maxLines: 1,
                                  style: TextStyle(fontSize: 11)),
                            ),
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 2),
                            selected: bg.imageFit != 'contain',
                            selectedColor: lovio.accent.withOpacity(0.18),
                            onSelected: (_) => notifier.setBackground(
                              bg.copyWith(imageFit: 'cover'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Fit Photo',
                                  maxLines: 1,
                                  style: TextStyle(fontSize: 11)),
                            ),
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 2),
                            selected: bg.imageFit == 'contain',
                            selectedColor: lovio.accent.withOpacity(0.18),
                            onSelected: (_) => notifier.setBackground(
                              bg.copyWith(imageFit: 'contain'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Zoom (${bg.imageScale.toStringAsFixed(1)}x)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall(
                                color: lovio.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            notifier.setBackground(
                              bg.copyWith(
                                imageScale: 1.0,
                                imageOffsetX: 0.0,
                                imageOffsetY: 0.0,
                              ),
                            );
                          },
                          child: Text(
                            'Center Crop',
                            style: AppTextStyles.labelSmall(color: lovio.accent)
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: bg.imageScale.clamp(1.0, 3.0),
                      min: 1.0,
                      max: 3.0,
                      activeColor: lovio.accent,
                      onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
                      onChanged: (val) => notifier.updateBackgroundLive(
                        bg.copyWith(imageScale: val),
                      ),
                      onChangeEnd: (_) => notifier.saveDraft(),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Opacity Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Photo Opacity',
                style: AppTextStyles.labelMedium(color: lovio.textPrimary),
              ),
              Text(
                '${(bg.imageOpacity * 100).round()}%',
                style: AppTextStyles.labelMedium(color: lovio.accent),
              ),
            ],
          ),
          Slider(
            value: bg.imageOpacity.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            activeColor: lovio.accent,
            onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
            onChanged: (val) => notifier.updateBackgroundLive(
              bg.copyWith(imageOpacity: val),
            ),
            onChangeEnd: (_) => notifier.saveDraft(),
          ),

          // Portrait Blur Slider (also inside Photo tab for instant access)
          _buildBlurControlRow(bg, notifier, lovio),
        ],
      ],
    );
  }

  Widget _buildEffectsSection(PageBackgroundConfig bg,
      PageEditorNotifier notifier, LovioColors lovio) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBlurControlRow(bg, notifier, lovio),
        const SizedBox(height: 12),
        if (bg.hasBackgroundImage) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Image Opacity (${(bg.imageOpacity * 100).round()}%)',
                style: AppTextStyles.labelMedium(color: lovio.textPrimary),
              ),
            ],
          ),
          Slider(
            value: bg.imageOpacity.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            activeColor: lovio.accent,
            onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
            onChanged: (val) => notifier.updateBackgroundLive(
              bg.copyWith(imageOpacity: val),
            ),
            onChangeEnd: (_) => notifier.saveDraft(),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          'Surface Lighting & Glow (${(bg.ambientGlowIntensity * 100).round()}%)',
          style: AppTextStyles.labelMedium(color: lovio.textPrimary),
        ),
        Slider(
          value: bg.ambientGlowIntensity.clamp(0.0, 1.0),
          min: 0.0,
          max: 1.0,
          activeColor: lovio.accent,
          onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
          onChanged: (val) => notifier.updateBackgroundLive(
            bg.copyWith(ambientGlowIntensity: val),
          ),
          onChangeEnd: (_) => notifier.saveDraft(),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: const [
              ('softSilk', 'Soft Silk'),
              ('romanticAura', 'Romantic Aura'),
              ('starlightHalo', 'Starlight'),
              ('goldenRim', 'Gold Rim'),
              ('frostedVignette', 'Vignette'),
              ('none', 'Clean'),
            ].map((item) {
              final sel = bg.backgroundOverlayStyle == item.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(item.$2, style: const TextStyle(fontSize: 11)),
                  selected: sel,
                  selectedColor: lovio.accent.withOpacity(0.2),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    notifier.setBackground(
                      bg.copyWith(backgroundOverlayStyle: item.$1),
                    );
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Live Particle & Ambient Effects',
          style: AppTextStyles.labelMedium(color: lovio.textPrimary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: BackgroundAnimationEffect.values.map((eff) {
            final isSel = bg.animationEffect == eff;
            return ChoiceChip(
              label: Text(eff.label, style: const TextStyle(fontSize: 11.5)),
              selected: isSel,
              selectedColor: lovio.accent.withOpacity(0.22),
              onSelected: (_) {
                notifier.setBackground(
                  bg.copyWith(
                    type: eff == BackgroundAnimationEffect.none &&
                            bg.type == PageBackgroundType.animated
                        ? PageBackgroundType.gradient
                        : bg.type,
                    animationEffect: eff,
                  ),
                );
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBlurControlRow(PageBackgroundConfig bg,
      PageEditorNotifier notifier, LovioColors lovio) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.blur_on_rounded, size: 17, color: lovio.accent),
                const SizedBox(width: 6),
                Text(
                  'Portrait Depth Blur',
                  style: AppTextStyles.labelMedium(color: lovio.textPrimary),
                ),
              ],
            ),
            Text(
              _blurLabel(bg.blurSigma),
              style: AppTextStyles.labelMedium(color: lovio.accent),
            ),
          ],
        ),
        Slider(
          value: bg.blurSigma.clamp(0.0, 24.0),
          min: 0.0,
          max: 24.0,
          activeColor: lovio.accent,
          onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
          onChanged: (val) => notifier.updateBackgroundLive(
            bg.copyWith(blurSigma: val),
          ),
          onChangeEnd: (_) => notifier.saveDraft(),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ('Off', 0.0),
              ('Soft', 4.0),
              ('Portrait', 10.0),
              ('DSLR Deep', 18.0),
              ('Dreamy', 24.0),
            ].map((preset) {
              final isCurr = (bg.blurSigma - preset.$2).abs() < 1.2;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(preset.$1, style: const TextStyle(fontSize: 11)),
                  selected: isCurr,
                  selectedColor: lovio.accent.withOpacity(0.18),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    notifier.setBackground(bg.copyWith(blurSigma: preset.$2));
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildColorsSection(PageBackgroundConfig bg,
      PageEditorNotifier notifier, LovioColors lovio) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (bg.hasBackgroundImage)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Tint underneath your photo (visible when opacity < 100%):',
              style: AppTextStyles.bodySmall(color: lovio.textSecondary),
            ),
          ),
        Text('Gradients (16)',
            style: AppTextStyles.labelMedium(color: lovio.textPrimary)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: PageEditorAssets.gradientPresets.map((preset) {
            final isCurr = bg.type != PageBackgroundType.solid &&
                bg.gradientColors.length >= 2 &&
                bg.gradientColors[0] == preset.colors[0];
            return GestureDetector(
              onTap: () {
                notifier.setBackground(
                  bg.copyWith(
                    type: PageBackgroundType.gradient,
                    gradientColors: preset.colors,
                  ),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: preset.gradient,
                  border: Border.all(
                    color: isCurr ? lovio.accent : Colors.white,
                    width: isCurr ? 2.8 : 2,
                  ),
                  boxShadow: AppShadows.softCard,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        Text('Solid Colors (16)',
            style: AppTextStyles.labelMedium(color: lovio.textPrimary)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: PageEditorAssets.solidColorPalette.map((col) {
            final isCurr =
                bg.type == PageBackgroundType.solid && bg.solidColor == col;
            return GestureDetector(
              onTap: () {
                notifier.setBackground(
                  bg.copyWith(
                    type: PageBackgroundType.solid,
                    solidColor: col,
                  ),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(col),
                  border: Border.all(
                    color: isCurr ? lovio.accent : lovio.border,
                    width: isCurr ? 2.8 : 1.5,
                  ),
                  boxShadow: AppShadows.softCard,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
