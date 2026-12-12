import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../constants/page_editor_assets.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';
import '../widgets/animated_card_element.dart';
import '../widgets/background_customization_sheet.dart';
import '../widgets/creation_step_indicator.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/lovio_modern_sheet.dart';
import '../widgets/opening_experience_sheet.dart';
import '../widgets/page_animated_background.dart';
import '../widgets/page_save_success_dialog.dart';

enum _EditorTab { text, background, photos, stickers, layers }

enum _ElementToolMode { resize, rotate, position, style }

class AlignmentGuideLine {
  final double position;
  final bool isVertical;
  final String label;

  const AlignmentGuideLine({
    required this.position,
    required this.isVertical,
    required this.label,
  });
}

class _SmartGuides {
  final AlignmentGuideLine? vertical;
  final AlignmentGuideLine? horizontal;
  final bool showSafeBounds;

  const _SmartGuides({
    this.vertical,
    this.horizontal,
    this.showSafeBounds = false,
  });
}

class _LiveStatusBadge {
  final String text;
  const _LiveStatusBadge(this.text);
}

class SmartGuidePainter extends CustomPainter {
  final AlignmentGuideLine? verticalGuide;
  final AlignmentGuideLine? horizontalGuide;
  final bool showSafeBounds;
  final Color guideColor;

  SmartGuidePainter({
    this.verticalGuide,
    this.horizontalGuide,
    this.showSafeBounds = false,
    required this.guideColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (showSafeBounds) {
      final marginPaint = Paint()
        ..color = guideColor.withOpacity(0.22)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;
      const m = CardCanvasSpec.safeMargin;
      final safeRect = Rect.fromLTWH(m, m, size.width - m * 2, size.height - m * 2);
      _drawDashedLine(canvas, safeRect.topLeft, safeRect.topRight, marginPaint);
      _drawDashedLine(canvas, safeRect.topRight, safeRect.bottomRight, marginPaint);
      _drawDashedLine(canvas, safeRect.bottomRight, safeRect.bottomLeft, marginPaint);
      _drawDashedLine(canvas, safeRect.bottomLeft, safeRect.topLeft, marginPaint);
    }

    if (verticalGuide == null && horizontalGuide == null) return;

    final linePaint = Paint()
      ..color = guideColor.withOpacity(0.92)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    final glowPaint = Paint()
      ..color = guideColor.withOpacity(0.28)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke;

    if (verticalGuide != null) {
      final x = verticalGuide!.position;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), glowPaint);
      _drawDashedLine(canvas, Offset(x, 0), Offset(x, size.height), linePaint);
      _drawLabelBadge(canvas, Offset(x, 22), verticalGuide!.label);
    }

    if (horizontalGuide != null) {
      final y = horizontalGuide!.position;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), glowPaint);
      _drawDashedLine(canvas, Offset(0, y), Offset(size.width, y), linePaint);
      _drawLabelBadge(canvas, Offset(size.width / 2, y - 14), horizontalGuide!.label);
    }

    if (verticalGuide != null && horizontalGuide != null) {
      final center = Offset(verticalGuide!.position, horizontalGuide!.position);
      final ringPaint = Paint()
        ..color = guideColor
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke;
      final dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, 6.0, dotPaint);
      canvas.drawCircle(center, 6.0, ringPaint);
    } else if (showSafeBounds) {
      // Subtle center crosshairs inside Full-Screen Alignment mode
      final axisPaint = Paint()
        ..color = guideColor.withOpacity(0.18)
        ..strokeWidth = 0.9;
      _drawDashedLine(
        canvas,
        Offset(size.width / 2, CardCanvasSpec.safeMargin),
        Offset(size.width / 2, size.height - CardCanvasSpec.safeMargin),
        axisPaint,
      );
      _drawDashedLine(
        canvas,
        Offset(CardCanvasSpec.safeMargin, size.height / 2),
        Offset(size.width - CardCanvasSpec.safeMargin, size.height / 2),
        axisPaint,
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashLength = 5.0;
    const dashSpace = 4.0;
    final totalDist = (p2 - p1).distance;
    if (totalDist <= 0) return;
    final dir = (p2 - p1) / totalDist;
    double currentDist = 0.0;
    while (currentDist < totalDist) {
      final start = p1 + dir * currentDist;
      final step = math.min(dashLength, totalDist - currentDist);
      final end = start + dir * step;
      canvas.drawLine(start, end, paint);
      currentDist += dashLength + dashSpace;
    }
  }

  void _drawLabelBadge(Canvas canvas, Offset position, String label) {
    final textSpan = TextSpan(
      text: label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
      ),
    );
    final painter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();

    final padW = painter.width + 10;
    final padH = painter.height + 4;
    final clampedLeft = (position.dx - padW / 2).clamp(6.0, 354.0 - padW);
    final rect = Rect.fromLTWH(
      clampedLeft,
      position.dy.clamp(4.0, 540.0),
      padW,
      padH,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()..color = guideColor,
    );
    painter.paint(canvas, Offset(rect.left + 5, rect.top + 2));
  }

  @override
  bool shouldRepaint(covariant SmartGuidePainter oldDelegate) {
    return oldDelegate.verticalGuide != verticalGuide ||
        oldDelegate.horizontalGuide != horizontalGuide ||
        oldDelegate.showSafeBounds != showSafeBounds ||
        oldDelegate.guideColor != guideColor;
  }
}

class PageEditorScreen extends ConsumerStatefulWidget {
  final bool initialPickImage;
  const PageEditorScreen({super.key, this.initialPickImage = false});

  @override
  ConsumerState<PageEditorScreen> createState() => _PageEditorScreenState();
}

class _PageEditorScreenState extends ConsumerState<PageEditorScreen> {
  static const double _initialSheetFraction = 0.40;
  static const double _expandedSheetFraction = 0.68;
  static const double _maxSheetFraction = 0.76;

  _EditorTab _activeTab = _EditorTab.background;
  _ElementToolMode _elementToolMode = _ElementToolMode.resize;
  String _selectedStickerCategory =
      PageEditorAssets.stickerCategories.keys.first;
  final ImagePicker _picker = ImagePicker();
  bool _isPickingImage = false;
  bool _isInteractingWithElement = false;
  bool _isFullScreenAlignment = false;
  bool _showAlignmentGrid = true;

  double _sheetFraction = _initialSheetFraction;
  bool _isSheetCollapsed = false;
  bool _isDraggingSheet = false;
  bool _isSavingFromStudio = false;
  bool _hasSavedFromStudio = false;

  final ValueNotifier<_SmartGuides> _guidesNotifier =
      ValueNotifier(const _SmartGuides());
  final ValueNotifier<_LiveStatusBadge?> _liveBadgeNotifier =
      ValueNotifier(null);

  List<int> get _solidPalette => PageEditorAssets.solidColorPalette;
  List<PageGradientPreset> get _gradientPresets =>
      PageEditorAssets.gradientPresets;
  List<String> get _fonts => PageEditorAssets.availableFonts;
  List<int> get _textColors => PageEditorAssets.textColorPalette;
  Map<String, List<String>> get _stickerCategories =>
      PageEditorAssets.stickerCategories;

  @override
  void initState() {
    super.initState();
    if (widget.initialPickImage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pickImage();
      });
    }
  }

  @override
  void dispose() {
    _guidesNotifier.dispose();
    _liveBadgeNotifier.dispose();
    super.dispose();
  }

  void _onBack() {
    final state = ref.read(pageEditorProvider);
    if (!state.hasUnsavedChanges) {
      context.pop();
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) {
        final lovio = context.lovioColors;
        return AlertDialog(
          backgroundColor: lovio.surface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text('Unsaved Changes',
              style: AppTextStyles.titleMedium(color: lovio.textPrimary)),
          content: Text(
            'Would you like to save your card before leaving?',
            style: AppTextStyles.bodyMedium(color: lovio.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.pop();
              },
              child:
                  const Text('Discard', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                final ok = await ref
                    .read(pageEditorProvider.notifier)
                    .saveToLibrary(ref);
                if (mounted && ok) {
                  PageSaveSuccessSheet.show(context, ref);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: lovio.accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              child:
                  const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickImage({PageElementModel? targetElement}) async {
    if (_isPickingImage) return;
    _isPickingImage = true;
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = base64Encode(bytes);
        final mimeType = image.path.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        final dataUri = 'data:$mimeType;base64,$base64String';

        final notifier = ref.read(pageEditorProvider.notifier);
        final selected =
            targetElement ?? ref.read(pageEditorProvider).selectedElement;

        if (selected != null && selected.type == PageElementType.photo) {
          notifier.updateElement(
            selected.id,
            (e) => e.copyWith(imagePath: dataUri),
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Photo updated successfully! ✨'),
                duration: Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else {
          notifier.addPhoto(
            dataUri,
            shape: PhotoShape.roundedRectangle,
          );
        }
        if (mounted) {
          setState(() {
            _activeTab = _EditorTab.photos;
            _elementToolMode = _ElementToolMode.style;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick photo: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isPickingImage = false;
    }
  }

  Future<void> _addNewPhoto() async {
    if (_isPickingImage) return;
    _isPickingImage = true;
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = base64Encode(bytes);
        final mimeType = image.path.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        final dataUri = 'data:$mimeType;base64,$base64String';

        ref.read(pageEditorProvider.notifier).addPhoto(
              dataUri,
              shape: PhotoShape.roundedRectangle,
            );
        if (mounted) {
          setState(() {
            _activeTab = _EditorTab.photos;
            _elementToolMode = _ElementToolMode.style;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick photo: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isPickingImage = false;
    }
  }

  void _showEditTitleDialog(PageDocument doc) {
    final controller = TextEditingController(text: doc.title);
    final notifier = ref.read(pageEditorProvider.notifier);
    final lovio = context.lovioColors;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lovio.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Card Title',
            style: AppTextStyles.titleMedium(color: lovio.textPrimary)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Give this card a title...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final nextTitle = controller.text.trim();
              if (nextTitle.isNotEmpty) {
                notifier.setTitle(nextTitle);
              }
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: lovio.accent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditTextDialog(PageElementModel elem) {
    final controller = TextEditingController(text: elem.text ?? '');
    final notifier = ref.read(pageEditorProvider.notifier);
    final lovio = context.lovioColors;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.42),
      builder: (ctx) {
        return LovioGlassSheetContainer(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              LovioGlassSheetHeader(
                icon: Icons.edit_note_rounded,
                title: 'Edit Message Words',
                subtitle: 'Update copy live on your card canvas',
                trailing: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                maxLines: 5,
                autofocus: true,
                style: GoogleFonts.playfairDisplay(
                    fontSize: 16, height: 1.5, color: lovio.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Type your message or poetry here...',
                  filled: true,
                  fillColor: lovio.background.withOpacity(0.9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: lovio.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: lovio.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: lovio.accent, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: AnimatedPressable(
                  onPressed: () {
                    final newText = controller.text.trim();
                    notifier.updateElement(
                      elem.id,
                      (e) => e.copyWith(text: newText),
                    );
                    Navigator.of(ctx).pop();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      gradient: lovio.primaryGradient,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: lovio.glow,
                    ),
                    child: const Center(
                      child: Text(
                        'Update Text ✨',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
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

  IconData _getPhotoShapeIcon(PhotoShape shape) {
    switch (shape) {
      case PhotoShape.rectangle:
        return Icons.crop_square_rounded;
      case PhotoShape.circle:
        return Icons.circle_outlined;
      case PhotoShape.roundedRectangle:
        return Icons.rounded_corner_rounded;
      case PhotoShape.oval:
        return Icons.egg_outlined;
      case PhotoShape.heart:
        return Icons.favorite_rounded;
      case PhotoShape.star:
        return Icons.star_rounded;
      case PhotoShape.hexagon:
        return Icons.hexagon_outlined;
      case PhotoShape.diamond:
        return Icons.diamond_outlined;
      case PhotoShape.arch:
        return Icons.account_balance_outlined;
      case PhotoShape.polaroidFrame:
        return Icons.photo_size_select_actual_outlined;
      case PhotoShape.tornPaperFrame:
        return Icons.note_outlined;
      case PhotoShape.organicBlob:
        return Icons.bubble_chart_outlined;
      case PhotoShape.stampFrame:
        return Icons.local_post_office_outlined;
      case PhotoShape.ornateFrame:
        return Icons.filter_frames_outlined;
      case PhotoShape.vintageFrame:
        return Icons.crop_original_outlined;
      case PhotoShape.scallopedFrame:
        return Icons.wb_sunny_outlined;
      case PhotoShape.cloud:
        return Icons.cloud_outlined;
    }
  }

  void _showPhotoShapeSheet(PageElementModel elem) {
    final notifier = ref.read(pageEditorProvider.notifier);
    final lovio = context.lovioColors;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.38),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final activeDoc = ref.watch(pageEditorProvider).document;
            final activeElem = activeDoc.elements.firstWhere(
              (e) => e.id == elem.id,
              orElse: () => elem,
            );

            return LovioGlassSheetContainer(
              padding: EdgeInsets.fromLTRB(
                  20, 4, 20, MediaQuery.of(ctx).padding.bottom + 24),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  const SizedBox(height: 12),
                  LovioGlassSheetHeader(
                    icon: Icons.auto_fix_high_rounded,
                    title: 'Photo Shapes & Frames (17)',
                    subtitle: 'Frame your memory in custom silhouettes',
                    trailing: IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedPressable(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _pickImage(targetElement: activeElem);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: lovio.glow,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.photo_library_rounded,
                              size: 16, color: Colors.white),
                          SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'Change Photo from Gallery',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: PhotoShape.values.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, index) {
                        final shape = PhotoShape.values[index];
                        final isSelected = activeElem.photoShape == shape;
                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            notifier.updateElement(
                              activeElem.id,
                              (e) => e.copyWith(photoShape: shape),
                            );
                            setSheetState(() {});
                          },
                          child: Container(
                            width: 78,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? lovio.accent.withOpacity(0.12)
                                  : lovio.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    isSelected ? lovio.accent : lovio.border,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _getPhotoShapeIcon(shape),
                                  color: isSelected
                                      ? lovio.accent
                                      : lovio.textSecondary,
                                  size: 24,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  shape.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? lovio.accent
                                        : lovio.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        'Border (${activeElem.borderWidth.toInt()}px)',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary),
                      ),
                      Expanded(
                        child: Slider(
                          value: activeElem.borderWidth.clamp(0.0, 14.0),
                          min: 0,
                          max: 14,
                          divisions: 14,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (val) {
                            notifier.updateElementLive(
                              activeElem.id,
                              (e) => e.copyWith(borderWidth: val),
                            );
                            setSheetState(() {});
                          },
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showStickerStyleSheet(PageElementModel elem) {
    final notifier = ref.read(pageEditorProvider.notifier);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.38),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final activeDoc = ref.watch(pageEditorProvider).document;
            final activeElem = activeDoc.elements.firstWhere(
              (e) => e.id == elem.id,
              orElse: () => elem,
            );

            return LovioGlassSheetContainer(
              padding: EdgeInsets.fromLTRB(
                  20, 4, 20, MediaQuery.of(ctx).padding.bottom + 24),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  const SizedBox(height: 12),
                  LovioGlassSheetHeader(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Sticker Animations & Effects',
                    subtitle: 'Add ambient motion to your sticker',
                    trailing: IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: StickerAnimationEffect.values.map((effect) {
                      final isSelected = activeElem.stickerAnimation == effect;
                      return LovioStudioPill(
                        label: effect.label,
                        selected: isSelected,
                        onTap: () {
                          notifier.updateElement(
                            activeElem.id,
                            (e) => e.copyWith(stickerAnimation: effect),
                          );
                          setSheetState(() {});
                        },
                      );
                    }).toList(),
                  ),
                ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _handleQuickEdit(PageElementModel elem) {
    if (elem.type == PageElementType.text) {
      _showEditTextDialog(elem);
    } else if (elem.type == PageElementType.photo) {
      _pickImage(targetElement: elem);
    } else if (elem.type == PageElementType.sticker) {
      _showStickerStyleSheet(elem);
    }
  }

  void _confirmClearCanvas(PageEditorNotifier notifier, LovioColors lovio) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lovio.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear Canvas?'),
        content: const Text(
            'This will remove all elements from your page canvas. You can undo if needed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              notifier.clearCanvas();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child:
                const Text('Clear All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _toggleFullScreenAlignment() {
    HapticFeedback.selectionClick();
    setState(() {
      _isFullScreenAlignment = !_isFullScreenAlignment;
      _guidesNotifier.value = _SmartGuides(
        showSafeBounds: _isFullScreenAlignment && _showAlignmentGrid,
      );
    });
  }

  void _autoAlignAllCenterHorizontal(
      PageDocument doc, PageEditorNotifier notifier) {
    if (doc.elements.isEmpty) return;
    HapticFeedback.mediumImpact();
    notifier.pushHistoryCheckpoint();
    for (final elem in doc.elements) {
      final size = CardCanvasSpec.measureLogicalElementSize(elem, doc.background);
      final targetX = (CardCanvasSpec.logicalWidth - size.width) / 2;
      notifier.updateElementLive(elem.id, (e) => e.copyWith(x: targetX));
    }
    notifier.saveDraft();
    _guidesNotifier.value = _SmartGuides(
      vertical: const AlignmentGuideLine(
        position: CardCanvasSpec.logicalWidth / 2,
        isVertical: true,
        label: 'Centered All',
      ),
      showSafeBounds: _showAlignmentGrid,
    );
  }

  void _autoTidyVerticalLayout(
      PageDocument doc, PageEditorNotifier notifier) {
    if (doc.elements.isEmpty) return;
    HapticFeedback.mediumImpact();
    notifier.pushHistoryCheckpoint();
    final ordered = [...doc.elements]..sort((a, b) => a.y.compareTo(b.y));
    final sizes = [
      for (final e in ordered)
        CardCanvasSpec.measureLogicalElementSize(e, doc.background),
    ];
    final totalHeight = sizes.fold<double>(0.0, (sum, s) => sum + s.height);
    final gaps = math.max(1, ordered.length - 1);
    const double usableH =
        CardCanvasSpec.logicalHeight - CardCanvasSpec.safeMargin * 2;
    final double gap = ordered.length <= 1
        ? 0.0
        : ((usableH - totalHeight) / (gaps + 1)).clamp(14.0, 42.0);
    final double blockH = totalHeight + gap * (ordered.length - 1);
    double cursorY = ((CardCanvasSpec.logicalHeight - blockH) / 2)
        .clamp(CardCanvasSpec.safeMargin + 8, CardCanvasSpec.logicalHeight - 80);

    for (int i = 0; i < ordered.length; i++) {
      final elem = ordered[i];
      final size = sizes[i];
      final targetX = (CardCanvasSpec.logicalWidth - size.width) / 2;
      notifier.updateElementLive(
        elem.id,
        (e) => e.copyWith(x: targetX, y: cursorY),
      );
      cursorY += size.height + gap;
    }
    notifier.saveDraft();
    _guidesNotifier.value = _SmartGuides(
      vertical: const AlignmentGuideLine(
        position: CardCanvasSpec.logicalWidth / 2,
        isVertical: true,
        label: 'Balanced',
      ),
      showSafeBounds: _showAlignmentGrid,
    );
  }

  void _centerHorizontally(
      PageElementModel elem, PageEditorNotifier notifier, PageBackgroundConfig bg) {
    final size = CardCanvasSpec.measureLogicalElementSize(elem, bg);
    notifier.alignElementCenterHorizontal(
      elem.id,
      CardCanvasSpec.logicalWidth,
      size.width,
    );
  }

  void _centerVertically(PageElementModel elem, PageEditorNotifier notifier,
      PageDocument doc) {
    final bg = doc.background;
    final size = CardCanvasSpec.measureLogicalElementSize(elem, bg);
    final logicalH = CardCanvasSpec.computeLogicalHeight(doc, bg);
    notifier.alignElementCenterVertical(elem.id, logicalH, size.height);
  }

  void _alignToSafeEdge(PageElementModel elem, PageEditorNotifier notifier,
      PageDocument doc, String edge) {
    final bg = doc.background;
    final size = CardCanvasSpec.measureLogicalElementSize(elem, bg);
    final logicalH = CardCanvasSpec.computeLogicalHeight(doc, bg);
    const margin = CardCanvasSpec.safeMargin;

    double targetX = elem.x;
    double targetY = elem.y;

    switch (edge) {
      case 'left':
        targetX = margin + (size.width * (elem.scale - 1.0)) / 2;
        break;
      case 'right':
        targetX = (CardCanvasSpec.logicalWidth - margin) -
            (size.width * (elem.scale + 1.0)) / 2;
        break;
      case 'top':
        targetY = margin + (size.height * (elem.scale - 1.0)) / 2;
        break;
      case 'bottom':
        targetY = (logicalH - margin) -
            (size.height * (elem.scale + 1.0)) / 2;
        break;
    }

    notifier.commitElementTransform(elem.id, x: targetX, y: targetY);
  }

  void _centerElementBoth(
      PageElementModel elem, PageEditorNotifier notifier, PageDocument doc) {
    final bg = doc.background;
    final size = CardCanvasSpec.measureLogicalElementSize(elem, bg);
    final logicalH = CardCanvasSpec.computeLogicalHeight(doc, bg);
    HapticFeedback.selectionClick();
    notifier.commitElementTransform(
      elem.id,
      x: (CardCanvasSpec.logicalWidth - size.width) / 2,
      y: (logicalH - size.height) / 2,
    );
  }

  void _runQuickTidy(PageDocument doc, PageEditorNotifier notifier) {
    if (doc.elements.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add text, photos, or stickers first to tidy layout.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    _autoTidyVerticalLayout(doc, notifier);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Elements neatly centered & balanced ✨'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveCardFromStudio(PageEditorNotifier notifier) async {
    if (_isSavingFromStudio) return;
    HapticFeedback.lightImpact();
    setState(() => _isSavingFromStudio = true);
    try {
      final ok = await notifier.saveToLibrary(ref);
      if (!mounted) return;
      setState(() {
        _isSavingFromStudio = false;
        if (ok) _hasSavedFromStudio = true;
      });
      if (ok) {
        PageSaveSuccessSheet.show(context, ref);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save card to Library. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSavingFromStudio = false);
    }
  }

  void _openSheetTab(_EditorTab tab) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_activeTab == tab && !_isSheetCollapsed) {
        _isSheetCollapsed = true;
      } else {
        _activeTab = tab;
        _isSheetCollapsed = false;
        if (_sheetFraction < 0.25) {
          _sheetFraction = _initialSheetFraction;
        }
      }
    });
  }

  void _toggleSheetExpand() {
    HapticFeedback.selectionClick();
    setState(() {
      _isSheetCollapsed = false;
      if (_sheetFraction >= 0.56) {
        _sheetFraction = _initialSheetFraction;
      } else {
        _sheetFraction = _expandedSheetFraction;
      }
    });
  }

  void _collapseSheet() {
    HapticFeedback.selectionClick();
    setState(() {
      _isSheetCollapsed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final editorState = ref.watch(pageEditorProvider);
    final notifier = ref.read(pageEditorProvider.notifier);
    final doc = editorState.document;
    final selected = editorState.selectedElement;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        if (_isFullScreenAlignment) {
          _toggleFullScreenAlignment();
          return;
        }
        if (!_isSheetCollapsed && selected == null) {
          _collapseSheet();
          return;
        }
        _onBack();
      },
      child: Scaffold(
        backgroundColor: _isFullScreenAlignment
            ? const Color(0xFF0A0D18)
            : lovio.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // 1. Clean Top Studio Header or Smart Alignment Header
              _isFullScreenAlignment
                  ? _buildFullScreenAlignmentHeader(
                      lovio, editorState, notifier)
                  : _buildStudioHeader(lovio, editorState, notifier, doc),

              if (!_isFullScreenAlignment &&
                  MediaQuery.of(context).size.height >= 460)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                  child: CreationStepIndicator(
                    currentStep: doc.hasSurpriseIntro ? 3 : 2,
                    hasSurpriseIntro: doc.hasSurpriseIntro,
                    compact: true,
                  ),
                ),

              // 2. Dynamic Split Workspace: (60% Preview + Side Rails) / (40% -> Expandable Sheet + 4-Tab Bar)
              Expanded(
                child: _isFullScreenAlignment
                    ? Column(
                        children: [
                          Expanded(
                            child: _buildCanvasStageArea(
                              doc: doc,
                              selected: selected,
                              notifier: notifier,
                              horizontalPad: 8,
                            ),
                          ),
                          _buildFullScreenAlignmentBar(
                              context, lovio, doc, selected, notifier),
                        ],
                      )
                    : LayoutBuilder(
                        builder: (context, bodyConstraints) {
                          final totalBodyH =
                              math.max(260.0, bodyConstraints.maxHeight);
                          final bodyW = bodyConstraints.maxWidth;
                          final double barOnlyH = 64.0 + bottomInset;
                          final double minOpenSheetH =
                              math.min(totalBodyH * 0.56, barOnlyH + 92.0);
                          final double maxOpenSheetH = math.max(
                            minOpenSheetH,
                            math.min(
                              totalBodyH * _maxSheetFraction,
                              math.max(minOpenSheetH, totalBodyH - 135.0),
                            ),
                          );

                          final bool sheetVisible =
                              !_isSheetCollapsed || selected != null;
                          final double targetBottomH = sheetVisible
                              ? (totalBodyH * _sheetFraction)
                                  .clamp(minOpenSheetH, maxOpenSheetH)
                              : barOnlyH;
                          final double previewAreaH =
                              math.max(120.0, totalBodyH - targetBottomH);

                          return Column(
                            children: [
                              // Dynamic Preview Zone (~60% initially, grows on collapse, shrinks on expand)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      _buildLeftSidePanel(
                                        lovio: lovio,
                                        doc: doc,
                                        notifier: notifier,
                                        availWidth: bodyW,
                                        availHeight: previewAreaH,
                                      ),
                                      Expanded(
                                        child: _buildCanvasStageArea(
                                          doc: doc,
                                          selected: selected,
                                          notifier: notifier,
                                          horizontalPad: 6,
                                        ),
                                      ),
                                      _buildRightSidePanel(
                                        lovio: lovio,
                                        doc: doc,
                                        selected: selected,
                                        notifier: notifier,
                                        availWidth: bodyW,
                                        availHeight: previewAreaH,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Resizable 40% -> Expandable Bottom Sheet + 4-Option Toolbar
                              _buildResizableBottomDock(
                                context: context,
                                lovio: lovio,
                                selected: selected,
                                notifier: notifier,
                                totalBodyH: totalBodyH,
                                targetBottomH: targetBottomH,
                                sheetVisible: sheetVisible,
                                barOnlyH: barOnlyH,
                              ),
                            ],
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

  Widget _buildCanvasStageArea({
    required PageDocument doc,
    required PageElementModel? selected,
    required PageEditorNotifier notifier,
    required double horizontalPad,
  }) {
    return GestureDetector(
      onTap: () => notifier.selectElement(null),
      behavior: HitTestBehavior.translucent,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPad,
          vertical: _isFullScreenAlignment ? 4 : 4,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final logicalH =
                CardCanvasSpec.computeLogicalHeight(doc, doc.background);
            final availW = math.max(96.0, constraints.maxWidth);
            final availH = math.max(96.0, constraints.maxHeight);
            const double stageBleed = 26.0;

            final scaleFactor = _isFullScreenAlignment
                ? 1.0
                : (_isSheetCollapsed && selected == null)
                    ? 0.98
                    : 0.86;
            final displayScale = (math.min(
                  availW / (CardCanvasSpec.logicalWidth + stageBleed * 2),
                  availH / (CardCanvasSpec.logicalHeight + stageBleed * 2),
                ) *
                scaleFactor)
                .clamp(0.22, 3.0);

            final frameW =
                (CardCanvasSpec.logicalWidth + stageBleed * 2) * displayScale;
            final frameH =
                (CardCanvasSpec.logicalHeight + stageBleed * 2) * displayScale;

            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Center(
                  child: SizedBox(
                    key: const ValueKey('editor-card-stage-box'),
                    width: frameW,
                    height: frameH,
                    child: _EditableCanvasStage(
                      document: doc,
                      logicalHeight: logicalH,
                      displayScale: displayScale,
                      selectedElementId: selected?.id,
                      guidesNotifier: _guidesNotifier,
                      liveBadgeNotifier: _liveBadgeNotifier,
                      isInteractingWithElement: _isInteractingWithElement,
                      alwaysShowSafeBounds:
                          _isFullScreenAlignment && _showAlignmentGrid,
                      onInteractionChange: (interacting) {
                        if (_isInteractingWithElement != interacting) {
                          setState(
                              () => _isInteractingWithElement = interacting);
                        }
                      },
                      onSelect: (id) {
                        notifier.selectElement(id);
                        if (_isSheetCollapsed) {
                          setState(() {
                            _isSheetCollapsed = false;
                            if (_sheetFraction < 0.25) {
                              _sheetFraction = _initialSheetFraction;
                            }
                          });
                        }
                      },
                      onDeselect: () => notifier.selectElement(null),
                      onDelete: (id) => notifier.deleteElement(id),
                      onQuickEdit: _handleQuickEdit,
                      onCommitTransform: (id,
                          {double? x,
                          double? y,
                          double? scale,
                          double? rotation}) {
                        notifier.commitElementTransform(
                          id,
                          x: x,
                          y: y,
                          scale: scale,
                          rotation: rotation,
                        );
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: 6,
                  child: ValueListenableBuilder<_LiveStatusBadge?>(
                    valueListenable: _liveBadgeNotifier,
                    builder: (context, badge, _) {
                      if (badge == null) {
                        return const SizedBox.shrink();
                      }
                      return IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withOpacity(0.86),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: AppShadows.softCard,
                          ),
                          child: Text(
                            badge.text,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFullScreenAlignmentHeader(
    LovioColors lovio,
    PageEditorState editorState,
    PageEditorNotifier notifier,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_fix_high_rounded,
                        color: Colors.white, size: 15),
                    SizedBox(width: 6),
                    Text(
                      'Alignment Studio',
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
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: _showAlignmentGrid ? 'Hide Guides' : 'Show Guides',
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _showAlignmentGrid = !_showAlignmentGrid;
                  _guidesNotifier.value =
                      _SmartGuides(showSafeBounds: _showAlignmentGrid);
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: _showAlignmentGrid
                      ? Colors.white.withOpacity(0.18)
                      : Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: _showAlignmentGrid
                        ? Colors.white.withOpacity(0.45)
                        : Colors.white.withOpacity(0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showAlignmentGrid
                          ? Icons.grid_on_rounded
                          : Icons.grid_off_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Guides',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Undo',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            onPressed: editorState.canUndo ? () => notifier.undo() : null,
            icon: Icon(
              Icons.undo_rounded,
              size: 18,
              color: editorState.canUndo
                  ? Colors.white
                  : Colors.white.withOpacity(0.28),
            ),
          ),
          IconButton(
            tooltip: 'Redo',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            onPressed: editorState.canRedo ? () => notifier.redo() : null,
            icon: Icon(
              Icons.redo_rounded,
              size: 18,
              color: editorState.canRedo
                  ? Colors.white
                  : Colors.white.withOpacity(0.28),
            ),
          ),
          const SizedBox(width: 6),
          AnimatedPressable(
            onPressed: _toggleFullScreenAlignment,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                gradient: lovio.primaryGradient,
                borderRadius: BorderRadius.circular(17),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, color: Colors.white, size: 15),
                  SizedBox(width: 4),
                  Text(
                    'Done',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullScreenAlignmentBar(
    BuildContext context,
    LovioColors lovio,
    PageDocument doc,
    PageElementModel? selected,
    PageEditorNotifier notifier,
  ) {
    Widget pillAction({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      bool accent = false,
    }) {
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              gradient: accent ? lovio.primaryGradient : null,
              color: accent ? null : Colors.white.withOpacity(0.11),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accent
                    ? Colors.white.withOpacity(0.32)
                    : Colors.white.withOpacity(0.18),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 15),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: EdgeInsets.fromLTRB(
        12,
        4,
        12,
        MediaQuery.of(context).padding.bottom + 10,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF131829).withOpacity(0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
        boxShadow: AppShadows.floating,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            if (selected != null) ...[
              pillAction(
                icon: Icons.filter_center_focus_rounded,
                label: 'Center Both',
                accent: true,
                onTap: () {
                  final size = CardCanvasSpec.measureLogicalElementSize(
                      selected, doc.background);
                  final logicalH =
                      CardCanvasSpec.computeLogicalHeight(doc, doc.background);
                  notifier.commitElementTransform(
                    selected.id,
                    x: (CardCanvasSpec.logicalWidth - size.width) / 2,
                    y: (logicalH - size.height) / 2,
                  );
                },
              ),
              pillAction(
                icon: Icons.align_horizontal_center_rounded,
                label: 'Center H',
                onTap: () =>
                    _centerHorizontally(selected, notifier, doc.background),
              ),
              pillAction(
                icon: Icons.align_vertical_center_rounded,
                label: 'Center V',
                onTap: () => _centerVertically(selected, notifier, doc),
              ),
              pillAction(
                icon: Icons.align_horizontal_left_rounded,
                label: 'Left',
                onTap: () => _alignToSafeEdge(selected, notifier, doc, 'left'),
              ),
              pillAction(
                icon: Icons.align_horizontal_right_rounded,
                label: 'Right',
                onTap: () => _alignToSafeEdge(selected, notifier, doc, 'right'),
              ),
              pillAction(
                icon: Icons.vertical_align_top_rounded,
                label: 'Top',
                onTap: () => _alignToSafeEdge(selected, notifier, doc, 'top'),
              ),
              pillAction(
                icon: Icons.vertical_align_bottom_rounded,
                label: 'Bottom',
                onTap: () =>
                    _alignToSafeEdge(selected, notifier, doc, 'bottom'),
              ),
              pillAction(
                icon: Icons.arrow_back_rounded,
                label: 'Nudge L',
                onTap: () => notifier.nudgeElement(selected.id, -4, 0),
              ),
              pillAction(
                icon: Icons.arrow_forward_rounded,
                label: 'Nudge R',
                onTap: () => notifier.nudgeElement(selected.id, 4, 0),
              ),
              pillAction(
                icon: Icons.arrow_upward_rounded,
                label: 'Up',
                onTap: () => notifier.nudgeElement(selected.id, 0, -4),
              ),
              pillAction(
                icon: Icons.arrow_downward_rounded,
                label: 'Down',
                onTap: () => notifier.nudgeElement(selected.id, 0, 4),
              ),
              pillAction(
                icon: Icons.check_circle_outline_rounded,
                label: 'Deselect',
                onTap: () => notifier.selectElement(null),
              ),
            ] else ...[
              pillAction(
                icon: Icons.align_horizontal_center_rounded,
                label: 'Center All Items',
                accent: true,
                onTap: () => _autoAlignAllCenterHorizontal(doc, notifier),
              ),
              pillAction(
                icon: Icons.view_agenda_rounded,
                label: 'Tidy Stack',
                onTap: () => _autoTidyVerticalLayout(doc, notifier),
              ),
              pillAction(
                icon: Icons.grid_on_rounded,
                label: _showAlignmentGrid ? 'Guides: On' : 'Guides: Off',
                onTap: () {
                  setState(() {
                    _showAlignmentGrid = !_showAlignmentGrid;
                    _guidesNotifier.value =
                        _SmartGuides(showSafeBounds: _showAlignmentGrid);
                  });
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStudioHeader(
    LovioColors lovio,
    PageEditorState editorState,
    PageEditorNotifier notifier,
    PageDocument doc,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        children: [
          AnimatedPressable(
            onPressed: _onBack,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: lovio.surface,
                shape: BoxShape.circle,
                border: Border.all(color: lovio.border),
                boxShadow: AppShadows.softCard,
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: lovio.textPrimary,
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Editable Card Title + Aspect Badge (Clean & spacious without top-bar clutter)
          Expanded(
            child: GestureDetector(
              onTap: () => _showEditTitleDialog(doc),
              behavior: HitTestBehavior.opaque,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    doc.title.isNotEmpty ? doc.title : 'Card Studio',
                    style: AppTextStyles.titleMedium(color: lovio.textPrimary)
                        .copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Tap to rename • 9:14',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall(
                      color: lovio.textMuted,
                    ).copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Compact Undo / Redo Pill
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: lovio.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: lovio.border),
              boxShadow: AppShadows.softCard,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 30, minHeight: 32),
                  color: editorState.canUndo
                      ? lovio.textPrimary
                      : lovio.textSecondary.withOpacity(0.28),
                  tooltip: 'Undo',
                  onPressed:
                      editorState.canUndo ? () => notifier.undo() : null,
                ),
                IconButton(
                  icon: const Icon(Icons.redo_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 30, minHeight: 32),
                  color: editorState.canRedo
                      ? lovio.textPrimary
                      : lovio.textSecondary.withOpacity(0.28),
                  tooltip: 'Redo',
                  onPressed:
                      editorState.canRedo ? () => notifier.redo() : null,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Prominent Preview Button
          AnimatedPressable(
            onPressed: () {
              notifier.selectElement(null);
              context.push(AppRoutes.createPageCompletePreview);
            },
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                gradient: lovio.primaryGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: lovio.glow,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.visibility_rounded,
                      color: Colors.white, size: 15),
                  SizedBox(width: 5),
                  Text(
                    'Preview',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Left Side Rail: Opening Screen Studio, Stack Layers & Quick Save
  Widget _buildLeftSidePanel({
    required LovioColors lovio,
    required PageDocument doc,
    required PageEditorNotifier notifier,
    required double availWidth,
    required double availHeight,
  }) {
    final bool isWide = availWidth >= 600;
    final bool isNarrow = availWidth < 360;
    final double railW = isWide ? 82.0 : (isNarrow ? 48.0 : 56.0);
    final bool compactH = availHeight < 250;
    final bool layersActive = !_isSheetCollapsed && _activeTab == _EditorTab.layers;

    return SizedBox(
      width: railW,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            width: railW,
            padding: EdgeInsets.symmetric(
              horizontal: 4,
              vertical: compactH ? 4 : 8,
            ),
            decoration: BoxDecoration(
              color: lovio.surface.withOpacity(0.88),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: lovio.border.withOpacity(0.85)),
              boxShadow: AppShadows.softCard,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSideRailButton(
                  lovio: lovio,
                  icon: Icons.card_giftcard_rounded,
                  label: 'Opening',
                  subtitle: isWide
                      ? (doc.hasSurpriseIntro ? 'Active' : 'Optional')
                      : null,
                  tooltip: doc.hasSurpriseIntro
                      ? 'Customize Surprise Opening Screen'
                      : 'Add Optional Surprise Opening Screen',
                  isHighlighted: doc.hasSurpriseIntro,
                  showDot: doc.hasSurpriseIntro,
                  compact: compactH,
                  onTap: () => OpeningExperienceSheet.show(context),
                ),
                SizedBox(height: compactH ? 4 : 8),
                _buildSideRailButton(
                  lovio: lovio,
                  icon: Icons.layers_rounded,
                  label: 'Layers',
                  subtitle: isWide ? '${doc.elements.length} items' : null,
                  badgeCount: doc.elements.length,
                  tooltip: 'Manage Text, Photos & Sticker Layers',
                  isActive: layersActive,
                  compact: compactH,
                  onTap: () => _openSheetTab(_EditorTab.layers),
                ),
                SizedBox(height: compactH ? 4 : 8),
                _buildSideRailButton(
                  lovio: lovio,
                  icon: _isSavingFromStudio
                      ? Icons.hourglass_top_rounded
                      : (_hasSavedFromStudio
                          ? Icons.bookmark_added_rounded
                          : Icons.bookmark_add_rounded),
                  label: _isSavingFromStudio
                      ? 'Saving'
                      : (_hasSavedFromStudio ? 'Saved' : 'Save'),
                  subtitle: isWide ? 'Library' : null,
                  tooltip: 'Save Card to Library',
                  isActive: _hasSavedFromStudio,
                  compact: compactH,
                  onTap: () => _saveCardFromStudio(notifier),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Right Side Rail: Full-Screen Align, Auto-Tidy Layout & Background FX / Center
  Widget _buildRightSidePanel({
    required LovioColors lovio,
    required PageDocument doc,
    required PageElementModel? selected,
    required PageEditorNotifier notifier,
    required double availWidth,
    required double availHeight,
  }) {
    final bool isWide = availWidth >= 600;
    final bool isNarrow = availWidth < 360;
    final double railW = isWide ? 82.0 : (isNarrow ? 48.0 : 56.0);
    final bool compactH = availHeight < 250;
    final bool hasCustomBgFx = doc.background.hasBackgroundImage ||
        doc.background.blurSigma > 0.1 ||
        doc.background.ambientGlowIntensity > 0.55;

    return SizedBox(
      width: railW,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            width: railW,
            padding: EdgeInsets.symmetric(
              horizontal: 4,
              vertical: compactH ? 4 : 8,
            ),
            decoration: BoxDecoration(
              color: lovio.surface.withOpacity(0.88),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: lovio.border.withOpacity(0.85)),
              boxShadow: AppShadows.softCard,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSideRailButton(
                  lovio: lovio,
                  icon: Icons.fullscreen_rounded,
                  label: 'Align',
                  subtitle: isWide ? 'Studio' : null,
                  tooltip: 'Open Full-Screen Alignment Studio',
                  isHighlighted: true,
                  compact: compactH,
                  onTap: _toggleFullScreenAlignment,
                ),
                SizedBox(height: compactH ? 4 : 8),
                _buildSideRailButton(
                  lovio: lovio,
                  icon: Icons.dashboard_customize_rounded,
                  label: 'Tidy',
                  subtitle: isWide ? 'Balance' : null,
                  tooltip: 'Auto-Center & Balance Card Items',
                  isEnabled: doc.elements.isNotEmpty,
                  compact: compactH,
                  onTap: () => _runQuickTidy(doc, notifier),
                ),
                SizedBox(height: compactH ? 4 : 8),
                if (selected != null)
                  _buildSideRailButton(
                    lovio: lovio,
                    icon: Icons.filter_center_focus_rounded,
                    label: 'Center',
                    subtitle: isWide ? 'Item' : null,
                    tooltip: 'Center Selected Element on Card',
                    isActive: true,
                    compact: compactH,
                    onTap: () => _centerElementBoth(selected, notifier, doc),
                  )
                else
                  _buildSideRailButton(
                    lovio: lovio,
                    icon: Icons.tune_rounded,
                    label: 'BG FX',
                    subtitle: isWide ? 'Crop/Blur' : null,
                    tooltip: 'Photo Crop, Blur & Colors',
                    showDot: hasCustomBgFx,
                    compact: compactH,
                    onTap: () => BackgroundCustomizationSheet.show(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSideRailButton({
    required LovioColors lovio,
    required IconData icon,
    required String label,
    String? subtitle,
    required String tooltip,
    required VoidCallback onTap,
    bool isActive = false,
    bool isHighlighted = false,
    bool isEnabled = true,
    bool showDot = false,
    int? badgeCount,
    bool compact = false,
  }) {
    final Color fg = !isEnabled
        ? lovio.textSecondary.withOpacity(0.35)
        : (isActive
            ? Colors.white
            : (isHighlighted ? lovio.accent : lovio.textPrimary));

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: 3,
              vertical: compact ? 5 : 7,
            ),
            decoration: BoxDecoration(
              gradient: isActive ? lovio.primaryGradient : null,
              color: isActive
                  ? null
                  : (isHighlighted
                      ? lovio.accent.withOpacity(0.10)
                      : lovio.background.withOpacity(0.75)),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive
                    ? Colors.transparent
                    : (isHighlighted
                        ? lovio.accent.withOpacity(0.28)
                        : lovio.border.withOpacity(0.75)),
              ),
              boxShadow: isActive ? lovio.glow : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: compact ? 16 : 19, color: fg),
                    if (badgeCount != null && badgeCount > 0)
                      Positioned(
                        right: -7,
                        top: -5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: isActive ? Colors.white : lovio.accent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$badgeCount',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: isActive ? lovio.accent : Colors.white,
                            ),
                          ),
                        ),
                      )
                    else if (showDot)
                      Positioned(
                        right: -3,
                        top: -2,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isActive ? Colors.white : lovio.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: compact ? 2 : 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: compact ? 9 : 10,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
                if (subtitle != null && !compact) ...[
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w500,
                        color: isActive
                            ? Colors.white.withOpacity(0.88)
                            : lovio.textMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResizableBottomDock({
    required BuildContext context,
    required LovioColors lovio,
    required PageElementModel? selected,
    required PageEditorNotifier notifier,
    required double totalBodyH,
    required double targetBottomH,
    required bool sheetVisible,
    required double barOnlyH,
  }) {
    final bool isElementSelected = selected != null;
    final double panelH =
        sheetVisible ? math.max(0.0, targetBottomH - barOnlyH) : 0.0;
    final double minOpenSheetH =
        math.min(totalBodyH * 0.56, barOnlyH + 92.0);
    final double maxOpenSheetH = math.max(
      minOpenSheetH,
      math.min(
        totalBodyH * _maxSheetFraction,
        math.max(minOpenSheetH, totalBodyH - 135.0),
      ),
    );

    return Container(
      key: const ValueKey('editor-bottom-dock'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lovio.surface,
            Color.lerp(lovio.surface, lovio.background, 0.35) ?? lovio.surface,
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          ...AppShadows.floating,
          BoxShadow(
            color: lovio.accent.withOpacity(0.08),
            blurRadius: 22,
            offset: const Offset(0, -5),
          ),
        ],
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.72),
            width: 1.2,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: _isDraggingSheet
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: panelH,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
            child: panelH <= 1.0
                ? const SizedBox.shrink()
                : OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: math.max(panelH, 42.0),
                    maxHeight: math.max(panelH, 42.0),
                    child: SizedBox(
                      height: math.max(panelH, 42.0),
                      child: Column(
                        children: [
                          _buildSheetHandleBar(
                            lovio: lovio,
                            selected: selected,
                            totalBodyH: totalBodyH,
                            minOpenSheetH: minOpenSheetH,
                            maxOpenSheetH: maxOpenSheetH,
                          ),
                          if (isElementSelected) ...[
                            _buildSelectedElementHeader(
                                lovio, selected, notifier),
                            Divider(
                                height: 1,
                                color: lovio.border.withOpacity(0.7)),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 8, 14, 6),
                                child: _buildElementToolContent(
                                    context, lovio, selected, notifier),
                              ),
                            ),
                          ] else ...[
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    14, 2, 14, 6),
                                child: _buildActiveTabContent(
                                    context, lovio, selected),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
          ),
          Divider(height: 1, color: lovio.border.withOpacity(0.75)),
          SafeArea(
            top: false,
            child: isElementSelected
                ? _buildElementSubToolbar(lovio, selected, notifier)
                : _buildDefaultTabSelector(lovio),
          ),
        ],
      ),
    );
  }

  Widget _buildSheetHandleBar({
    required LovioColors lovio,
    required PageElementModel? selected,
    required double totalBodyH,
    required double minOpenSheetH,
    required double maxOpenSheetH,
  }) {
    String title;
    IconData icon;
    if (selected != null) {
      title = selected.type == PageElementType.text
          ? 'Text Element'
          : selected.type == PageElementType.photo
              ? 'Photo Element'
              : 'Sticker Element';
      icon = selected.type == PageElementType.text
          ? Icons.title_rounded
          : selected.type == PageElementType.photo
              ? Icons.photo_rounded
              : Icons.auto_awesome_rounded;
    } else {
      switch (_activeTab) {
        case _EditorTab.text:
          title = 'Text & Typography';
          icon = Icons.title_rounded;
          break;
        case _EditorTab.background:
          title = 'Background & Motion';
          icon = Icons.wallpaper_rounded;
          break;
        case _EditorTab.photos:
          title = 'Photos & Frames';
          icon = Icons.photo_library_rounded;
          break;
        case _EditorTab.stickers:
          title = 'Stickers & FX';
          icon = Icons.auto_awesome_rounded;
          break;
        case _EditorTab.layers:
          title = 'Canvas Layers';
          icon = Icons.layers_rounded;
          break;
      }
    }

    final bool isExpanded = _sheetFraction >= 0.56;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) {
        setState(() => _isDraggingSheet = true);
      },
      onVerticalDragUpdate: (details) {
        final nextH = (_sheetFraction * totalBodyH) - details.delta.dy;
        final double minFrac = (minOpenSheetH / totalBodyH) * 0.65;
        final double maxFrac = maxOpenSheetH / totalBodyH;
        setState(() {
          _isSheetCollapsed = false;
          _sheetFraction = (nextH / totalBodyH).clamp(minFrac, maxFrac);
        });
      },
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0.0;
        setState(() {
          _isDraggingSheet = false;
          if (selected == null && (velocity > 620 || _sheetFraction < 0.25)) {
            _isSheetCollapsed = true;
            _sheetFraction = _initialSheetFraction;
          } else if (velocity < -520) {
            _isSheetCollapsed = false;
            _sheetFraction = _expandedSheetFraction;
          } else if (_sheetFraction < 0.45) {
            _sheetFraction = _initialSheetFraction;
          }
        });
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 10, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: lovio.border,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: lovio.accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 13.5, color: lovio.accent),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium(color: lovio.textPrimary)
                        .copyWith(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                InkWell(
                  onTap: _toggleSheetExpand,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: lovio.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: lovio.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.keyboard_arrow_up_rounded,
                          size: 14,
                          color: lovio.accent,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          isExpanded ? 'Compact' : 'Expand',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: lovio.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (selected == null) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: _collapseSheet,
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: lovio.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedElementHeader(LovioColors lovio,
      PageElementModel selected, PageEditorNotifier notifier) {
    final doc = ref.read(pageEditorProvider).document;
    String typeLabel = 'Element';
    IconData typeIcon = Icons.widgets_rounded;
    if (selected.type == PageElementType.text) {
      typeLabel = 'Text';
      typeIcon = Icons.title_rounded;
    } else if (selected.type == PageElementType.photo) {
      typeLabel = 'Photo';
      typeIcon = Icons.photo_library_rounded;
    } else if (selected.type == PageElementType.sticker) {
      typeLabel = 'Sticker';
      typeIcon = Icons.auto_awesome_rounded;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected.type == PageElementType.photo)
                    ActionChip(
                      avatar:
                          const Icon(Icons.photo_library_rounded, size: 14),
                      label: const Text('Change Photo',
                          style: TextStyle(
                              fontSize: 10.5, fontWeight: FontWeight.bold)),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: lovio.accent.withOpacity(0.14),
                      side: BorderSide(color: lovio.accent.withOpacity(0.5)),
                      onPressed: () => _pickImage(targetElement: selected),
                    )
                  else if (selected.type == PageElementType.text)
                    ActionChip(
                      avatar: const Icon(Icons.edit_note_rounded, size: 15),
                      label: const Text('Edit Words',
                          style: TextStyle(
                              fontSize: 10.5, fontWeight: FontWeight.bold)),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: lovio.accent.withOpacity(0.14),
                      side: BorderSide(color: lovio.accent.withOpacity(0.5)),
                      onPressed: () => _showEditTextDialog(selected),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: lovio.accent.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(typeIcon, size: 14, color: lovio.accent),
                          const SizedBox(width: 4),
                          Text(
                            typeLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: lovio.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.align_horizontal_center_rounded,
                        size: 14),
                    label: const Text('Center H',
                        style: TextStyle(fontSize: 10.5)),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () =>
                        _centerHorizontally(selected, notifier, doc.background),
                  ),
                  const SizedBox(width: 6),
                  ActionChip(
                    avatar: const Icon(Icons.align_vertical_center_rounded,
                        size: 14),
                    label: const Text('Center V',
                        style: TextStyle(fontSize: 10.5)),
                    padding: EdgeInsets.zero,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () =>
                        _centerVertically(selected, notifier, doc),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Firmly anchored Done Button
          AnimatedPressable(
            onPressed: () => notifier.selectElement(null),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                gradient: lovio.primaryGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: lovio.primary.withOpacity(0.32),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, size: 15, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Done',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildElementSubToolbar(LovioColors lovio,
      PageElementModel selected, PageEditorNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          _elementToolButton(
            mode: _ElementToolMode.resize,
            icon: Icons.aspect_ratio_rounded,
            label: 'Resize',
            lovio: lovio,
          ),
          _elementToolButton(
            mode: _ElementToolMode.rotate,
            icon: Icons.rotate_right_rounded,
            label: 'Rotate',
            lovio: lovio,
          ),
          _elementToolButton(
            mode: _ElementToolMode.position,
            icon: Icons.open_with_rounded,
            label: 'Align',
            lovio: lovio,
          ),
          _elementToolButton(
            mode: _ElementToolMode.style,
            icon: selected.type == PageElementType.text
                ? Icons.text_fields_rounded
                : selected.type == PageElementType.photo
                    ? Icons.auto_fix_high_rounded
                    : Icons.auto_awesome_rounded,
            label: 'Style',
            lovio: lovio,
          ),
          Expanded(
            child: InkWell(
              onTap: () {
                notifier.deleteElement(selected.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Element removed (tap Undo at top to restore)'),
                    duration: Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.delete_outline_rounded,
                        size: 19, color: Colors.red),
                    SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Delete',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _elementToolButton({
    required _ElementToolMode mode,
    required IconData icon,
    required String label,
    required LovioColors lovio,
  }) {
    final isActive = _elementToolMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _elementToolMode = mode),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color:
                isActive ? lovio.accent.withOpacity(0.11) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: isActive ? lovio.accent : lovio.textSecondary,
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive ? lovio.accent : lovio.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildElementToolContent(BuildContext context, LovioColors lovio,
      PageElementModel selected, PageEditorNotifier notifier) {
    switch (_elementToolMode) {
      case _ElementToolMode.resize:
        return _buildResizeToolPanel(lovio, selected, notifier);
      case _ElementToolMode.rotate:
        return _buildRotateToolPanel(lovio, selected, notifier);
      case _ElementToolMode.position:
        return _buildPositionToolPanel(lovio, selected, notifier);
      case _ElementToolMode.style:
        return _buildStyleToolPanel(context, lovio, selected);
    }
  }

  Widget _buildResizeToolPanel(LovioColors lovio, PageElementModel selected,
      PageEditorNotifier notifier) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Scale (${(selected.scale * 100).round()}%)',
                style: AppTextStyles.labelMedium(color: lovio.textPrimary),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Pinch or drag corner handle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.bodySmall(
                    color: lovio.textSecondary.withOpacity(0.75),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              IconButton(
                icon:
                    const Icon(Icons.remove_circle_outline_rounded, size: 22),
                color: lovio.accent,
                onPressed: () {
                  final next = (selected.scale - 0.1).clamp(0.25, 4.0);
                  notifier.updateElementScale(selected.id, next);
                },
              ),
              Expanded(
                child: Slider(
                  value: selected.scale.clamp(0.25, 4.0),
                  min: 0.25,
                  max: 4.0,
                  activeColor: lovio.accent,
                  onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
                  onChanged: (val) =>
                      notifier.updateElementScaleLive(selected.id, val),
                  onChangeEnd: (_) => notifier.saveDraft(),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
                color: lovio.accent,
                onPressed: () {
                  final next = (selected.scale + 0.1).clamp(0.25, 4.0);
                  notifier.updateElementScale(selected.id, next);
                },
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _scalePresetChip('50%', 0.5, selected, notifier, lovio),
                _scalePresetChip('75%', 0.75, selected, notifier, lovio),
                _scalePresetChip('100%', 1.0, selected, notifier, lovio),
                _scalePresetChip('125%', 1.25, selected, notifier, lovio),
                _scalePresetChip('150%', 1.5, selected, notifier, lovio),
                _scalePresetChip('200%', 2.0, selected, notifier, lovio),
              ],
            ),
          ),
          if (selected.type == PageElementType.text) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Font (${(selected.fontSize ?? 20).round()}pt)',
                  style: AppTextStyles.labelSmall(color: lovio.textSecondary),
                ),
                const SizedBox(width: 8),
                ...[16, 20, 26, 34, 44].map((sizeVal) {
                  final isCurr = (selected.fontSize ?? 20).round() == sizeVal;
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: InkWell(
                      onTap: () {
                        notifier.updateElement(
                          selected.id,
                          (e) => e.copyWith(fontSize: sizeVal.toDouble()),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: isCurr
                              ? lovio.accent
                              : lovio.accent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${sizeVal}p',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isCurr ? Colors.white : lovio.accent,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                Expanded(
                  child: Slider(
                    value: (selected.fontSize ?? 20).clamp(12.0, 56.0),
                    min: 12.0,
                    max: 56.0,
                    activeColor: lovio.accent,
                    onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
                    onChanged: (val) {
                      notifier.updateElementLive(
                        selected.id,
                        (e) => e.copyWith(fontSize: val),
                      );
                    },
                    onChangeEnd: (_) => notifier.saveDraft(),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _scalePresetChip(String label, double scaleVal,
      PageElementModel selected, PageEditorNotifier notifier, LovioColors lovio) {
    final isSelected = (selected.scale - scaleVal).abs() < 0.05;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: isSelected,
        selectedColor: lovio.accent.withOpacity(0.2),
        onSelected: (_) => notifier.updateElementScale(selected.id, scaleVal),
      ),
    );
  }

  Widget _buildRotateToolPanel(LovioColors lovio, PageElementModel selected,
      PageEditorNotifier notifier) {
    final degrees = ((selected.rotation * 180 / math.pi).round()) % 360;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Rotation ($degrees°)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium(color: lovio.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () =>
                    notifier.updateElementRotation(selected.id, 0.0),
                icon: const Icon(Icons.refresh_rounded, size: 14),
                label: const Text('0° Straighten',
                    style: TextStyle(fontSize: 11)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Slider(
            value: selected.rotation.clamp(-math.pi, math.pi),
            min: -math.pi,
            max: math.pi,
            activeColor: lovio.accent,
            onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
            onChanged: (val) =>
                notifier.updateElementRotationLive(selected.id, val),
            onChangeEnd: (_) => notifier.saveDraft(),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  label: const Text('↺ -15°', style: TextStyle(fontSize: 11)),
                  onPressed: () => notifier.rotateElementStep(selected.id, -15),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('0°', style: TextStyle(fontSize: 11)),
                  onPressed: () =>
                      notifier.updateElementRotation(selected.id, 0.0),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('90°', style: TextStyle(fontSize: 11)),
                  onPressed: () =>
                      notifier.updateElementRotation(selected.id, math.pi / 2),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('180°', style: TextStyle(fontSize: 11)),
                  onPressed: () =>
                      notifier.updateElementRotation(selected.id, math.pi),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('270°', style: TextStyle(fontSize: 11)),
                  onPressed: () => notifier.updateElementRotation(
                      selected.id, 3 * math.pi / 2),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  label: const Text('↻ +15°', style: TextStyle(fontSize: 11)),
                  onPressed: () => notifier.rotateElementStep(selected.id, 15),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPositionToolPanel(LovioColors lovio, PageElementModel selected,
      PageEditorNotifier notifier) {
    final doc = ref.read(pageEditorProvider).document;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 4-Way Precision Nudge D-Pad
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: lovio.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: lovio.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _nudgeIconButton(
                  icon: Icons.keyboard_arrow_up_rounded,
                  onTap: () => notifier.nudgeElement(selected.id, 0, -3),
                  tooltip: 'Nudge Up',
                  lovio: lovio,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _nudgeIconButton(
                      icon: Icons.keyboard_arrow_left_rounded,
                      onTap: () => notifier.nudgeElement(selected.id, -3, 0),
                      tooltip: 'Nudge Left',
                      lovio: lovio,
                    ),
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      child: Icon(Icons.drag_indicator_rounded,
                          size: 14, color: lovio.textSecondary),
                    ),
                    _nudgeIconButton(
                      icon: Icons.keyboard_arrow_right_rounded,
                      onTap: () => notifier.nudgeElement(selected.id, 3, 0),
                      tooltip: 'Nudge Right',
                      lovio: lovio,
                    ),
                  ],
                ),
                _nudgeIconButton(
                  icon: Icons.keyboard_arrow_down_rounded,
                  onTap: () => notifier.nudgeElement(selected.id, 0, 3),
                  tooltip: 'Nudge Down',
                  lovio: lovio,
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // Logical Card-Dimension Alignment Grid
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Card Alignments (360 × 560)',
                  style: AppTextStyles.labelSmall(color: lovio.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(
                          Icons.align_horizontal_center_rounded,
                          size: 13),
                      label: const Text('Center H',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () =>
                          _centerHorizontally(selected, notifier, doc.background),
                    ),
                    ActionChip(
                      avatar: const Icon(
                          Icons.align_vertical_center_rounded,
                          size: 13),
                      label: const Text('Center V',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () =>
                          _centerVertically(selected, notifier, doc),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.align_horizontal_left_rounded,
                          size: 13),
                      label:
                          const Text('Left', style: TextStyle(fontSize: 10.5)),
                      onPressed: () =>
                          _alignToSafeEdge(selected, notifier, doc, 'left'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.align_horizontal_right_rounded,
                          size: 13),
                      label: const Text('Right',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () =>
                          _alignToSafeEdge(selected, notifier, doc, 'right'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.vertical_align_top_rounded,
                          size: 13),
                      label:
                          const Text('Top', style: TextStyle(fontSize: 10.5)),
                      onPressed: () =>
                          _alignToSafeEdge(selected, notifier, doc, 'top'),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.vertical_align_bottom_rounded,
                          size: 13),
                      label: const Text('Bottom',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () =>
                          _alignToSafeEdge(selected, notifier, doc, 'bottom'),
                    ),
                    ActionChip(
                      avatar:
                          const Icon(Icons.arrow_upward_rounded, size: 13),
                      label: const Text('Bring Front',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () => notifier.bringToFront(selected.id),
                    ),
                    ActionChip(
                      avatar:
                          const Icon(Icons.arrow_downward_rounded, size: 13),
                      label: const Text('Send Back',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () => notifier.sendToBack(selected.id),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.copy_rounded, size: 13),
                      label: const Text('Duplicate',
                          style: TextStyle(fontSize: 10.5)),
                      onPressed: () => notifier.duplicateElement(selected.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nudgeIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required String tooltip,
    required LovioColors lovio,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: lovio.accent),
        ),
      ),
    );
  }

  Widget _buildStyleToolPanel(
      BuildContext context, LovioColors lovio, PageElementModel selected) {
    if (selected.type == PageElementType.text) {
      return _buildTextPanel(lovio, selected);
    } else if (selected.type == PageElementType.photo) {
      return _buildPhotosPanel(lovio, selected);
    } else if (selected.type == PageElementType.sticker) {
      return _buildStickersPanel(lovio, selected);
    }
    return const SizedBox.shrink();
  }

  Widget _buildDefaultTabSelector(LovioColors lovio) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      child: Row(
        children: [
          _defaultTabButton(
            tab: _EditorTab.text,
            icon: Icons.title_rounded,
            label: 'Text',
            lovio: lovio,
          ),
          const SizedBox(width: 6),
          _defaultTabButton(
            tab: _EditorTab.background,
            icon: Icons.wallpaper_rounded,
            label: 'Background',
            lovio: lovio,
          ),
          const SizedBox(width: 6),
          _defaultTabButton(
            tab: _EditorTab.photos,
            icon: Icons.photo_library_rounded,
            label: 'Photos',
            lovio: lovio,
          ),
          const SizedBox(width: 6),
          _defaultTabButton(
            tab: _EditorTab.stickers,
            icon: Icons.auto_awesome_rounded,
            label: 'Stickers',
            lovio: lovio,
          ),
        ],
      ),
    );
  }

  Widget _defaultTabButton({
    required _EditorTab tab,
    required IconData icon,
    required String label,
    required LovioColors lovio,
  }) {
    final isActive = !_isSheetCollapsed && _activeTab == tab;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openSheetTab(tab),
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              gradient: isActive
                  ? LinearGradient(
                      colors: [
                        lovio.accent.withOpacity(0.16),
                        lovio.primary.withOpacity(0.08),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  : null,
              color: isActive ? null : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive
                    ? lovio.accent.withOpacity(0.32)
                    : Colors.transparent,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isActive ? lovio.accent : lovio.textSecondary,
                ),
                const SizedBox(height: 2.5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive ? lovio.accent : lovio.textSecondary,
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

  Widget _buildActiveTabContent(
      BuildContext context, LovioColors lovio, PageElementModel? selected) {
    switch (_activeTab) {
      case _EditorTab.text:
        return _buildTextPanel(lovio, selected);
      case _EditorTab.background:
        return _buildBackgroundPanel(lovio);
      case _EditorTab.photos:
        return _buildPhotosPanel(lovio, selected);
      case _EditorTab.stickers:
        return _buildStickersPanel(lovio, selected);
      case _EditorTab.layers:
        return _buildLayersPanel(lovio, selected);
    }
  }

  Widget _buildElementActionsRow(LovioColors lovio, PageElementModel selected,
      PageEditorNotifier notifier) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ActionChip(
            avatar: const Icon(Icons.arrow_upward_rounded, size: 14),
            label: const Text('Bring Front', style: TextStyle(fontSize: 11)),
            onPressed: () => notifier.bringToFront(selected.id),
          ),
          const SizedBox(width: 6),
          ActionChip(
            avatar: const Icon(Icons.arrow_downward_rounded, size: 14),
            label: const Text('Send Back', style: TextStyle(fontSize: 11)),
            onPressed: () => notifier.sendToBack(selected.id),
          ),
          const SizedBox(width: 6),
          ActionChip(
            avatar: const Icon(Icons.copy_rounded, size: 14),
            label: const Text('Duplicate', style: TextStyle(fontSize: 11)),
            onPressed: () => notifier.duplicateElement(selected.id),
          ),
          const SizedBox(width: 6),
          ActionChip(
            avatar: const Icon(Icons.delete_outline_rounded,
                size: 14, color: Colors.red),
            label: const Text('Delete',
                style: TextStyle(fontSize: 11, color: Colors.red)),
            side: const BorderSide(color: Colors.red),
            onPressed: () => notifier.deleteElement(selected.id),
          ),
        ],
      ),
    );
  }

  Widget _buildScaleSliderRow(LovioColors lovio, PageElementModel selected,
      PageEditorNotifier notifier) {
    return Row(
      children: [
        Text(
          'Size (${(selected.scale * 100).round()}%)',
          style: AppTextStyles.labelSmall(color: lovio.textSecondary),
        ),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
          color: lovio.accent,
          tooltip: 'Smaller',
          onPressed: () {
            final next = (selected.scale - 0.1).clamp(0.25, 4.0);
            notifier.updateElementScale(selected.id, next);
          },
        ),
        Expanded(
          child: Slider(
            value: selected.scale.clamp(0.25, 4.0),
            min: 0.25,
            max: 4.0,
            activeColor: lovio.accent,
            onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
            onChanged: (val) =>
                notifier.updateElementScaleLive(selected.id, val),
            onChangeEnd: (_) => notifier.saveDraft(),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
          color: lovio.accent,
          tooltip: 'Larger',
          onPressed: () {
            final next = (selected.scale + 0.1).clamp(0.25, 4.0);
            notifier.updateElementScale(selected.id, next);
          },
        ),
      ],
    );
  }

  Widget _buildRotationSliderRow(LovioColors lovio, PageElementModel selected,
      PageEditorNotifier notifier) {
    final degrees = (selected.rotation * 180 / math.pi).round();
    return Row(
      children: [
        Text(
          'Rotate ($degrees°)',
          style: AppTextStyles.labelSmall(color: lovio.textSecondary),
        ),
        TextButton(
          onPressed: () => notifier.updateElementRotation(selected.id, 0.0),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('0° Reset', style: TextStyle(fontSize: 11)),
        ),
        Expanded(
          child: Slider(
            value: selected.rotation.clamp(-math.pi, math.pi),
            min: -math.pi,
            max: math.pi,
            activeColor: lovio.accent,
            onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
            onChanged: (val) =>
                notifier.updateElementRotationLive(selected.id, val),
            onChangeEnd: (_) => notifier.saveDraft(),
          ),
        ),
      ],
    );
  }

  Widget _buildElementAnimationControls(
    LovioColors lovio,
    PageElementModel selected,
    PageEditorNotifier notifier,
  ) {
    Widget miniPill({
      required String label,
      required IconData icon,
      required bool selectedState,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              gradient: selectedState ? lovio.primaryGradient : null,
              color: selectedState ? null : lovio.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selectedState ? Colors.transparent : lovio.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 13.5,
                  color: selectedState ? Colors.white : lovio.accent,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selectedState ? Colors.white : lovio.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: lovio.background.withOpacity(0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: lovio.border.withOpacity(0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 14, color: lovio.accent),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Card Entrance & Motion Effects',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall(color: lovio.textPrimary)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Reveal Entrance',
            style: AppTextStyles.labelSmall(color: lovio.textSecondary),
          ),
          const SizedBox(height: 5),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (final item in const [
                  ('fadeSlideUp', 'Fade Up', Icons.arrow_upward_rounded),
                  ('softZoom', 'Soft Zoom', Icons.zoom_in_rounded),
                  ('cinematicReveal', 'Cinematic', Icons.movie_filter_rounded),
                  ('floatGentle', 'Float In', Icons.air_rounded),
                  ('none', 'Instant', Icons.flash_on_rounded),
                ])
                  miniPill(
                    label: item.$2,
                    icon: item.$3,
                    selectedState: selected.entranceAnimation == item.$1,
                    onTap: () => notifier.updateElement(
                      selected.id,
                      (e) => e.copyWith(entranceAnimation: item.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Live Floating Motion',
            style: AppTextStyles.labelSmall(color: lovio.textSecondary),
          ),
          const SizedBox(height: 5),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (final item in const [
                  ('none', 'Steady', Icons.pause_circle_outline_rounded),
                  ('float', 'Levitate', Icons.cloud_queue_rounded),
                  ('pulse', 'Pulse', Icons.favorite_border_rounded),
                  ('shimmerGlow', 'Aura Glow', Icons.flare_rounded),
                  ('sway', 'Sway', Icons.waves_rounded),
                ])
                  miniPill(
                    label: item.$2,
                    icon: item.$3,
                    selectedState: selected.motionEffect == item.$1,
                    onTap: () => notifier.updateElement(
                      selected.id,
                      (e) => e.copyWith(motionEffect: item.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.blur_circular_rounded, size: 15, color: lovio.accent),
              const SizedBox(width: 5),
              Text(
                'Halo Glow',
                style: AppTextStyles.labelSmall(color: lovio.textSecondary),
              ),
              Expanded(
                child: Slider(
                  value: selected.glowIntensity.clamp(0.0, 1.0),
                  min: 0.0,
                  max: 1.0,
                  activeColor: lovio.accent,
                  onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
                  onChanged: (val) => notifier.updateElementLive(
                    selected.id,
                    (e) => e.copyWith(glowIntensity: val),
                  ),
                  onChangeEnd: (_) => notifier.saveDraft(),
                ),
              ),
              Text(
                '${(selected.glowIntensity * 100).round()}%',
                style: AppTextStyles.labelSmall(color: lovio.accent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSheetSectionCard({
    required LovioColors lovio,
    required IconData icon,
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            lovio.background.withOpacity(0.75),
            Color.lerp(lovio.background, lovio.accent, 0.03) ??
                lovio.background.withOpacity(0.62),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lovio.border.withOpacity(0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  color: lovio.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 13.5, color: lovio.accent),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall(color: lovio.textPrimary)
                      .copyWith(fontWeight: FontWeight.w700, fontSize: 11.5),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  // 1. Text Panel
  Widget _buildTextPanel(LovioColors lovio, PageElementModel? selected) {
    final notifier = ref.read(pageEditorProvider.notifier);
    final doc = ref.watch(pageEditorProvider).document;
    final isTextSelected =
        selected != null && selected.type == PageElementType.text;
    final textElements =
        doc.elements.where((e) => e.type == PageElementType.text).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () => notifier.addText(),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Text',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: lovio.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                if (isTextSelected) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () => _showEditTextDialog(selected),
                    icon: const Icon(Icons.edit_note_rounded, size: 16),
                    label: const Text('Edit Words',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: lovio.accent,
                      side: BorderSide(color: lovio.accent.withOpacity(0.6)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: lovio.background.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: lovio.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.format_bold_rounded,
                            size: 18,
                            color: selected.isBold
                                ? lovio.accent
                                : lovio.textSecondary,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Bold',
                          onPressed: () => notifier.updateElement(
                            selected.id,
                            (e) => e.copyWith(isBold: !e.isBold),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.format_italic_rounded,
                            size: 18,
                            color: selected.isItalic
                                ? lovio.accent
                                : lovio.textSecondary,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Italic',
                          onPressed: () => notifier.updateElement(
                            selected.id,
                            (e) => e.copyWith(isItalic: !e.isItalic),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            selected.textAlign == 'center'
                                ? Icons.format_align_center_rounded
                                : selected.textAlign == 'right'
                                    ? Icons.format_align_right_rounded
                                    : Icons.format_align_left_rounded,
                            size: 18,
                            color: lovio.accent,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Alignment',
                          onPressed: () {
                            final nextAlign = selected.textAlign == 'center'
                                ? 'right'
                                : selected.textAlign == 'right'
                                    ? 'left'
                                    : 'center';
                            notifier.updateElement(
                              selected.id,
                              (e) => e.copyWith(textAlign: nextAlign),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (isTextSelected) ...[
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.font_download_rounded,
              title: 'Font Style (16 Google Fonts)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: _fonts.map((f) {
                        final isCurr = selected.fontFamily == f;
                        final fontStyle =
                            CardCanvasSpec.resolveGoogleFontStyle(f);
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              f,
                              style: fontStyle.copyWith(
                                fontSize: 13,
                                fontWeight: isCurr
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color:
                                    isCurr ? lovio.accent : lovio.textPrimary,
                              ),
                            ),
                            selected: isCurr,
                            selectedColor: lovio.accent.withOpacity(0.16),
                            onSelected: (_) {
                              notifier.updateElement(
                                selected.id,
                                (e) => e.copyWith(fontFamily: f),
                              );
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Text Color (16 Colors)',
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary)),
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: _textColors.map((color) {
                        final isSelected = selected.textColor == color;
                        return GestureDetector(
                          onTap: () {
                            notifier.updateElement(
                              selected.id,
                              (e) => e.copyWith(textColor: color),
                            );
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: Color(color),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? lovio.accent : lovio.border,
                                width: isSelected ? 2.5 : 1,
                              ),
                            ),
                            child: isSelected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: color == 0xFFFFFFFF
                                        ? Colors.black
                                        : Colors.white,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.format_line_spacing_rounded,
              title: 'Spacing & Highlight',
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Spacing (${selected.letterSpacing.toStringAsFixed(1)})',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary),
                      ),
                      Expanded(
                        child: Slider(
                          value: selected.letterSpacing.clamp(-1.0, 6.0),
                          min: -1.0,
                          max: 6.0,
                          divisions: 14,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (val) {
                            notifier.updateElementLive(
                              selected.id,
                              (e) => e.copyWith(letterSpacing: val),
                            );
                          },
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        'Line Height (${(selected.lineHeight ?? 1.45).toStringAsFixed(2)})',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary),
                      ),
                      Expanded(
                        child: Slider(
                          value:
                              (selected.lineHeight ?? 1.45).clamp(1.0, 2.4),
                          min: 1.0,
                          max: 2.4,
                          divisions: 14,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (val) {
                            notifier.updateElementLive(
                              selected.id,
                              (e) => e.copyWith(lineHeight: val),
                            );
                          },
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Highlight',
                          style: AppTextStyles.labelSmall(
                              color: lovio.textSecondary)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => notifier.updateElement(
                                  selected.id,
                                  (e) => e.copyWith(textBackgroundColor: null),
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: lovio.border),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('None',
                                      style: TextStyle(fontSize: 10.5)),
                                ),
                              ),
                              ...[
                                0xB3FFFFFF,
                                0xB3FFFBEB,
                                0xB3FCE7F3,
                                0xB3EFF6FF,
                                0xB31E293B,
                              ].map((bgCol) {
                                return GestureDetector(
                                  onTap: () => notifier.updateElement(
                                    selected.id,
                                    (e) =>
                                        e.copyWith(textBackgroundColor: bgCol),
                                  ),
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: Color(bgCol),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: lovio.border),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.animation_rounded,
              title: 'Entrance & Transform',
              child: Column(
                children: [
                  _buildElementAnimationControls(lovio, selected, notifier),
                  const SizedBox(height: 6),
                  _buildRotationSliderRow(lovio, selected, notifier),
                  const SizedBox(height: 8),
                  _buildElementActionsRow(lovio, selected, notifier),
                ],
              ),
            ),
          ] else ...[
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.text_fields_rounded,
              title: 'Card Typography',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tap any text on the card to customize fonts, colors, spacing, and alignment ✨',
                    style: AppTextStyles.bodySmall(
                      color: lovio.textSecondary.withOpacity(0.85),
                    ),
                  ),
                  if (textElements.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: textElements.map((elem) {
                          final snippet = (elem.text ?? '').trim();
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ActionChip(
                              avatar: Icon(Icons.edit_rounded,
                                  size: 13.5, color: lovio.accent),
                              label: Text(
                                snippet.isEmpty
                                    ? 'Text Item'
                                    : (snippet.length > 22
                                        ? '${snippet.substring(0, 22)}…'
                                        : snippet),
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              onPressed: () => notifier.selectElement(elem.id),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickBackgroundPhoto() async {
    if (_isPickingImage) return;
    _isPickingImage = true;
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
        maxHeight: 1400,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final base64String = base64Encode(bytes);
        final mimeType = image.path.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        final dataUri = 'data:$mimeType;base64,$base64String';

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
        if (mounted) {
          HapticFeedback.lightImpact();
          BackgroundCustomizationSheet.show(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick background photo: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isPickingImage = false;
    }
  }

  // 2. Background, Atmospheric Themes, Live Animation & Surface Lighting Panel
  Widget _buildBackgroundPanel(LovioColors lovio) {
    final notifier = ref.read(pageEditorProvider.notifier);
    final doc = ref.watch(pageEditorProvider).document;
    final bg = doc.background;
    final hasCustomEffects = bg.hasBackgroundImage ||
        bg.blurSigma > 0.1 ||
        bg.imageOpacity < 0.99 ||
        bg.ambientGlowIntensity > 0.55;

    (IconData icon, Color tint, String title) effectMeta(
        BackgroundAnimationEffect eff) {
      switch (eff) {
        case BackgroundAnimationEffect.none:
          return (Icons.layers_clear_rounded, const Color(0xFF64748B), 'None');
        case BackgroundAnimationEffect.floatingPetals:
          return (Icons.spa_rounded, const Color(0xFFEC4899), 'Petals');
        case BackgroundAnimationEffect.rosePetalDrift:
          return (Icons.local_florist_rounded, const Color(0xFFE11D48), 'Rose Drift');
        case BackgroundAnimationEffect.starryNight:
          return (Icons.nights_stay_rounded, const Color(0xFF6366F1), 'Starlight');
        case BackgroundAnimationEffect.pulsatingHearts:
          return (Icons.favorite_rounded, const Color(0xFFF43F5E), 'Hearts');
        case BackgroundAnimationEffect.glowingParticles:
          return (Icons.auto_awesome_rounded, const Color(0xFFF59E0B), 'Sparkles');
        case BackgroundAnimationEffect.softGlow:
          return (Icons.flare_rounded, const Color(0xFFA855F7), 'Aura');
        case BackgroundAnimationEffect.auroraWaves:
          return (Icons.waves_rounded, const Color(0xFF06B6D4), 'Aurora');
        case BackgroundAnimationEffect.floatingBubbles:
          return (Icons.bubble_chart_rounded, const Color(0xFF38BDF8), 'Bubbles');
        case BackgroundAnimationEffect.confettiCelebration:
          return (Icons.celebration_rounded, const Color(0xFFF97316), 'Confetti');
        case BackgroundAnimationEffect.snowfallRomance:
          return (Icons.ac_unit_rounded, const Color(0xFF60A5FA), 'Snowfall');
        case BackgroundAnimationEffect.firefliesMagic:
          return (Icons.tips_and_updates_rounded, const Color(0xFF10B981), 'Fireflies');
        case BackgroundAnimationEffect.bokehShimmer:
          return (Icons.blur_circular_rounded, const Color(0xFF8B5CF6), 'Bokeh');
      }
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Quick Actions: Photo Backdrop + Fine-tune Sheet
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pickBackgroundPhoto,
                  icon: Icon(
                    bg.hasBackgroundImage
                        ? Icons.change_circle_rounded
                        : Icons.add_photo_alternate_rounded,
                    size: 16,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      bg.hasBackgroundImage ? 'Replace Photo' : 'Gallery Photo',
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: lovio.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => BackgroundCustomizationSheet.show(context),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      hasCustomEffects ? 'Blur & Crop •' : 'Blur & Crop',
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: lovio.accent,
                    side: BorderSide(color: lovio.accent.withOpacity(0.65)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              if (bg.hasBackgroundImage) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Remove Background Photo',
                  onPressed: () => notifier.removeBackgroundImage(),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded,
                      size: 19, color: Colors.red),
                ),
              ] else if (bg.blurSigma > 0.1) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Reset Background',
                  onPressed: () => notifier.resetBackground(),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.refresh_rounded,
                      size: 19, color: lovio.textSecondary),
                ),
              ],
            ],
          ),

          const SizedBox(height: 10),

          // Section 1: Atmospheric Themes (Sync with Surprise Screen)
          _buildSheetSectionCard(
            lovio: lovio,
            icon: Icons.palette_rounded,
            title: 'Romantic & Cosmic Backdrops',
            child: SizedBox(
              height: 62,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  ..._gradientPresets.map((preset) {
                    final isCurr = bg.type != PageBackgroundType.solid &&
                        bg.gradientColors.length >= 2 &&
                        bg.gradientColors[0] == preset.colors[0];
                    final isDarkBg =
                        Color(preset.colors.first).computeLuminance() < 0.45;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notifier.setBackground(
                          bg.copyWith(
                            type: PageBackgroundType.gradient,
                            gradientColors: preset.colors,
                            ambientGlowIntensity: isDarkBg
                                ? math.max(bg.ambientGlowIntensity, 0.72)
                                : bg.ambientGlowIntensity,
                            backgroundOverlayStyle: isDarkBg &&
                                    bg.backgroundOverlayStyle == 'none'
                                ? 'starlightHalo'
                                : bg.backgroundOverlayStyle,
                          ),
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 84,
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          gradient: preset.gradient,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurr
                                ? lovio.accent
                                : (isDarkBg
                                    ? Colors.white.withOpacity(0.28)
                                    : lovio.border),
                            width: isCurr ? 2.4 : 1,
                          ),
                          boxShadow: isCurr ? lovio.glow : AppShadows.softCard,
                        ),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            preset.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                              color: isDarkBg
                                  ? Colors.white
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  ..._solidPalette.map((col) {
                    final isCurr = bg.type == PageBackgroundType.solid &&
                        bg.solidColor == col;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notifier.setBackground(
                          bg.copyWith(
                            type: PageBackgroundType.solid,
                            solidColor: col,
                          ),
                        );
                      },
                      child: Container(
                        width: 46,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: Color(col),
                          border: Border.all(
                            color: isCurr ? lovio.accent : lovio.border,
                            width: isCurr ? 2.4 : 1.2,
                          ),
                          boxShadow: AppShadows.softCard,
                        ),
                        child: isCurr
                            ? Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: Color(col).computeLuminance() < 0.45
                                    ? Colors.white
                                    : lovio.accent,
                              )
                            : null,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Section 2: Modern Live Animation Tiles + Motion Speed
          _buildSheetSectionCard(
            lovio: lovio,
            icon: Icons.motion_photos_on_rounded,
            title: 'Live Animation',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: lovio.accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${bg.animationSpeed.toStringAsFixed(1)}x speed',
                style: AppTextStyles.labelSmall(color: lovio.accent)
                    .copyWith(fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 66,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: BackgroundAnimationEffect.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final eff = BackgroundAnimationEffect.values[idx];
                      final isSelected = bg.animationEffect == eff;
                      final meta = effectMeta(eff);
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          notifier.setBackground(
                              bg.copyWith(animationEffect: eff));
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 170),
                          width: 68,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: isSelected ? lovio.primaryGradient : null,
                            color: isSelected ? null : lovio.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : lovio.border,
                            ),
                            boxShadow: isSelected ? lovio.glow : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.white.withOpacity(0.22)
                                      : meta.$2.withOpacity(0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  meta.$1,
                                  size: 16,
                                  color: isSelected ? Colors.white : meta.$2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                meta.$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : lovio.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (bg.animationEffect != BackgroundAnimationEffect.none)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Icon(Icons.speed_rounded,
                            size: 15, color: lovio.textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          'Motion Pace',
                          style: AppTextStyles.labelSmall(
                              color: lovio.textSecondary),
                        ),
                        Expanded(
                          child: Slider(
                            value: bg.animationSpeed.clamp(0.5, 2.0),
                            min: 0.5,
                            max: 2.0,
                            divisions: 6,
                            activeColor: lovio.accent,
                            onChangeStart: (_) =>
                                notifier.pushHistoryCheckpoint(),
                            onChanged: (v) => notifier.updateBackgroundLive(
                              bg.copyWith(animationSpeed: v),
                            ),
                            onChangeEnd: (_) => notifier.saveDraft(),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Section 3: Surface Lighting, Glow Aura & Effects
          _buildSheetSectionCard(
            lovio: lovio,
            icon: Icons.auto_awesome_rounded,
            title: 'Effects & Ambient Lighting',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      for (final item in const [
                        ('softSilk', 'Soft Silk', Icons.gradient_rounded),
                        (
                          'romanticAura',
                          'Romantic Aura',
                          Icons.favorite_rounded
                        ),
                        (
                          'starlightHalo',
                          'Starlight Halo',
                          Icons.auto_awesome_rounded
                        ),
                        ('goldenRim', 'Golden Rim', Icons.wb_sunny_rounded),
                        ('frostedVignette', 'Vignette', Icons.vignette_rounded),
                        ('none', 'Clean', Icons.layers_clear_rounded),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.setBackground(
                                bg.copyWith(backgroundOverlayStyle: item.$1),
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                gradient: bg.backgroundOverlayStyle == item.$1
                                    ? lovio.primaryGradient
                                    : null,
                                color: bg.backgroundOverlayStyle == item.$1
                                    ? null
                                    : lovio.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: bg.backgroundOverlayStyle == item.$1
                                      ? Colors.transparent
                                      : lovio.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item.$3,
                                    size: 13.5,
                                    color: bg.backgroundOverlayStyle == item.$1
                                        ? Colors.white
                                        : lovio.accent,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    item.$2,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          bg.backgroundOverlayStyle == item.$1
                                              ? Colors.white
                                              : lovio.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.light_mode_rounded,
                        size: 15, color: lovio.accent),
                    const SizedBox(width: 6),
                    Text(
                      'Glow',
                      style:
                          AppTextStyles.labelSmall(color: lovio.textSecondary),
                    ),
                    Expanded(
                      child: Slider(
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
                    ),
                    Text(
                      '${(bg.ambientGlowIntensity * 100).round()}%',
                      style: AppTextStyles.labelSmall(color: lovio.accent),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.blur_on_rounded,
                        size: 15, color: lovio.textSecondary),
                    const SizedBox(width: 6),
                    Text(
                      'Soft Blur',
                      style:
                          AppTextStyles.labelSmall(color: lovio.textSecondary),
                    ),
                    Expanded(
                      child: Slider(
                        value: bg.blurSigma.clamp(0.0, 20.0),
                        min: 0.0,
                        max: 20.0,
                        activeColor: lovio.accent,
                        onChangeStart: (_) => notifier.pushHistoryCheckpoint(),
                        onChanged: (val) => notifier.updateBackgroundLive(
                          bg.copyWith(blurSigma: val),
                        ),
                        onChangeEnd: (_) => notifier.saveDraft(),
                      ),
                    ),
                    Text(
                      bg.blurSigma.toStringAsFixed(0),
                      style: AppTextStyles.labelSmall(color: lovio.accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 3. Photos Panel
  Widget _buildPhotosPanel(LovioColors lovio, PageElementModel? selected) {
    final notifier = ref.read(pageEditorProvider.notifier);
    final doc = ref.watch(pageEditorProvider).document;
    final isPhotoSelected =
        selected != null && selected.type == PageElementType.photo;
    final photoElements =
        doc.elements.where((e) => e.type == PageElementType.photo).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isPhotoSelected) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _pickImage(targetElement: selected),
                    icon: const Icon(Icons.change_circle_rounded, size: 17),
                    label: const Text('Change Photo',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: lovio.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _addNewPhoto,
                    icon: const Icon(Icons.add_photo_alternate_rounded,
                        size: 17),
                    label: const Text('Add Another',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: lovio.accent,
                      side: BorderSide(color: lovio.accent.withOpacity(0.65)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ] else ...[
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.add_photo_alternate_rounded,
                        size: 18),
                    label: const Text('Select Photo from Gallery',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: lovio.accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (isPhotoSelected) ...[
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.filter_frames_rounded,
              title: 'Photo Frame & Shape (17 Options)',
              trailing: TextButton.icon(
                onPressed: () => _showPhotoShapeSheet(selected),
                icon: const Icon(Icons.grid_view_rounded, size: 13.5),
                label: const Text('View All', style: TextStyle(fontSize: 11)),
                style: TextButton.styleFrom(
                  foregroundColor: lovio.accent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: PhotoShape.values.map((shape) {
                    final isCurr = selected.photoShape == shape;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        avatar: Icon(
                          _getPhotoShapeIcon(shape),
                          size: 14,
                          color: isCurr ? lovio.accent : lovio.textSecondary,
                        ),
                        label: Text(shape.label,
                            style: const TextStyle(fontSize: 11)),
                        selected: isCurr,
                        selectedColor: lovio.accent.withOpacity(0.18),
                        onSelected: (_) {
                          notifier.updateElement(
                            selected.id,
                            (e) => e.copyWith(photoShape: shape),
                          );
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.border_style_rounded,
              title: 'Frame Border & Color',
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: lovio.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${selected.borderWidth.round()}px',
                  style: AppTextStyles.labelSmall(color: lovio.accent)
                      .copyWith(fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Border',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary),
                      ),
                      Expanded(
                        child: Slider(
                          value: selected.borderWidth.clamp(0.0, 14.0),
                          min: 0.0,
                          max: 14.0,
                          divisions: 14,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (val) {
                            notifier.updateElementLive(
                              selected.id,
                              (e) => e.copyWith(borderWidth: val),
                            );
                          },
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Color',
                          style: AppTextStyles.labelSmall(
                              color: lovio.textSecondary)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _textColors.map((color) {
                              final isSel = selected.borderColor == color;
                              return GestureDetector(
                                onTap: () {
                                  notifier.updateElement(
                                    selected.id,
                                    (e) => e.copyWith(borderColor: color),
                                  );
                                },
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  margin: const EdgeInsets.only(right: 7),
                                  decoration: BoxDecoration(
                                    color: Color(color),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          isSel ? lovio.accent : lovio.border,
                                      width: isSel ? 2.5 : 1,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.crop_rounded,
              title: 'Crop, Zoom & Framing',
              trailing: TextButton(
                onPressed: () {
                  notifier.updateElement(
                    selected.id,
                    (e) => e.copyWith(
                      imageScale: 1.0,
                      imageOffsetX: 0.0,
                      imageOffsetY: 0.0,
                      imageFit: 'cover',
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: lovio.accent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Reset', style: TextStyle(fontSize: 11)),
              ),
              child: Column(
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ChoiceChip(
                        label: const Text('Fill Frame',
                            style: TextStyle(fontSize: 11)),
                        selected: selected.imageFit != 'contain',
                        selectedColor: lovio.accent.withOpacity(0.18),
                        onSelected: (_) => notifier.updateElement(
                          selected.id,
                          (e) => e.copyWith(imageFit: 'cover'),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Fit Full',
                            style: TextStyle(fontSize: 11)),
                        selected: selected.imageFit == 'contain',
                        selectedColor: lovio.accent.withOpacity(0.18),
                        onSelected: (_) => notifier.updateElement(
                          selected.id,
                          (e) => e.copyWith(imageFit: 'contain'),
                        ),
                      ),
                      Text(
                        '${selected.imageScale.toStringAsFixed(1)}x',
                        style: AppTextStyles.labelSmall(color: lovio.accent)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Zoom',
                          style: AppTextStyles.labelSmall(
                              color: lovio.textSecondary)),
                      Expanded(
                        child: Slider(
                          value: selected.imageScale.clamp(1.0, 2.5),
                          min: 1.0,
                          max: 2.5,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (v) => notifier.updateElementLive(
                            selected.id,
                            (e) => e.copyWith(imageScale: v),
                          ),
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Pan X',
                          style: AppTextStyles.labelSmall(
                              color: lovio.textSecondary)),
                      Expanded(
                        child: Slider(
                          value: selected.imageOffsetX.clamp(-1.0, 1.0),
                          min: -1.0,
                          max: 1.0,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (v) => notifier.updateElementLive(
                            selected.id,
                            (e) => e.copyWith(imageOffsetX: v),
                          ),
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text('Pan Y',
                          style: AppTextStyles.labelSmall(
                              color: lovio.textSecondary)),
                      Expanded(
                        child: Slider(
                          value: selected.imageOffsetY.clamp(-1.0, 1.0),
                          min: -1.0,
                          max: 1.0,
                          activeColor: lovio.accent,
                          onChangeStart: (_) =>
                              notifier.pushHistoryCheckpoint(),
                          onChanged: (v) => notifier.updateElementLive(
                            selected.id,
                            (e) => e.copyWith(imageOffsetY: v),
                          ),
                          onChangeEnd: (_) => notifier.saveDraft(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.animation_rounded,
              title: 'Entrance, Size & Rotation',
              child: Column(
                children: [
                  _buildElementAnimationControls(lovio, selected, notifier),
                  const SizedBox(height: 6),
                  _buildScaleSliderRow(lovio, selected, notifier),
                  const SizedBox(height: 6),
                  _buildRotationSliderRow(lovio, selected, notifier),
                  const SizedBox(height: 8),
                  _buildElementActionsRow(lovio, selected, notifier),
                ],
              ),
            ),
          ] else ...[
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.photo_size_select_actual_rounded,
              title: 'Photo Frames & Styling',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add a photo or tap any photo on your card to switch between 17 creative frames, borders, and sizes ✨',
                    style: AppTextStyles.bodySmall(
                      color: lovio.textSecondary.withOpacity(0.85),
                    ),
                  ),
                  if (photoElements.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (int i = 0; i < photoElements.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                avatar: Icon(Icons.photo_rounded,
                                    size: 14, color: lovio.accent),
                                label: Text(
                                  'Photo ${i + 1} (${photoElements[i].photoShape.label})',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                ),
                                onPressed: () => notifier
                                    .selectElement(photoElements[i].id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 4. Stickers Panel (Modern category tabs + comfortable grid/wrap tray)
  Widget _buildStickersPanel(LovioColors lovio, PageElementModel? selected) {
    final notifier = ref.read(pageEditorProvider.notifier);
    final isStickerSelected =
        selected != null && selected.type == PageElementType.sticker;
    final categorySymbols = _stickerCategories[_selectedStickerCategory] ??
        _stickerCategories.values.first;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isStickerSelected) ...[
            _buildSheetSectionCard(
              lovio: lovio,
              icon: Icons.auto_awesome_motion_rounded,
              title: 'Selected Sticker Motion & Transform',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: StickerAnimationEffect.values.map((eff) {
                        final isCurr = selected.stickerAnimation == eff;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(eff.label,
                                style: const TextStyle(fontSize: 11)),
                            selected: isCurr,
                            selectedColor: lovio.accent.withOpacity(0.2),
                            onSelected: (_) {
                              notifier.updateElement(
                                selected.id,
                                (e) => e.copyWith(stickerAnimation: eff),
                              );
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildElementAnimationControls(lovio, selected, notifier),
                  const SizedBox(height: 6),
                  _buildScaleSliderRow(lovio, selected, notifier),
                  const SizedBox(height: 6),
                  _buildRotationSliderRow(lovio, selected, notifier),
                  const SizedBox(height: 8),
                  _buildElementActionsRow(lovio, selected, notifier),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          _buildSheetSectionCard(
            lovio: lovio,
            icon: Icons.auto_awesome_rounded,
            title: 'Stickers & Decorations',
            trailing: Text(
              _selectedStickerCategory,
              style: AppTextStyles.labelSmall(color: lovio.accent)
                  .copyWith(fontSize: 10, fontWeight: FontWeight.w700),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: _stickerCategories.keys.map((cat) {
                      final isCurr = cat == _selectedStickerCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label:
                              Text(cat, style: const TextStyle(fontSize: 11)),
                          selected: isCurr,
                          selectedColor: lovio.accent.withOpacity(0.18),
                          onSelected: (_) =>
                              setState(() => _selectedStickerCategory = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categorySymbols.map((symbol) {
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        notifier.addSticker(symbol);
                        setState(() => _elementToolMode = _ElementToolMode.style);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: lovio.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: lovio.border),
                          boxShadow: AppShadows.softCard,
                        ),
                        child: Text(symbol, style: const TextStyle(fontSize: 24)),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 5. Layers Panel (Accessible from Left Side Panel)
  Widget _buildLayersPanel(LovioColors lovio, PageElementModel? selected) {
    final notifier = ref.read(pageEditorProvider.notifier);
    final doc = ref.watch(pageEditorProvider).document;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: _buildSheetSectionCard(
        lovio: lovio,
        icon: Icons.layers_rounded,
        title: 'Canvas Layers (${doc.elements.length})',
        trailing: doc.elements.isNotEmpty
            ? TextButton.icon(
                onPressed: () => _confirmClearCanvas(notifier, lovio),
                icon: const Icon(Icons.delete_sweep_rounded,
                    size: 15, color: Colors.red),
                label: const Text('Clear All',
                    style: TextStyle(color: Colors.red, fontSize: 11.5)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              )
            : null,
        child: doc.elements.isEmpty
            ? Container(
                padding: const EdgeInsets.all(14),
                alignment: Alignment.center,
                child: Text(
                  PageEditorAssets.emptyLayersHint,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall(color: lovio.textSecondary),
                ),
              )
            : Column(
                children: doc.elements.reversed.map((elem) {
                  final isSelected = elem.id == selected?.id;
                  String typeLabel = 'Element';
                  IconData typeIcon = Icons.widgets_rounded;
                  String previewText = '';

                  if (elem.type == PageElementType.text) {
                    typeLabel = 'Text';
                    typeIcon = Icons.title_rounded;
                    previewText = elem.text ?? '';
                  } else if (elem.type == PageElementType.photo) {
                    typeLabel = 'Photo';
                    typeIcon = Icons.photo_rounded;
                    previewText = elem.photoShape.label;
                  } else if (elem.type == PageElementType.sticker) {
                    typeLabel = 'Sticker';
                    typeIcon = Icons.auto_awesome_rounded;
                    previewText = elem.stickerSymbol ?? '❤️';
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? lovio.accent.withOpacity(0.10)
                          : lovio.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? lovio.accent : lovio.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => notifier.selectElement(elem.id),
                            borderRadius: BorderRadius.circular(10),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: lovio.accent.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(typeIcon,
                                      size: 16,
                                      color: isSelected
                                          ? lovio.accent
                                          : lovio.textSecondary),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        typeLabel,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? lovio.accent
                                              : lovio.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        previewText.isEmpty
                                            ? 'Untitled'
                                            : previewText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.labelSmall(
                                            color: lovio.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Bring to Front',
                          child: InkWell(
                            onTap: () => notifier.bringToFront(elem.id),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: lovio.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: lovio.border),
                              ),
                              child: const Icon(Icons.arrow_upward_rounded,
                                  size: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Send to Back',
                          child: InkWell(
                            onTap: () => notifier.sendToBack(elem.id),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: lovio.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: lovio.border),
                              ),
                              child: const Icon(Icons.arrow_downward_rounded,
                                  size: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Duplicate',
                          child: InkWell(
                            onTap: () => notifier.duplicateElement(elem.id),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: lovio.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: lovio.border),
                              ),
                              child: const Icon(Icons.copy_rounded, size: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Delete',
                          child: InkWell(
                            onTap: () => notifier.deleteElement(elem.id),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.delete_outline_rounded,
                                  size: 14, color: Colors.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }
}

/// Interactive Logical-Coordinate Card Stage (360 × logicalHeight scaled to screen).
///
/// Renders background + elements identically to [LovioLogicalCardLayer], while
/// hosting high-FPS element manipulation, magnetic snapping guides, and unclipped
/// corner handles above all layers so nothing ever shifts, stretches, or clips.
class _EditableCanvasStage extends StatefulWidget {
  final PageDocument document;
  final double logicalHeight;
  final double displayScale;
  final String? selectedElementId;
  final ValueNotifier<_SmartGuides> guidesNotifier;
  final ValueNotifier<_LiveStatusBadge?> liveBadgeNotifier;
  final bool isInteractingWithElement;
  final bool alwaysShowSafeBounds;
  final ValueChanged<bool> onInteractionChange;
  final ValueChanged<String> onSelect;
  final VoidCallback onDeselect;
  final ValueChanged<String> onDelete;
  final ValueChanged<PageElementModel> onQuickEdit;
  final void Function(
    String id, {
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) onCommitTransform;

  const _EditableCanvasStage({
    required this.document,
    required this.logicalHeight,
    required this.displayScale,
    required this.selectedElementId,
    required this.guidesNotifier,
    required this.liveBadgeNotifier,
    required this.isInteractingWithElement,
    this.alwaysShowSafeBounds = false,
    required this.onInteractionChange,
    required this.onSelect,
    required this.onDeselect,
    required this.onDelete,
    required this.onQuickEdit,
    required this.onCommitTransform,
  });

  @override
  State<_EditableCanvasStage> createState() => _EditableCanvasStageState();
}

class _EditableCanvasStageState extends State<_EditableCanvasStage> {
  final Map<String, GlobalKey> _elementKeys = {};
  final ValueNotifier<int> _liveTick = ValueNotifier(0);

  String? _activeGestureElementId;
  double _liveX = 0;
  double _liveY = 0;
  double _liveScale = 1.0;
  double _liveRotation = 0.0;

  // Single-finger drag state (in screen pixels -> divided by displayScale)
  double _dragStartFingerX = 0;
  double _dragStartFingerY = 0;
  double _dragStartLogicalX = 0;
  double _dragStartLogicalY = 0;

  // Two-finger pinch & twist tracking
  int _lastPointerCount = 0;
  double _pinchStartScale = 1.0;
  double _pinchStartRotation = 0.0;
  double _gestureStartScaleRatio = 1.0;
  double _gestureStartRotationDelta = 0.0;

  // Handle tracking (in global screen coordinates)
  Offset _elementCenterGlobal = Offset.zero;
  double _resizeStartDistance = 1.0;
  double _resizeStartScale = 1.0;
  double _rotateStartAngle = 0.0;
  double _rotateStartElemAngle = 0.0;

  bool _wasSnappedX = false;
  bool _wasSnappedY = false;
  DateTime? _lastTapTime;
  String? _lastTappedElementId;

  void _handleElementTap(PageElementModel elem) {
    final now = DateTime.now();
    if (_lastTappedElementId == elem.id &&
        _lastTapTime != null &&
        now.difference(_lastTapTime!) < const Duration(milliseconds: 320)) {
      _lastTapTime = null;
      _lastTappedElementId = null;
      widget.onQuickEdit(elem);
    } else {
      _lastTapTime = now;
      _lastTappedElementId = elem.id;
      widget.onSelect(elem.id);
    }
  }

  @override
  void dispose() {
    _liveTick.dispose();
    super.dispose();
  }

  GlobalKey _keyForElement(String id) {
    return _elementKeys.putIfAbsent(id, () => GlobalKey());
  }

  Size _getBaseSize(PageElementModel elem) {
    final key = _elementKeys[elem.id];
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.size;
    }
    return CardCanvasSpec.measureLogicalElementSize(
      elem,
      widget.document.background,
    );
  }

  Offset? _getElementCenterGlobal(String id) {
    final key = _elementKeys[id];
    final box = key?.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return null;
  }

  (double, double) _computeSnappedPosition(
    PageElementModel dragged,
    double rawX,
    double rawY,
  ) {
    final baseSize = _getBaseSize(dragged);
    final elemW = baseSize.width;
    final elemH = baseSize.height;
    final visW = elemW * _liveScale;
    final visH = elemH * _liveScale;

    final centerOffsetX = elemW / 2;
    final centerOffsetY = elemH / 2;
    final visHalfW = visW / 2;
    final visHalfH = visH / 2;

    double snappedX = rawX;
    double snappedY = rawY;

    final rawCenterX = rawX + centerOffsetX;
    final rawCenterY = rawY + centerOffsetY;
    final rawVisLeft = rawCenterX - visHalfW;
    final rawVisRight = rawCenterX + visHalfW;
    final rawVisTop = rawCenterY - visHalfH;
    final rawVisBottom = rawCenterY + visHalfH;

    const double snapThreshold = 6.5;
    AlignmentGuideLine? newVGuide;
    AlignmentGuideLine? newHGuide;

    // 1. Canvas Horizontal Center & Safe Margins
    const double canvasCenterX = CardCanvasSpec.logicalWidth / 2;
    const double leftMargin = CardCanvasSpec.safeMargin;
    const double rightMargin =
        CardCanvasSpec.logicalWidth - CardCanvasSpec.safeMargin;

    if ((rawCenterX - canvasCenterX).abs() <= snapThreshold) {
      snappedX = canvasCenterX - centerOffsetX;
      newVGuide = const AlignmentGuideLine(
        position: canvasCenterX,
        isVertical: true,
        label: 'Center',
      );
    } else if ((rawVisLeft - leftMargin).abs() <= snapThreshold) {
      snappedX = leftMargin + visHalfW - centerOffsetX;
      newVGuide = const AlignmentGuideLine(
        position: leftMargin,
        isVertical: true,
        label: 'Safe Left',
      );
    } else if ((rawVisRight - rightMargin).abs() <= snapThreshold) {
      snappedX = rightMargin - visHalfW - centerOffsetX;
      newVGuide = const AlignmentGuideLine(
        position: rightMargin,
        isVertical: true,
        label: 'Safe Right',
      );
    }

    // 2. Canvas Vertical Middle & Safe Margins
    final double canvasCenterY = widget.logicalHeight / 2;
    const double topMargin = CardCanvasSpec.safeMargin;
    final double bottomMargin =
        widget.logicalHeight - CardCanvasSpec.safeMargin;

    if ((rawCenterY - canvasCenterY).abs() <= snapThreshold) {
      snappedY = canvasCenterY - centerOffsetY;
      newHGuide = AlignmentGuideLine(
        position: canvasCenterY,
        isVertical: false,
        label: 'Middle',
      );
    } else if ((rawVisTop - topMargin).abs() <= snapThreshold) {
      snappedY = topMargin + visHalfH - centerOffsetY;
      newHGuide = const AlignmentGuideLine(
        position: topMargin,
        isVertical: false,
        label: 'Safe Top',
      );
    } else if ((rawVisBottom - bottomMargin).abs() <= snapThreshold) {
      snappedY = bottomMargin - visHalfH - centerOffsetY;
      newHGuide = AlignmentGuideLine(
        position: bottomMargin,
        isVertical: false,
        label: 'Safe Bottom',
      );
    }

    // 3. Element-to-Element Magnetic Alignment (Skip dragged element itself!)
    for (final other in widget.document.elements) {
      if (other.id == dragged.id) continue;
      final otherBase = _getBaseSize(other);
      final otherCenterX = other.x + otherBase.width / 2;
      final otherCenterY = other.y + otherBase.height / 2;
      final otherVisLeft = otherCenterX - (otherBase.width * other.scale) / 2;
      final otherVisTop = otherCenterY - (otherBase.height * other.scale) / 2;

      if (newVGuide == null) {
        if ((rawCenterX - otherCenterX).abs() <= snapThreshold) {
          snappedX = otherCenterX - centerOffsetX;
          newVGuide = AlignmentGuideLine(
            position: otherCenterX,
            isVertical: true,
            label: 'Aligned Center',
          );
        } else if ((rawVisLeft - otherVisLeft).abs() <= snapThreshold) {
          snappedX = otherVisLeft + visHalfW - centerOffsetX;
          newVGuide = AlignmentGuideLine(
            position: otherVisLeft,
            isVertical: true,
            label: 'Aligned Left',
          );
        }
      }

      if (newHGuide == null) {
        if ((rawCenterY - otherCenterY).abs() <= snapThreshold) {
          snappedY = otherCenterY - centerOffsetY;
          newHGuide = AlignmentGuideLine(
            position: otherCenterY,
            isVertical: false,
            label: 'Aligned Middle',
          );
        } else if ((rawVisTop - otherVisTop).abs() <= snapThreshold) {
          snappedY = otherVisTop + visHalfH - centerOffsetY;
          newHGuide = AlignmentGuideLine(
            position: otherVisTop,
            isVertical: false,
            label: 'Aligned Top',
          );
        }
      }
    }

    if (newVGuide != null && !_wasSnappedX) {
      HapticFeedback.selectionClick();
    }
    if (newHGuide != null && !_wasSnappedY) {
      HapticFeedback.selectionClick();
    }
    _wasSnappedX = newVGuide != null;
    _wasSnappedY = newHGuide != null;

    widget.guidesNotifier.value = _SmartGuides(
      vertical: newVGuide,
      horizontal: newHGuide,
      showSafeBounds: true,
    );

    return (snappedX, snappedY);
  }

  void _beginDragOrPinch(PageElementModel elem, ScaleStartDetails details) {
    widget.onSelect(elem.id);
    widget.onInteractionChange(true);
    _activeGestureElementId = elem.id;
    _liveX = elem.x;
    _liveY = elem.y;
    _liveScale = elem.scale;
    _liveRotation = elem.rotation;
    _lastPointerCount = details.pointerCount;
    _dragStartFingerX = details.focalPoint.dx;
    _dragStartFingerY = details.focalPoint.dy;
    _dragStartLogicalX = elem.x;
    _dragStartLogicalY = elem.y;
    _pinchStartScale = elem.scale;
    _pinchStartRotation = elem.rotation;
    _gestureStartScaleRatio = 1.0;
    _gestureStartRotationDelta = 0.0;
    _wasSnappedX = false;
    _wasSnappedY = false;
    widget.guidesNotifier.value = const _SmartGuides(showSafeBounds: true);
    _liveTick.value++;
  }

  void _updateDragOrPinch(PageElementModel elem, ScaleUpdateDetails details) {
    if (_activeGestureElementId != elem.id) return;

    if (details.pointerCount > 1) {
      if (_lastPointerCount <= 1) {
        _lastPointerCount = details.pointerCount;
        _pinchStartScale = _liveScale;
        _pinchStartRotation = _liveRotation;
        _gestureStartScaleRatio = details.scale;
        _gestureStartRotationDelta = details.rotation;
        return;
      }
      _lastPointerCount = details.pointerCount;
      final scaleRatio = details.scale / _gestureStartScaleRatio;
      _liveScale = (_pinchStartScale * scaleRatio).clamp(0.25, 4.0);
      final rotDelta = details.rotation - _gestureStartRotationDelta;
      _liveRotation = (_pinchStartRotation + rotDelta) % (2 * math.pi);
      widget.liveBadgeNotifier.value =
          _LiveStatusBadge('${(_liveScale * 100).round()}%');
      _liveTick.value++;
    } else {
      if (_lastPointerCount > 1) {
        _lastPointerCount = 1;
        _dragStartFingerX = details.focalPoint.dx;
        _dragStartFingerY = details.focalPoint.dy;
        _dragStartLogicalX = _liveX;
        _dragStartLogicalY = _liveY;
        return;
      }
      _lastPointerCount = 1;

      final logicalDx =
          (details.focalPoint.dx - _dragStartFingerX) / widget.displayScale;
      final logicalDy =
          (details.focalPoint.dy - _dragStartFingerY) / widget.displayScale;

      final baseSize = _getBaseSize(elem);
      final minX = -baseSize.width * 0.45;
      final maxX = CardCanvasSpec.logicalWidth - baseSize.width * 0.55;
      final minY = -baseSize.height * 0.45;
      final maxY = widget.logicalHeight - baseSize.height * 0.55;

      final rawX = (_dragStartLogicalX + logicalDx).clamp(minX, maxX);
      final rawY = (_dragStartLogicalY + logicalDy).clamp(minY, maxY);

      final (snappedX, snappedY) = _computeSnappedPosition(elem, rawX, rawY);
      _liveX = snappedX;
      _liveY = snappedY;
      _liveTick.value++;
    }
  }

  void _endDragOrPinch(PageElementModel elem) {
    if (_activeGestureElementId != elem.id) return;
    final committedX = _liveX;
    final committedY = _liveY;
    final committedScale = _liveScale;
    final committedRot = _liveRotation;

    _activeGestureElementId = null;
    widget.onInteractionChange(false);
    widget.guidesNotifier.value =
        _SmartGuides(showSafeBounds: widget.alwaysShowSafeBounds);
    widget.liveBadgeNotifier.value = null;

    widget.onCommitTransform(
      elem.id,
      x: committedX,
      y: committedY,
      scale: committedScale,
      rotation: committedRot,
    );
    _liveTick.value++;
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final bg = widget.document.background;
    const double stageBleed = 32.0;
    final scaledW =
        (CardCanvasSpec.logicalWidth + stageBleed * 2) * widget.displayScale;
    final scaledH =
        (widget.logicalHeight + stageBleed * 2) * widget.displayScale;
    final needsScroll =
        widget.logicalHeight > CardCanvasSpec.logicalHeight + 1.0;

    final selectedElem = widget.selectedElementId == null
        ? null
        : widget.document.elements.cast<PageElementModel?>().firstWhere(
              (e) => e?.id == widget.selectedElementId,
              orElse: () => null,
            );

    return ValueListenableBuilder<int>(
      valueListenable: _liveTick,
      builder: (context, _, __) {
        final stageStack = SizedBox(
          width: CardCanvasSpec.logicalWidth + stageBleed * 2,
          height: widget.logicalHeight + stageBleed * 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 1. Clipped Card Surface (Exact card boundary preview)
              Positioned(
                left: stageBleed,
                top: stageBleed,
                width: CardCanvasSpec.logicalWidth,
                height: widget.logicalHeight,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: AppShadows.floating,
                    border: Border.all(
                      color: lovio.accent.withOpacity(0.28),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: PageAnimatedBackground(
                            config: bg,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                      ...widget.document.elements.map((elem) {
                        final isInteractingThis =
                            _activeGestureElementId == elem.id;
                        final x = isInteractingThis ? _liveX : elem.x;
                        final y = isInteractingThis ? _liveY : elem.y;
                        final scale =
                            isInteractingThis ? _liveScale : elem.scale;
                        final rot =
                            isInteractingThis ? _liveRotation : elem.rotation;

                        return Positioned(
                          key: ValueKey('elem_${elem.id}'),
                          left: x,
                          top: y,
                          child: Transform.rotate(
                            angle: rot,
                            child: Transform.scale(
                              scale: scale,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _handleElementTap(elem),
                                onScaleStart: (details) =>
                                    _beginDragOrPinch(elem, details),
                                onScaleUpdate: (details) =>
                                    _updateDragOrPinch(elem, details),
                                onScaleEnd: (_) => _endDragOrPinch(elem),
                                child: KeyedSubtree(
                                  key: _keyForElement(elem.id),
                                  child: AnimatedCardElement(
                                    element: elem,
                                    staggerIndex: 0,
                                    animateEntrance: false,
                                    child: CardCanvasSpec.buildElementContent(
                                        elem, bg),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (widget.document.elements.isEmpty)
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.touch_app_rounded,
                                  size: 38,
                                  color: lovio.textSecondary.withOpacity(0.45)),
                              const SizedBox(height: 8),
                              Text(
                                PageEditorAssets.emptyCanvasHint,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodyMedium(
                                  color: lovio.textSecondary.withOpacity(0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 2. Smart Guidelines Overlay (isolated repaint via ValueListenableBuilder)
              Positioned(
                left: stageBleed,
                top: stageBleed,
                width: CardCanvasSpec.logicalWidth,
                height: widget.logicalHeight,
                child: ValueListenableBuilder<_SmartGuides>(
                  valueListenable: widget.guidesNotifier,
                  builder: (context, guides, _) {
                    if (!guides.showSafeBounds &&
                        guides.vertical == null &&
                        guides.horizontal == null) {
                      return const SizedBox.shrink();
                    }
                    return IgnorePointer(
                      child: CustomPaint(
                        painter: SmartGuidePainter(
                          verticalGuide: guides.vertical,
                          horizontalGuide: guides.horizontal,
                          showSafeBounds: guides.showSafeBounds,
                          guideColor: const Color(0xFFE11D48),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 3. Unclipped Selection Frame + Crisp Corner Handles
              if (selectedElem != null)
                _buildSelectionOverlay(selectedElem, lovio, stageBleed),
            ],
          ),
        );

        final fittedCanvas = SizedBox(
          width: scaledW,
          height: scaledH,
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.topLeft,
            child: stageStack,
          ),
        );

        if (needsScroll) {
          return SingleChildScrollView(
            physics: widget.isInteractingWithElement
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            clipBehavior: Clip.none,
            child: fittedCanvas,
          );
        }

        return fittedCanvas;
      },
    );
  }

  Widget _buildSelectionOverlay(
      PageElementModel elem, LovioColors lovio, double stageBleed) {
    final isInteractingThis = _activeGestureElementId == elem.id;
    final x = isInteractingThis ? _liveX : elem.x;
    final y = isInteractingThis ? _liveY : elem.y;
    final scale = isInteractingThis ? _liveScale : elem.scale;
    final rot = isInteractingThis ? _liveRotation : elem.rotation;

    final baseSize = _getBaseSize(elem);
    final centerX = stageBleed + x + baseSize.width / 2;
    final centerY = stageBleed + y + baseSize.height / 2;

    final visW = baseSize.width * scale;
    final visH = baseSize.height * scale;
    final frameW = math.max(visW + 14.0, 56.0);
    final frameH = math.max(visH + 14.0, 56.0);

    // Keep handles consistently sized in screen space across any displayScale
    final handleScale = (1.0 / widget.displayScale).clamp(0.55, 1.85);
    const double outerPad = 22.0;
    final totalW = frameW + outerPad * 2;
    final totalH = frameH + outerPad * 2;

    return Positioned(
      left: centerX - totalW / 2,
      top: centerY - totalH / 2,
      width: totalW,
      height: totalH,
      child: Transform.rotate(
        angle: rot,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Crisp Futuristic Selection Frame (passes gestures through to element)
            Positioned(
              left: outerPad,
              top: outerPad,
              width: frameW,
              height: frameH,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: lovio.accent.withOpacity(0.95),
                      width: (1.5 / widget.displayScale).clamp(1.0, 2.2),
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            // Top-Left: Rotate Handle
            Positioned(
              left: 0,
              top: 0,
              child: Transform.scale(
                scale: handleScale,
                child: Transform.rotate(
                  angle: -rot,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) {
                      widget.onSelect(elem.id);
                      widget.onInteractionChange(true);
                      _activeGestureElementId = elem.id;
                      _liveX = elem.x;
                      _liveY = elem.y;
                      _liveScale = elem.scale;
                      _liveRotation = elem.rotation;

                      final center = _getElementCenterGlobal(elem.id);
                      if (center != null) {
                        _elementCenterGlobal = center;
                        _rotateStartAngle = math.atan2(
                          e.position.dy - center.dy,
                          e.position.dx - center.dx,
                        );
                        _rotateStartElemAngle = _liveRotation;
                      }
                      _liveTick.value++;
                    },
                    onPointerMove: (e) {
                      if (_activeGestureElementId != elem.id) return;
                      final currentAngle = math.atan2(
                        e.position.dy - _elementCenterGlobal.dy,
                        e.position.dx - _elementCenterGlobal.dx,
                      );
                      final delta = currentAngle - _rotateStartAngle;
                      var newRot =
                          (_rotateStartElemAngle + delta) % (2 * math.pi);
                      if (newRot < 0) newRot += 2 * math.pi;

                      const snap = 0.06;
                      if (newRot < snap || newRot > 2 * math.pi - snap) {
                        newRot = 0.0;
                      } else if ((newRot - math.pi / 2).abs() < snap) {
                        newRot = math.pi / 2;
                      } else if ((newRot - math.pi).abs() < snap) {
                        newRot = math.pi;
                      } else if ((newRot - 3 * math.pi / 2).abs() < snap) {
                        newRot = 3 * math.pi / 2;
                      }

                      _liveRotation = newRot;
                      final deg = ((newRot * 180 / math.pi).round()) % 360;
                      widget.liveBadgeNotifier.value = _LiveStatusBadge('$deg°');
                      _liveTick.value++;
                    },
                    onPointerUp: (_) {
                      if (_activeGestureElementId != elem.id) return;
                      final rotCommit = _liveRotation;
                      _activeGestureElementId = null;
                      widget.onInteractionChange(false);
                      widget.liveBadgeNotifier.value = null;
                      widget.onCommitTransform(elem.id, rotation: rotCommit);
                      _liveTick.value++;
                    },
                    onPointerCancel: (_) {
                      _activeGestureElementId = null;
                      widget.onInteractionChange(false);
                      widget.liveBadgeNotifier.value = null;
                      _liveTick.value++;
                    },
                    child: _cornerHandleButton(
                      icon: Icons.rotate_right_rounded,
                      borderColor: const Color(0xFF2260F2),
                      iconColor: const Color(0xFF2260F2),
                    ),
                  ),
                ),
              ),
            ),
            ),

            // Top-Right: Delete Handle
            Positioned(
              right: 0,
              top: 0,
              child: Transform.scale(
                scale: handleScale,
                child: Transform.rotate(
                  angle: -rot,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onDelete(elem.id);
                    },
                    child: _cornerHandleButton(
                      icon: Icons.close_rounded,
                      borderColor: Colors.red,
                      iconColor: Colors.red,
                    ),
                  ),
                ),
              ),
            ),

            // Bottom-Right: Aspect-Preserving Resize Handle
            Positioned(
              right: 0,
              bottom: 0,
              child: Transform.scale(
                scale: handleScale,
                child: Transform.rotate(
                  angle: -rot,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) {
                      widget.onSelect(elem.id);
                      widget.onInteractionChange(true);
                      _activeGestureElementId = elem.id;
                      _liveX = elem.x;
                      _liveY = elem.y;
                      _liveScale = elem.scale;
                      _liveRotation = elem.rotation;

                      final center = _getElementCenterGlobal(elem.id);
                      if (center != null) {
                        _elementCenterGlobal = center;
                        _resizeStartDistance =
                            math.max(12.0, (e.position - center).distance);
                        _resizeStartScale = _liveScale;
                      }
                      _liveTick.value++;
                    },
                    onPointerMove: (e) {
                      if (_activeGestureElementId != elem.id) return;
                      final currentDistance =
                          (e.position - _elementCenterGlobal).distance;
                      if (_resizeStartDistance > 10.0) {
                        final factor = currentDistance / _resizeStartDistance;
                        _liveScale =
                            (_resizeStartScale * factor).clamp(0.25, 4.0);
                        widget.liveBadgeNotifier.value = _LiveStatusBadge(
                            '${(_liveScale * 100).round()}%');
                        _liveTick.value++;
                      }
                    },
                    onPointerUp: (_) {
                      if (_activeGestureElementId != elem.id) return;
                      final scaleCommit = _liveScale;
                      _activeGestureElementId = null;
                      widget.onInteractionChange(false);
                      widget.liveBadgeNotifier.value = null;
                      widget.onCommitTransform(elem.id, scale: scaleCommit);
                      _liveTick.value++;
                    },
                    onPointerCancel: (_) {
                      _activeGestureElementId = null;
                      widget.onInteractionChange(false);
                      widget.liveBadgeNotifier.value = null;
                      _liveTick.value++;
                    },
                    child: _cornerHandleButton(
                      icon: Icons.aspect_ratio_rounded,
                      borderColor: const Color(0xFF10B981),
                      iconColor: const Color(0xFF10B981),
                    ),
                  ),
                ),
              ),
            ),
            ),

            // Bottom-Left: Quick Edit / Style Handle
            Positioned(
              left: 0,
              bottom: 0,
              child: Transform.scale(
                scale: handleScale,
                child: Transform.rotate(
                  angle: -rot,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onQuickEdit(elem);
                    },
                    child: _cornerHandleButton(
                      icon: elem.type == PageElementType.text
                          ? Icons.edit_note_rounded
                          : elem.type == PageElementType.photo
                              ? Icons.auto_fix_high_rounded
                              : Icons.auto_awesome_rounded,
                      borderColor: const Color(0xFF7C3AED),
                      iconColor: const Color(0xFF7C3AED),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cornerHandleButton({
    required IconData icon,
    required Color borderColor,
    required Color iconColor,
  }) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadows.softCard,
          border: Border.all(color: borderColor, width: 1.8),
        ),
        child: Icon(icon, color: iconColor, size: 16),
      ),
    );
  }
}
