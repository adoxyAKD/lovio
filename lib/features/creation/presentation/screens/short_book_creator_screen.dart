import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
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
import '../../constants/mini_book_templates.dart';
import '../../domain/entities/mini_book_document.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/short_book_view_model.dart';
import '../widgets/interactive_mini_book_view.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/lovio_modern_sheet.dart';

enum _BookEditorTab { content, elements, style, theme, pages }

class ShortBookCreatorScreen extends ConsumerStatefulWidget {
  final bool openTemplatesOnStart;

  const ShortBookCreatorScreen({
    super.key,
    this.openTemplatesOnStart = false,
  });

  @override
  ConsumerState<ShortBookCreatorScreen> createState() =>
      _ShortBookCreatorScreenState();
}

class _ShortBookCreatorScreenState
    extends ConsumerState<ShortBookCreatorScreen> {
  static const double _initialSheetFraction = 0.40;
  static const double _expandedSheetFraction = 0.60;
  static const double _maxSheetFraction = 0.60;

  final ImagePicker _picker = ImagePicker();

  _BookEditorTab _activeTab = _BookEditorTab.content;
  bool _isFullScreenPreview = false;
  bool _isPickingPhoto = false;
  double _sheetFraction = _initialSheetFraction;
  bool _isSheetCollapsed = false;
  bool _isDraggingSheet = false;

  late final TextEditingController _primaryTextCtrl;
  late final TextEditingController _secondaryTextCtrl;
  late final TextEditingController _tertiaryTextCtrl;

  static const List<String> _bookFonts = [
    'Playfair Display',
    'Cormorant Garamond',
    'Lora',
    'Dancing Script',
    'Great Vibes',
    'Poppins',
  ];

  static const List<String> _coverBadges = [
    '❤️',
    '📖',
    '✨',
    '🎂',
    '📸',
    '💌',
    '🥂',
    '🌿',
    '🎁',
    '🌙',
  ];

  static const List<String> _bookStickers = [
    '❤️',
    '✨',
    '🌹',
    '🌸',
    '🦋',
    '💎',
    '🎂',
    '🥂',
    '⭐',
    '🎀',
    '🕊️',
    '💌',
    '🎈',
    '🌿',
    '👑',
    '💫',
  ];

  static const List<int> _textSwatches = [
    0xFF1E1B2E,
    0xFF4C0519,
    0xFF064E3B,
    0xFF1E1B4B,
    0xFFFFFFFF,
    0xFFFDE68A,
    0xFFDB2777,
    0xFF4338CA,
  ];

  @override
  void initState() {
    super.initState();
    _primaryTextCtrl = TextEditingController();
    _secondaryTextCtrl = TextEditingController();
    _tertiaryTextCtrl = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncControllersFromState();
      if (widget.openTemplatesOnStart) {
        _showTemplatesSheet();
      }
    });
  }

  @override
  void dispose() {
    _primaryTextCtrl.dispose();
    _secondaryTextCtrl.dispose();
    _tertiaryTextCtrl.dispose();
    super.dispose();
  }

  void _syncControllersFromState() {
    final st = ref.read(shortBookProvider);
    final doc = st.document;
    if (st.isFrontCover) {
      _primaryTextCtrl.text = doc.frontCover.title;
      _secondaryTextCtrl.text = doc.frontCover.subtitle;
      _tertiaryTextCtrl.text = doc.frontCover.dedication;
    } else if (st.isBackCover) {
      _primaryTextCtrl.text = doc.backCover.headline;
      _secondaryTextCtrl.text = doc.backCover.blurb;
      _tertiaryTextCtrl.text = doc.backCover.signature;
    } else {
      final page = doc.pages[st.activeInnerPageIndex];
      _primaryTextCtrl.text = page.heading;
      _secondaryTextCtrl.text = page.body;
      _tertiaryTextCtrl.text = page.caption;
    }
  }

  Future<String?> _pickImageDataUri() async {
    if (_isPickingPhoto) return null;
    _isPickingPhoto = true;
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
        maxHeight: 1400,
      );
      if (picked == null) return null;
      final bytes = await picked.readAsBytes();
      final mime =
          picked.path.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      return 'data:$mime;base64,${base64Encode(bytes)}';
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick photo: $e')),
        );
      }
      return null;
    } finally {
      _isPickingPhoto = false;
    }
  }

  Future<void> _pickPhoto({String? targetElementId, bool asBackground = false}) async {
    final dataUri = await _pickImageDataUri();
    if (dataUri == null || !mounted) return;

    final st = ref.read(shortBookProvider);
    final notifier = ref.read(shortBookProvider.notifier);

    if (st.isFrontCover) {
      notifier.updateFrontCover((c) => c.copyWith(imagePath: dataUri));
    } else if (!st.isBackCover) {
      final pageIdx = st.activeInnerPageIndex;
      final page = st.document.pages[pageIdx];
      if (asBackground) {
        final curBg = page.backgroundConfig ??
            PageBackgroundConfig(
              type: PageBackgroundType.gradient,
              gradientColors: page.backgroundColors,
            );
        notifier.updateInnerPage(
          pageIdx,
          (p) => p.copyWith(
            backgroundConfig: curBg.copyWith(
              imagePath: dataUri,
              imageOpacity: 0.45,
            ),
          ),
        );
      } else if (targetElementId != null) {
        notifier.updatePageElement(
          pageIdx,
          targetElementId,
          (el) => el.copyWith(imagePath: dataUri),
        );
      } else {
        notifier.addPagePhotoElement(pageIdx, dataUri);
      }
    }
    HapticFeedback.lightImpact();
  }

  void _openBookTab(_BookEditorTab tab) {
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
      _sheetFraction = _sheetFraction >= 0.50
          ? _initialSheetFraction
          : _expandedSheetFraction;
    });
  }

  void _collapseSheet() {
    HapticFeedback.selectionClick();
    setState(() => _isSheetCollapsed = true);
  }

  Future<void> _showBookTextContentSheet() async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (_) => _BookTextEditorSheet(
        primaryCtrl: _primaryTextCtrl,
        secondaryCtrl: _secondaryTextCtrl,
        tertiaryCtrl: _tertiaryTextCtrl,
        bookFonts: _bookFonts,
        textSwatches: _textSwatches,
      ),
    );
  }

  Future<void> _showEditElementTextSheet(
    int pageIdx,
    PageElementModel element,
  ) async {
    final controller = TextEditingController(text: element.text ?? '');
    final notifier = ref.read(shortBookProvider.notifier);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (ctx) => Consumer(
        builder: (ctx, sheetRef, _) {
          final lovio = ctx.lovioColors;
          final st = sheetRef.watch(shortBookProvider);
          final page = (pageIdx >= 0 && pageIdx < st.document.pages.length)
              ? st.document.pages[pageIdx]
              : null;
          final liveElem = page?.elements
                  .where((e) => e.id == element.id)
                  .firstOrNull ??
              element;

          return LovioExpandableGlassSheet(
            icon: Icons.edit_note_rounded,
            title: 'Edit Page Text Element',
            subtitle: 'Write, style, and align this note live on the page',
            initialHeightFraction: 0.48,
            maxHeightFraction: 0.60,
            bodyBuilder: (ctx, _) => SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    maxLines: 4,
                    autofocus: true,
                    style: CardCanvasSpec.resolveGoogleFontStyle(
                      liveElem.fontFamily,
                    ).copyWith(fontSize: 16, color: lovio.textPrimary),
                    onChanged: (val) {
                      notifier.updatePageElement(
                        pageIdx,
                        element.id,
                        (e) => e.copyWith(text: val),
                        recordHistory: false,
                      );
                    },
                    decoration: InputDecoration(
                      hintText: 'Write your heartfelt note here...',
                      filled: true,
                      fillColor: lovio.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: lovio.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: lovio.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: lovio.accent, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      LovioStudioPill(
                        label: 'Bold',
                        selected: liveElem.isBold,
                        onTap: () => notifier.updatePageElement(
                          pageIdx,
                          element.id,
                          (e) => e.copyWith(isBold: !e.isBold),
                        ),
                      ),
                      LovioStudioPill(
                        label: 'Italic',
                        selected: liveElem.isItalic,
                        onTap: () => notifier.updatePageElement(
                          pageIdx,
                          element.id,
                          (e) => e.copyWith(isItalic: !e.isItalic),
                        ),
                      ),
                      for (final a in const ['left', 'center', 'right'])
                        LovioStudioPill(
                          label: a[0].toUpperCase() + a.substring(1),
                          selected: liveElem.textAlign == a,
                          onTap: () => notifier.updatePageElement(
                            pageIdx,
                            element.id,
                            (e) => e.copyWith(textAlign: a),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _bookFonts.map((f) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: LovioStudioPill(
                            label: f,
                            textStyle: CardCanvasSpec.resolveGoogleFontStyle(f)
                                .copyWith(fontSize: 12),
                            selected: liveElem.fontFamily == f,
                            onTap: () => notifier.updatePageElement(
                              pageIdx,
                              element.id,
                              (e) => e.copyWith(fontFamily: f),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            footer: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: AnimatedPressable(
                    onPressed: () {
                      final text = controller.text.trim();
                      if (text.isNotEmpty) {
                        notifier.updatePageElement(
                          pageIdx,
                          element.id,
                          (e) => e.copyWith(text: text),
                        );
                      }
                      Navigator.of(ctx).pop();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: lovio.glow,
                      ),
                      child: const Center(
                        child: Text(
                          'Apply Text Changes',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    controller.dispose();
  }

  Future<void> _saveBook() async {
    HapticFeedback.lightImpact();
    final ok = await ref.read(shortBookProvider.notifier).saveToLibrary(ref);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              ok ? const Color(0xFF059669) : const Color(0xFFE11D48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              Icon(
                ok ? Icons.bookmark_added_rounded : Icons.error_outline_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ok
                      ? 'Mini Book saved to My Library!'
                      : 'Could not save Mini Book. Please try again.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _showTemplatesSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (_) => _MiniBookTemplatesSheet(
        activeTemplateId: ref.read(shortBookProvider).document.templateId,
        onSelectTemplate: (tpl) {
          ref.read(shortBookProvider.notifier).startFromTemplate(tpl);
          _syncControllersFromState();
          setState(() {});
        },
      ),
    );
  }

  void _showPagesManagerSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (_) => _ManageBookPagesSheet(
        onPageSelected: (spreadIdx) {
          ref.read(shortBookProvider.notifier).setCurrentSpread(spreadIdx);
          _syncControllersFromState();
          setState(() {});
        },
      ),
    );
  }

  void _showBookShareSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (_) => const _MiniBookShareSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final bookState = ref.watch(shortBookProvider);
    final notifier = ref.read(shortBookProvider.notifier);
    final doc = bookState.document;
    final selectedEl = bookState.selectedElement;

    if (_isFullScreenPreview) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0D16),
        body: BookAmbientBackdrop(
          document: doc,
          spreadIndex: bookState.currentSpreadIndex,
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 64, 16, 16),
                    child: InteractiveMiniBookView(
                      document: doc,
                      currentSpreadIndex: bookState.currentSpreadIndex,
                      onSpreadChanged: (idx) {
                        notifier.setCurrentSpread(idx);
                        _syncControllersFromState();
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 16,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _darkGlassPill(
                        icon: Icons.fullscreen_exit_rounded,
                        label: 'Exit Preview',
                        onTap: () =>
                            setState(() => _isFullScreenPreview = false),
                      ),
                      _darkGlassPill(
                        icon: Icons.ios_share_rounded,
                        label: 'Share Book',
                        accent: true,
                        lovio: lovio,
                        onTap: _showBookShareSheet,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: lovio.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isKeyboardOpen =
                MediaQuery.of(context).viewInsets.bottom > 100;
            final isCompactH = constraints.maxHeight < 640;

            return Column(
              children: [
                // 1. Clean Top Studio Header
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      12, isCompactH ? 4 : 6, 12, isCompactH ? 2 : 4),
                  child: Row(
                    children: [
                      _studioCircleButton(
                        lovio: lovio,
                        icon: Icons.arrow_back_ios_new_rounded,
                        tooltip: 'Back',
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.create);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              doc.frontCover.title.isNotEmpty
                                  ? doc.frontCover.title
                                  : 'Mini Book Studio',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: lovio.textPrimary,
                              ),
                            ),
                            Text(
                              '${doc.pages.length} inner pages • Cover & Back',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSmall(
                                color: lovio.textSecondary,
                              ).copyWith(fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 36,
                                decoration: BoxDecoration(
                                  color: lovio.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: lovio.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.undo_rounded,
                                          size: 17),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                          minWidth: 30, minHeight: 32),
                                      tooltip: 'Undo',
                                      color: bookState.canUndo
                                          ? lovio.textPrimary
                                          : lovio.textMuted.withOpacity(0.35),
                                      onPressed: bookState.canUndo
                                          ? () {
                                              notifier.undo();
                                              _syncControllersFromState();
                                            }
                                          : null,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.redo_rounded,
                                          size: 17),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                          minWidth: 30, minHeight: 32),
                                      tooltip: 'Redo',
                                      color: bookState.canRedo
                                          ? lovio.textPrimary
                                          : lovio.textMuted.withOpacity(0.35),
                                      onPressed: bookState.canRedo
                                          ? () {
                                              notifier.redo();
                                              _syncControllersFromState();
                                            }
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              _studioCircleButton(
                                lovio: lovio,
                                icon: Icons.style_rounded,
                                tooltip: 'Book Templates',
                                onTap: _showTemplatesSheet,
                              ),
                              const SizedBox(width: 6),
                              _studioCircleButton(
                                lovio: lovio,
                                icon: bookState.isSaving
                                    ? Icons.hourglass_top_rounded
                                    : Icons.bookmark_add_rounded,
                                tooltip: 'Save to Library',
                                onTap: _saveBook,
                              ),
                              const SizedBox(width: 6),
                              AnimatedPressable(
                                onPressed: () =>
                                    setState(() => _isFullScreenPreview = true),
                                child: Container(
                                  height: 36,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 11),
                                  decoration: BoxDecoration(
                                    gradient: lovio.primaryGradient,
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: lovio.glow,
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.menu_book_rounded,
                                          color: Colors.white, size: 15),
                                      SizedBox(width: 4),
                                      Text(
                                        'Preview',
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
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. Quick Page Spread Navigator Bar (+ Add Page pinned on right)
                if (!isKeyboardOpen)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      height: 36,
                      child: Row(
                        children: [
                          Expanded(
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              children: [
                                _spreadPill(
                                  lovio: lovio,
                                  label: 'Front Cover',
                                  selected: bookState.currentSpreadIndex == 0,
                                  onTap: () {
                                    notifier.setCurrentSpread(0);
                                    _syncControllersFromState();
                                  },
                                ),
                                for (int i = 0; i < doc.pages.length; i++)
                                  _spreadPill(
                                    lovio: lovio,
                                    label: 'Page ${i + 1}',
                                    selected:
                                        bookState.currentSpreadIndex == i + 1,
                                    onTap: () {
                                      notifier.setCurrentSpread(i + 1);
                                      _syncControllersFromState();
                                    },
                                  ),
                                _spreadPill(
                                  lovio: lovio,
                                  label: 'Back Cover',
                                  selected: bookState.isBackCover,
                                  onTap: () {
                                    notifier
                                        .setCurrentSpread(doc.totalSpreads - 1);
                                    _syncControllersFromState();
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          _spreadPill(
                            lovio: lovio,
                            label: '+ Add Page',
                            selected: false,
                            accentOutline: true,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              notifier.addInnerPage();
                              _syncControllersFromState();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                // 3. RESIZABLE BOOK PREVIEW STAGE + SWIPEABLE 40%->60% BOTTOM SHEET DOCK
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, bodyConstraints) {
                      final totalBodyH =
                          math.max(260.0, bodyConstraints.maxHeight);
                      final double bottomInset =
                          MediaQuery.of(context).padding.bottom;
                      final double barOnlyH = 58.0 + bottomInset;
                      final double minOpenSheetH =
                          math.min(totalBodyH * 0.56, barOnlyH + 92.0);
                      final double maxOpenSheetH = math.max(
                        minOpenSheetH,
                        (totalBodyH * _maxSheetFraction)
                            .clamp(minOpenSheetH, totalBodyH - 120.0),
                      );

                      final bool isElemSelected = selectedEl != null &&
                          !bookState.isFrontCover &&
                          !bookState.isBackCover;
                      final bool sheetVisible =
                          !_isSheetCollapsed || isElemSelected;

                      final double effectiveFrac = isKeyboardOpen &&
                              _sheetFraction < _expandedSheetFraction
                          ? _expandedSheetFraction
                          : _sheetFraction;
                      final double targetBottomH = sheetVisible
                          ? (totalBodyH * effectiveFrac)
                              .clamp(minOpenSheetH, maxOpenSheetH)
                          : barOnlyH;
                      final double panelH =
                          math.max(0.0, targetBottomH - barOnlyH);

                      return Column(
                        children: [
                          // TOP BOOK STAGE — Automatically resizes smoothly as dock resizes
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: Alignment.center,
                                  radius: 0.85,
                                  colors: [
                                    lovio.accent.withOpacity(0.11),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                              child: InteractiveMiniBookView(
                                document: doc,
                                currentSpreadIndex: bookState.currentSpreadIndex,
                                selectedElementId: bookState.selectedElementId,
                                onSelectElement: (id) {
                                  notifier.selectPageElement(id);
                                  if (id != null && _isSheetCollapsed) {
                                    setState(() {
                                      _isSheetCollapsed = false;
                                      if (_sheetFraction < 0.25) {
                                        _sheetFraction = _initialSheetFraction;
                                      }
                                    });
                                  }
                                },
                                onElementDragStart: () =>
                                    notifier.pushHistorySnapshot(),
                                onElementDragUpdate: (id, delta) {
                                  if (!bookState.isFrontCover &&
                                      !bookState.isBackCover) {
                                    notifier.movePageElementLive(
                                      bookState.activeInnerPageIndex,
                                      id,
                                      delta.dx,
                                      delta.dy,
                                    );
                                  }
                                },
                                onSpreadChanged: (idx) {
                                  notifier.setCurrentSpread(idx);
                                  _syncControllersFromState();
                                },
                              ),
                            ),
                          ),

                          // BOTTOM DOCK — fixed to targetBottomH so it never overflows
                          AnimatedContainer(
                            duration: _isDraggingSheet
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            width: double.infinity,
                            height: targetBottomH,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  lovio.surface,
                                  Color.lerp(lovio.surface, lovio.background,
                                          0.35) ??
                                      lovio.surface,
                                ],
                              ),
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(28)),
                              border: Border(
                                top: BorderSide(
                                  color: Colors.white.withOpacity(0.75),
                                  width: 1.2,
                                ),
                              ),
                              boxShadow: AppShadows.floating,
                            ),
                            child: Column(
                              children: [
                                // Scrollable content panel (panelH above the tab bar)
                                if (panelH > 1.0) ...[
                                  SizedBox(
                                    height: panelH,
                                    child: Column(
                                      children: [
                                        _buildBookDockHandleBar(
                                          lovio: lovio,
                                          st: bookState,
                                          selected: isElemSelected
                                              ? selectedEl
                                              : null,
                                          totalBodyH: totalBodyH,
                                          minOpenSheetH: minOpenSheetH,
                                          maxOpenSheetH: maxOpenSheetH,
                                          notifier: notifier,
                                        ),
                                        Divider(
                                          height: 1,
                                          color: lovio.border.withOpacity(0.65),
                                        ),
                                        Expanded(
                                          child: SingleChildScrollView(
                                            physics:
                                                const BouncingScrollPhysics(),
                                            padding: const EdgeInsets.fromLTRB(
                                                14, 10, 14, 18),
                                            child: isElemSelected
                                                ? _buildSelectedElementInspector(
                                                    bookState
                                                        .activeInnerPageIndex,
                                                    selectedEl,
                                                    notifier,
                                                    lovio,
                                                  )
                                                : _buildTabContent(
                                                    bookState,
                                                    notifier,
                                                    lovio,
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (!isElemSelected) ...[
                                  Divider(
                                    height: 1,
                                    color: lovio.border.withOpacity(0.75),
                                  ),
                                  SafeArea(
                                    top: false,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                          12, 8, 12, 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: SingleChildScrollView(
                                              scrollDirection: Axis.horizontal,
                                              physics:
                                                  const BouncingScrollPhysics(),
                                              child: Row(
                                                children: [
                                                  _editorTabPill(
                                                    tab: _BookEditorTab.content,
                                                    icon:
                                                        Icons.edit_note_rounded,
                                                    label: 'Content',
                                                    lovio: lovio,
                                                  ),
                                                  if (!bookState.isFrontCover &&
                                                      !bookState.isBackCover)
                                                    _editorTabPill(
                                                      tab: _BookEditorTab
                                                          .elements,
                                                      icon: Icons
                                                          .add_circle_outline_rounded,
                                                      label: 'Elements',
                                                      lovio: lovio,
                                                    ),
                                                  _editorTabPill(
                                                    tab: _BookEditorTab.style,
                                                    icon: Icons
                                                        .text_fields_rounded,
                                                    label: 'Typography',
                                                    lovio: lovio,
                                                  ),
                                                  _editorTabPill(
                                                    tab: _BookEditorTab.theme,
                                                    icon: Icons.palette_rounded,
                                                    label: 'Page & BG',
                                                    lovio: lovio,
                                                  ),
                                                  _editorTabPill(
                                                    tab: _BookEditorTab.pages,
                                                    icon: Icons.layers_rounded,
                                                    label: 'Pages',
                                                    lovio: lovio,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          AnimatedPressable(
                                            onPressed: _showBookShareSheet,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6.5),
                                              decoration: BoxDecoration(
                                                color: lovio.accent
                                                    .withOpacity(0.11),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: lovio.accent
                                                      .withOpacity(0.28),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.ios_share_rounded,
                                                      size: 14,
                                                      color: lovio.accent),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Share',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: lovio.accent,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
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

  Widget _buildBookDockHandleBar({
    required LovioColors lovio,
    required ShortBookState st,
    required PageElementModel? selected,
    required double totalBodyH,
    required double minOpenSheetH,
    required double maxOpenSheetH,
    required ShortBookNotifier notifier,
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
        case _BookEditorTab.content:
          title = st.isFrontCover
              ? 'Front Cover Content'
              : st.isBackCover
                  ? 'Back Cover Content'
                  : 'Page ${st.activeInnerPageIndex + 1} Content';
          icon = Icons.edit_note_rounded;
          break;
        case _BookEditorTab.elements:
          title = 'Page Elements';
          icon = Icons.add_circle_outline_rounded;
          break;
        case _BookEditorTab.style:
          title = 'Text & Typography';
          icon = Icons.text_fields_rounded;
          break;
        case _BookEditorTab.theme:
          title = st.isFrontCover ? 'Cover Theme & Binding' : 'Page & Effects';
          icon = Icons.palette_rounded;
          break;
        case _BookEditorTab.pages:
          title = 'Manage Pages';
          icon = Icons.layers_rounded;
          break;
      }
    }

    final bool isExpanded = _sheetFraction >= 0.50;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => setState(() => _isDraggingSheet = true),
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
        final v = details.primaryVelocity ?? 0.0;
        setState(() {
          _isDraggingSheet = false;
          if (selected == null && (v > 620 || _sheetFraction < 0.25)) {
            _isSheetCollapsed = true;
            _sheetFraction = _initialSheetFraction;
          } else if (v < -480) {
            _isSheetCollapsed = false;
            _sheetFraction = _expandedSheetFraction;
          } else if (_sheetFraction < 0.48) {
            _sheetFraction = _initialSheetFraction;
          } else {
            _sheetFraction = _expandedSheetFraction;
          }
        });
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 10, 6),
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
                if (selected != null) ...[
                  if (selected.type == PageElementType.text)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: LovioStudioPill(
                        label: 'Edit Words',
                        icon: Icons.edit_rounded,
                        selected: false,
                        onTap: () => _showEditElementTextSheet(
                            st.activeInnerPageIndex, selected),
                      ),
                    )
                  else if (selected.type == PageElementType.photo)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: LovioStudioPill(
                        label: 'Replace',
                        icon: Icons.photo_library_rounded,
                        selected: false,
                        onTap: () => _pickPhoto(targetElementId: selected.id),
                      ),
                    ),
                ],
                InkWell(
                  onTap: _toggleSheetExpand,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                if (selected != null) ...[
                  const SizedBox(width: 6),
                  AnimatedPressable(
                    onPressed: () => notifier.selectPageElement(null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Done',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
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

  /// Rich per-element inspector for Text, Photo, and Sticker elements on a book page
  Widget _buildSelectedElementInspector(
    int pageIdx,
    PageElementModel elem,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    final degrees = (elem.rotation * 180 / math.pi).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (elem.type == PageElementType.text) ...[
          LovioSectionCard(
            icon: Icons.text_fields_rounded,
            title: 'Font, Style & Spacing',
            trailing: Text(
              '${(elem.fontSize ?? 16).round()}px',
              style: AppTextStyles.labelSmall(color: lovio.accent)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _bookFonts.map((f) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: LovioStudioPill(
                          label: f,
                          textStyle: CardCanvasSpec.resolveGoogleFontStyle(f)
                              .copyWith(fontSize: 12),
                          selected: elem.fontFamily == f,
                          onTap: () => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(fontFamily: f),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    LovioStudioPill(
                      label: 'Bold',
                      selected: elem.isBold,
                      onTap: () => notifier.updatePageElement(
                        pageIdx,
                        elem.id,
                        (e) => e.copyWith(isBold: !elem.isBold),
                      ),
                    ),
                    LovioStudioPill(
                      label: 'Italic',
                      selected: elem.isItalic,
                      onTap: () => notifier.updatePageElement(
                        pageIdx,
                        elem.id,
                        (e) => e.copyWith(isItalic: !elem.isItalic),
                      ),
                    ),
                    for (final a in const ['left', 'center', 'right'])
                      LovioStudioPill(
                        label: a[0].toUpperCase() + a.substring(1),
                        selected: elem.textAlign == a,
                        onTap: () => notifier.updatePageElement(
                          pageIdx,
                          elem.id,
                          (e) => e.copyWith(textAlign: a),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('Font',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary)),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: (elem.fontSize ?? 16.0).clamp(10.0, 32.0),
                          min: 10.0,
                          max: 32.0,
                          onChangeStart: (_) => notifier.pushHistorySnapshot(),
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(fontSize: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text('Track',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary)),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: elem.letterSpacing.clamp(-1.0, 5.0),
                          min: -1.0,
                          max: 5.0,
                          onChangeStart: (_) => notifier.pushHistorySnapshot(),
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(letterSpacing: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text('Line Height',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary)),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: (elem.lineHeight ?? 1.4).clamp(1.0, 2.2),
                          min: 1.0,
                          max: 2.2,
                          onChangeStart: (_) => notifier.pushHistorySnapshot(),
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(lineHeight: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _textSwatches.map((c) {
                    final sel = elem.textColor == c;
                    return GestureDetector(
                      onTap: () => notifier.updatePageElement(
                        pageIdx,
                        elem.id,
                        (e) => e.copyWith(textColor: c),
                      ),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: sel ? lovio.accent : lovio.border,
                            width: sel ? 2.4 : 1,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ] else if (elem.type == PageElementType.photo) ...[
          LovioSectionCard(
            icon: Icons.filter_frames_rounded,
            title: 'Photo Frame & Shape (17)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: PhotoShape.values.map((shape) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: LovioStudioPill(
                          label: shape.label,
                          selected: elem.photoShape == shape,
                          onTap: () => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(photoShape: shape),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('Border (${elem.borderWidth.round()}px)',
                        style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary)),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: elem.borderWidth.clamp(0.0, 12.0),
                          min: 0,
                          max: 12,
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(borderWidth: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _textSwatches.map((c) {
                      final sel = elem.borderColor == c;
                      return GestureDetector(
                        onTap: () => notifier.updatePageElement(
                          pageIdx,
                          elem.id,
                          (e) => e.copyWith(borderColor: c),
                        ),
                        child: Container(
                          width: 24,
                          height: 24,
                          margin: const EdgeInsets.only(right: 7),
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? lovio.accent : lovio.border,
                              width: sel ? 2.4 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LovioSectionCard(
            icon: Icons.crop_rounded,
            title: 'Crop, Zoom & Framing',
            trailing: TextButton(
              onPressed: () => notifier.updatePageElement(
                pageIdx,
                elem.id,
                (e) => e.copyWith(
                  imageScale: 1.0,
                  imageOffsetX: 0.0,
                  imageOffsetY: 0.0,
                  imageFit: 'cover',
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: lovio.accent,
                padding: EdgeInsets.zero,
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
                    LovioStudioPill(
                      label: 'Fill Frame',
                      selected: elem.imageFit != 'contain',
                      onTap: () => notifier.updatePageElement(
                        pageIdx,
                        elem.id,
                        (e) => e.copyWith(imageFit: 'cover'),
                      ),
                    ),
                    LovioStudioPill(
                      label: 'Fit Full',
                      selected: elem.imageFit == 'contain',
                      onTap: () => notifier.updatePageElement(
                        pageIdx,
                        elem.id,
                        (e) => e.copyWith(imageFit: 'contain'),
                      ),
                    ),
                    Text(
                      '${elem.imageScale.toStringAsFixed(1)}x',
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
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: elem.imageScale.clamp(1.0, 2.5),
                          min: 1.0,
                          max: 2.5,
                          onChangeStart: (_) => notifier.pushHistorySnapshot(),
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(imageScale: v),
                            recordHistory: false,
                          ),
                        ),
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
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: elem.imageOffsetX.clamp(-1.0, 1.0),
                          min: -1.0,
                          max: 1.0,
                          onChangeStart: (_) => notifier.pushHistorySnapshot(),
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(imageOffsetX: v),
                            recordHistory: false,
                          ),
                        ),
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
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: elem.imageOffsetY.clamp(-1.0, 1.0),
                          min: -1.0,
                          max: 1.0,
                          onChangeStart: (_) => notifier.pushHistorySnapshot(),
                          onChanged: (v) => notifier.updatePageElement(
                            pageIdx,
                            elem.id,
                            (e) => e.copyWith(imageOffsetY: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ] else ...[
          LovioSectionCard(
            icon: Icons.auto_awesome_rounded,
            title: 'Sticker Motion',
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: StickerAnimationEffect.values.map((fx) {
                return LovioStudioPill(
                  label: fx.label,
                  selected: elem.stickerAnimation == fx,
                  onTap: () => notifier.updatePageElement(
                    pageIdx,
                    elem.id,
                    (e) => e.copyWith(stickerAnimation: fx),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Unified Position, Nudge & Alignment (matching PageEditorScreen)
        LovioSectionCard(
          icon: Icons.open_with_rounded,
          title: 'Position & Align on Page',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: lovio.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: lovio.border),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_up_rounded,
                          size: 18),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 28, minHeight: 24),
                      onPressed: () =>
                          notifier.nudgePageElement(pageIdx, elem.id, 0, -4),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_left_rounded,
                              size: 18),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 28, minHeight: 24),
                          onPressed: () =>
                              notifier.nudgePageElement(pageIdx, elem.id, -4, 0),
                        ),
                        Icon(Icons.drag_indicator_rounded,
                            size: 13, color: lovio.textMuted),
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_right_rounded,
                              size: 18),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 28, minHeight: 24),
                          onPressed: () =>
                              notifier.nudgePageElement(pageIdx, elem.id, 4, 0),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          size: 18),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 28, minHeight: 24),
                      onPressed: () =>
                          notifier.nudgePageElement(pageIdx, elem.id, 0, 4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    LovioStudioPill(
                      label: 'Center H',
                      icon: Icons.align_horizontal_center_rounded,
                      selected: false,
                      onTap: () => notifier.alignPageElement(
                          pageIdx, elem.id, 'centerH'),
                    ),
                    LovioStudioPill(
                      label: 'Center V',
                      icon: Icons.align_vertical_center_rounded,
                      selected: false,
                      onTap: () => notifier.alignPageElement(
                          pageIdx, elem.id, 'centerV'),
                    ),
                    LovioStudioPill(
                      label: 'Left',
                      selected: false,
                      onTap: () =>
                          notifier.alignPageElement(pageIdx, elem.id, 'left'),
                    ),
                    LovioStudioPill(
                      label: 'Right',
                      selected: false,
                      onTap: () =>
                          notifier.alignPageElement(pageIdx, elem.id, 'right'),
                    ),
                    LovioStudioPill(
                      label: 'Top',
                      selected: false,
                      onTap: () =>
                          notifier.alignPageElement(pageIdx, elem.id, 'top'),
                    ),
                    LovioStudioPill(
                      label: 'Bottom',
                      selected: false,
                      onTap: () =>
                          notifier.alignPageElement(pageIdx, elem.id, 'bottom'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Size, Rotation & Layer Actions
        LovioSectionCard(
          icon: Icons.tune_rounded,
          title: 'Size, Rotation & Layer',
          child: Column(
            children: [
              Row(
                children: [
                  Text('Size (${(elem.scale * 100).round()}%)',
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary)),
                  Expanded(
                    child: SliderTheme(
                      data: lovioModernSliderTheme(context, lovio),
                      child: Slider(
                        value: elem.scale.clamp(0.35, 2.5),
                        min: 0.35,
                        max: 2.5,
                        onChangeStart: (_) => notifier.pushHistorySnapshot(),
                        onChanged: (v) => notifier.updatePageElement(
                          pageIdx,
                          elem.id,
                          (e) => e.copyWith(scale: v),
                          recordHistory: false,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text('Rotate ($degrees°)',
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary)),
                  Expanded(
                    child: SliderTheme(
                      data: lovioModernSliderTheme(context, lovio),
                      child: Slider(
                        value: elem.rotation.clamp(-math.pi, math.pi),
                        min: -math.pi,
                        max: math.pi,
                        onChangeStart: (_) => notifier.pushHistorySnapshot(),
                        onChanged: (v) => notifier.updatePageElement(
                          pageIdx,
                          elem.id,
                          (e) => e.copyWith(rotation: v),
                          recordHistory: false,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => notifier.updatePageElement(
                      pageIdx,
                      elem.id,
                      (e) => e.copyWith(rotation: 0.0),
                    ),
                    child: const Text('0°', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _pageActionPill(
                    icon: Icons.arrow_upward_rounded,
                    label: 'Front',
                    lovio: lovio,
                    onTap: () =>
                        notifier.bringPageElementFront(pageIdx, elem.id),
                  ),
                  _pageActionPill(
                    icon: Icons.arrow_downward_rounded,
                    label: 'Back',
                    lovio: lovio,
                    onTap: () =>
                        notifier.sendPageElementBack(pageIdx, elem.id),
                  ),
                  _pageActionPill(
                    icon: Icons.copy_rounded,
                    label: 'Duplicate',
                    lovio: lovio,
                    onTap: () =>
                        notifier.duplicatePageElement(pageIdx, elem.id),
                  ),
                  _pageActionPill(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete',
                    destructive: true,
                    lovio: lovio,
                    onTap: () => notifier.deletePageElement(pageIdx, elem.id),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabContent(
    ShortBookState st,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    switch (_activeTab) {
      case _BookEditorTab.content:
        return _buildContentTab(st, notifier, lovio);
      case _BookEditorTab.elements:
        return _buildElementsTab(st, notifier, lovio);
      case _BookEditorTab.style:
        return _buildTypographyTab(st, notifier, lovio);
      case _BookEditorTab.theme:
        return _buildThemeLayoutTab(st, notifier, lovio);
      case _BookEditorTab.pages:
        return _buildPagesTab(st, notifier, lovio);
    }
  }

  Widget _buildElementsTab(
    ShortBookState st,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    if (st.isFrontCover || st.isBackCover) {
      return Text(
        'Select any inner page above to layer custom text, framed photos, stickers & borders.',
        style: AppTextStyles.bodySmall(color: lovio.textSecondary),
      );
    }

    final pageIdx = st.activeInnerPageIndex;
    final page = st.document.pages[pageIdx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _pageActionPill(
              icon: Icons.title_rounded,
              label: '+ Add Text',
              primary: true,
              lovio: lovio,
              onTap: () => notifier.addPageTextElement(pageIdx),
            ),
            _pageActionPill(
              icon: Icons.add_photo_alternate_rounded,
              label: '+ Add Photo',
              lovio: lovio,
              onTap: () => _pickPhoto(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Add Stickers & Decorative Elements',
          style: AppTextStyles.labelSmall(color: lovio.textSecondary)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _bookStickers.map((sym) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    notifier.addPageStickerElement(pageIdx, sym);
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lovio.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: lovio.border),
                    ),
                    child: Text(sym, style: const TextStyle(fontSize: 20)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (page.elements.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Elements on Page ${pageIdx + 1} (Tap to Edit or Drag on Book)',
            style: AppTextStyles.labelSmall(color: lovio.textSecondary)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: page.elements.map((el) {
              final label = el.type == PageElementType.text
                  ? (el.text?.isNotEmpty == true ? el.text! : 'Text')
                  : el.type == PageElementType.photo
                      ? 'Photo (${el.photoShape.label})'
                      : 'Sticker ${el.stickerSymbol ?? '✨'}';
              return LovioStudioPill(
                label: label.length > 18 ? '${label.substring(0, 18)}…' : label,
                selected: st.selectedElementId == el.id,
                onTap: () => notifier.selectPageElement(el.id),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildContentTab(
    ShortBookState st,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    final doc = st.document;
    final String primaryLabel;
    final String primaryHint;
    final String secondaryLabel;
    final String secondaryHint;
    final String tertiaryLabel;
    final String tertiaryHint;

    if (st.isFrontCover) {
      primaryLabel = 'Book Cover Title';
      primaryHint = 'Main headline displayed on the cover';
      secondaryLabel = 'Cover Subtitle';
      secondaryHint = 'Short poetic line beneath the title';
      tertiaryLabel = 'Cover Dedication';
      tertiaryHint = 'Footer line at bottom of cover';
    } else if (st.isBackCover) {
      primaryLabel = 'Back Cover Headline';
      primaryHint = 'Closing title on the back cover';
      secondaryLabel = 'Closing Blurb';
      secondaryHint = 'Warm closing paragraph';
      tertiaryLabel = 'Signature';
      tertiaryHint = 'Your name or sign-off at bottom';
    } else {
      primaryLabel = 'Page Heading';
      primaryHint = 'Chapter headline above your story';
      secondaryLabel = 'Story / Message';
      secondaryHint = 'Main story or message on this page';
      tertiaryLabel = 'Top Chapter Label';
      tertiaryHint = 'Small eyebrow tag at top of page';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (st.isFrontCover) ...[
          LovioSectionCard(
            icon: Icons.auto_awesome_rounded,
            title: 'Cover Emblem & Photo',
            trailing: LovioStudioPill(
              label: (doc.frontCover.imagePath?.isNotEmpty ?? false)
                  ? 'Replace Photo'
                  : 'Cover Photo',
              icon: Icons.photo_library_rounded,
              selected: false,
              onTap: () => _pickPhoto(),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _coverBadges.map((emoji) {
                  final sel = doc.frontCover.badgeEmoji == emoji;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: LovioStudioPill(
                      label: emoji,
                      selected: sel,
                      onTap: () => notifier.updateFrontCover(
                        (c) => c.copyWith(badgeEmoji: emoji),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ] else if (!st.isBackCover) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              LovioStudioPill(
                label: (doc.pages[st.activeInnerPageIndex].imagePath?.isNotEmpty ??
                        false)
                    ? 'Replace Slot Photo'
                    : 'Add Slot Photo',
                icon: Icons.add_photo_alternate_rounded,
                selected: false,
                onTap: () async {
                  final dataUri = await _pickImageDataUri();
                  if (dataUri != null && mounted) {
                    final idx = st.activeInnerPageIndex;
                    notifier.updateInnerPage(
                      idx,
                      (p) => p.copyWith(
                        imagePath: dataUri,
                        layout: (p.layout == MiniBookPageLayout.editorialQuote ||
                                p.layout ==
                                    MiniBookPageLayout.chapterSpotlight)
                            ? MiniBookPageLayout.photoTopStory
                            : p.layout,
                      ),
                    );
                  }
                },
              ),
              LovioStudioPill(
                label: 'Page Elements',
                icon: Icons.layers_rounded,
                selected: false,
                onTap: () => _openBookTab(_BookEditorTab.elements),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],

        LovioSectionCard(
          icon: Icons.edit_note_rounded,
          title: 'Text Fields (3 Slots)',
          trailing: LovioStudioPill(
            label: 'Text Sheet',
            icon: Icons.open_in_full_rounded,
            selected: true,
            onTap: _showBookTextContentSheet,
          ),
          child: Column(
            children: [
              _modernRoleInputField(
                controller: _primaryTextCtrl,
                badge: '1',
                label: primaryLabel,
                helper: primaryHint,
                lovio: lovio,
                maxLines: 1,
                onChanged: (val) {
                  if (st.isFrontCover) {
                    notifier.updateFrontCover(
                      (c) => c.copyWith(title: val),
                      recordHistory: false,
                    );
                  } else if (st.isBackCover) {
                    notifier.updateBackCover(
                      (b) => b.copyWith(headline: val),
                      recordHistory: false,
                    );
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(heading: val),
                      recordHistory: false,
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              _modernRoleInputField(
                controller: _secondaryTextCtrl,
                badge: '2',
                label: secondaryLabel,
                helper: secondaryHint,
                lovio: lovio,
                maxLines: st.isFrontCover ? 2 : 3,
                onChanged: (val) {
                  if (st.isFrontCover) {
                    notifier.updateFrontCover(
                      (c) => c.copyWith(subtitle: val),
                      recordHistory: false,
                    );
                  } else if (st.isBackCover) {
                    notifier.updateBackCover(
                      (b) => b.copyWith(blurb: val),
                      recordHistory: false,
                    );
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(body: val),
                      recordHistory: false,
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              _modernRoleInputField(
                controller: _tertiaryTextCtrl,
                badge: '3',
                label: tertiaryLabel,
                helper: tertiaryHint,
                lovio: lovio,
                maxLines: 1,
                onChanged: (val) {
                  if (st.isFrontCover) {
                    notifier.updateFrontCover(
                      (c) => c.copyWith(dedication: val),
                      recordHistory: false,
                    );
                  } else if (st.isBackCover) {
                    notifier.updateBackCover(
                      (b) => b.copyWith(signature: val),
                      recordHistory: false,
                    );
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(caption: val),
                      recordHistory: false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _modernRoleInputField({
    required TextEditingController controller,
    required String badge,
    required String label,
    required String helper,
    required LovioColors lovio,
    required int maxLines,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: lovio.border.withOpacity(0.9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: lovio.primaryGradient,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium(color: lovio.textPrimary)
                          .copyWith(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    Text(
                      helper,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall(color: lovio.textMuted)
                          .copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (_, v, __) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${v.text.length}',
                        style: AppTextStyles.labelSmall(color: lovio.textMuted)
                            .copyWith(fontSize: 10),
                      ),
                      if (v.text.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () {
                            controller.clear();
                            onChanged('');
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: lovio.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: maxLines,
            style: TextStyle(fontSize: 13.5, color: lovio.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Enter $label...',
              filled: true,
              fillColor: lovio.background,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: lovio.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: lovio.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: lovio.accent, width: 1.4),
              ),
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildTypographyTab(
    ShortBookState st,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    final doc = st.document;
    if (st.isBackCover) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: lovio.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: lovio.accent.withOpacity(0.28)),
        ),
        child: Row(
          children: [
            Icon(Icons.sync_lock_rounded, color: lovio.accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Typography stays synced with your Front Cover theme (${doc.frontCover.fontFamily}). Update it on Front Cover anytime.',
                style: AppTextStyles.bodySmall(color: lovio.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    final String activeFont = st.isFrontCover
        ? doc.frontCover.fontFamily
        : doc.pages[st.activeInnerPageIndex].fontFamily;
    final int activeColor = st.isFrontCover
        ? doc.frontCover.textColor
        : doc.pages[st.activeInnerPageIndex].textColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LovioSectionCard(
          icon: Icons.font_download_rounded,
          title: 'Font Style',
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _bookFonts.map((font) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: LovioStudioPill(
                    label: font,
                    textStyle: CardCanvasSpec.resolveGoogleFontStyle(font)
                        .copyWith(fontSize: 12.5),
                    selected: activeFont == font,
                    onTap: () {
                      if (st.isFrontCover) {
                        notifier.updateFrontCover(
                            (c) => c.copyWith(fontFamily: font));
                      } else {
                        notifier.updateInnerPage(
                          st.activeInnerPageIndex,
                          (p) => p.copyWith(fontFamily: font),
                        );
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        if (!st.isFrontCover) ...[
          const SizedBox(height: 10),
          LovioSectionCard(
            icon: Icons.format_align_center_rounded,
            title: 'Alignment, Size & Spacing',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    LovioStudioPill(
                      label: 'Bold',
                      selected: doc.pages[st.activeInnerPageIndex].isBold,
                      onTap: () => notifier.updateInnerPage(
                        st.activeInnerPageIndex,
                        (p) => p.copyWith(isBold: !p.isBold),
                      ),
                    ),
                    LovioStudioPill(
                      label: 'Italic',
                      selected: doc.pages[st.activeInnerPageIndex].isItalic,
                      onTap: () => notifier.updateInnerPage(
                        st.activeInnerPageIndex,
                        (p) => p.copyWith(isItalic: !p.isItalic),
                      ),
                    ),
                    for (final a in const ['left', 'center', 'right'])
                      LovioStudioPill(
                        label: a[0].toUpperCase() + a.substring(1),
                        selected:
                            doc.pages[st.activeInnerPageIndex].textAlign == a,
                        onTap: () => notifier.updateInnerPage(
                          st.activeInnerPageIndex,
                          (p) => p.copyWith(textAlign: a),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'Size (${doc.pages[st.activeInnerPageIndex].fontSize.round()})',
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: doc.pages[st.activeInnerPageIndex].fontSize
                              .clamp(12.0, 22.0),
                          min: 12.0,
                          max: 22.0,
                          onChanged: (v) => notifier.updateInnerPage(
                            st.activeInnerPageIndex,
                            (p) => p.copyWith(fontSize: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'Spacing',
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: doc
                              .pages[st.activeInnerPageIndex].letterSpacing
                              .clamp(-0.5, 4.0),
                          min: -0.5,
                          max: 4.0,
                          onChanged: (v) => notifier.updateInnerPage(
                            st.activeInnerPageIndex,
                            (p) => p.copyWith(letterSpacing: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'Height',
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: lovioModernSliderTheme(context, lovio),
                        child: Slider(
                          value: doc.pages[st.activeInnerPageIndex].lineHeight
                              .clamp(1.1, 2.0),
                          min: 1.1,
                          max: 2.0,
                          onChanged: (v) => notifier.updateInnerPage(
                            st.activeInnerPageIndex,
                            (p) => p.copyWith(lineHeight: v),
                            recordHistory: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        LovioSectionCard(
          icon: Icons.palette_rounded,
          title: 'Text Color',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _textSwatches.map((c) {
              final sel = activeColor == c;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (st.isFrontCover) {
                    notifier
                        .updateFrontCover((fc) => fc.copyWith(textColor: c));
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(textColor: c),
                    );
                  }
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? lovio.accent : lovio.border,
                      width: sel ? 2.5 : 1.2,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildThemeLayoutTab(
    ShortBookState st,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    final doc = st.document;

    if (st.isFrontCover) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: lovio.accent.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 14, color: lovio.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Back Cover automatically matches Front Cover theme',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: lovio.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Cover Material & Binding',
            style: AppTextStyles.labelSmall(color: lovio.textSecondary)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: MiniBookCoverStyle.values.map((style) {
              return LovioStudioPill(
                label: style.label,
                selected: doc.frontCover.coverStyle == style,
                onTap: () => notifier.updateFrontCover(
                  (c) => c.copyWith(coverStyle: style),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            'Cover Palette',
            style: AppTextStyles.labelSmall(color: lovio.textSecondary)
                .copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: MiniBookTemplates.coverPalettes.map((palette) {
              final sel = doc.frontCover.themeColors.isNotEmpty &&
                  doc.frontCover.themeColors.first == palette.first;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  notifier.updateFrontCover(
                    (c) => c.copyWith(
                      themeColors: palette,
                      textColor:
                          palette.first == 0xFFFFE4E6 ? 0xFF881337 : 0xFFFFFFFF,
                    ),
                  );
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: palette.map((c) => Color(c)).toList(),
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sel ? lovio.accent : Colors.white54,
                      width: sel ? 2.5 : 1,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    if (st.isBackCover) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: lovio.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: lovio.accent.withOpacity(0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sync_lock_rounded, color: lovio.accent, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Matched to Front Cover Theme',
                  style: AppTextStyles.titleSmall(color: lovio.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Colors, ${doc.frontCover.coverStyle.label} border, and typography automatically stay consistent with your Front Cover.',
              style: AppTextStyles.bodySmall(color: lovio.textSecondary),
            ),
            const SizedBox(height: 10),
            LovioStudioPill(
              label: 'Customize Front Cover Theme',
              icon: Icons.palette_rounded,
              selected: true,
              onTap: () {
                notifier.setCurrentSpread(0);
                _syncControllersFromState();
              },
            ),
          ],
        ),
      );
    }

    final pageIdx = st.activeInnerPageIndex;
    final page = doc.pages[pageIdx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Page Layout',
          style: AppTextStyles.labelSmall(color: lovio.textSecondary)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: MiniBookPageLayout.values.map((layout) {
            return LovioStudioPill(
              label: layout.label,
              selected: page.layout == layout,
              onTap: () => notifier.updateInnerPage(
                pageIdx,
                (p) => p.copyWith(layout: layout),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text(
          'Page Border Style',
          style: AppTextStyles.labelSmall(color: lovio.textSecondary)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: MiniBookPageBorderStyle.values.map((bStyle) {
            return LovioStudioPill(
              label: bStyle.label,
              selected: page.borderStyle == bStyle,
              onTap: () => notifier.updateInnerPage(
                pageIdx,
                (p) => p.copyWith(borderStyle: bStyle),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Page Background & FX',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall(color: lovio.textSecondary)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            LovioStudioPill(
              label: page.backgroundConfig?.hasBackgroundImage == true
                  ? 'Clear BG Photo'
                  : 'Gallery BG Photo',
              icon: Icons.wallpaper_rounded,
              selected: false,
              onTap: () {
                if (page.backgroundConfig?.hasBackgroundImage == true) {
                  notifier.updateInnerPage(
                    pageIdx,
                    (p) => p.copyWith(clearBackgroundConfig: true),
                  );
                } else {
                  _pickPhoto(asBackground: true);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: MiniBookTemplates.paperPresets.map((preset) {
              final colors = preset['colors'] as List<int>;
              final textCol = preset['text'] as int;
              final accCol = preset['accent'] as int;
              final label = preset['label'] as String;
              final sel = page.backgroundColors.isNotEmpty &&
                  page.backgroundColors.first == colors.first &&
                  page.backgroundConfig == null;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: AnimatedPressable(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    notifier.updateInnerPage(
                      pageIdx,
                      (p) => p.copyWith(
                        backgroundColors: colors,
                        textColor: textCol,
                        accentColor: accCol,
                        borderColor: accCol,
                        clearBackgroundConfig: true,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: colors.map((c) => Color(c)).toList(),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel ? lovio.accent : lovio.border,
                        width: sel ? 2.2 : 1,
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(textCol),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Live Page Particle Effects',
          style: AppTextStyles.labelSmall(color: lovio.textSecondary)
              .copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              BackgroundAnimationEffect.none,
              BackgroundAnimationEffect.floatingPetals,
              BackgroundAnimationEffect.starryNight,
              BackgroundAnimationEffect.pulsatingHearts,
              BackgroundAnimationEffect.glowingParticles,
              BackgroundAnimationEffect.bokehShimmer,
            ].map((fx) {
              final activeFx = page.backgroundConfig?.animationEffect ??
                  BackgroundAnimationEffect.none;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: LovioStudioPill(
                  label: fx.label,
                  selected: activeFx == fx,
                  onTap: () {
                    final curBg = page.backgroundConfig ??
                        PageBackgroundConfig(
                          type: PageBackgroundType.gradient,
                          gradientColors: page.backgroundColors,
                        );
                    notifier.updateInnerPage(
                      pageIdx,
                      (p) => p.copyWith(
                        backgroundConfig: curBg.copyWith(animationEffect: fx),
                      ),
                    );
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildPagesTab(
    ShortBookState st,
    ShortBookNotifier notifier,
    LovioColors lovio,
  ) {
    final doc = st.document;
    final canEditPage = !st.isFrontCover && !st.isBackCover;
    final pageIdx = st.activeInnerPageIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _pageActionPill(
              icon: Icons.add_rounded,
              label: 'Add Inner Page',
              primary: true,
              lovio: lovio,
              onTap: () {
                notifier.addInnerPage();
                _syncControllersFromState();
              },
            ),
            if (canEditPage)
              _pageActionPill(
                icon: Icons.copy_rounded,
                label: 'Duplicate Page',
                lovio: lovio,
                onTap: () {
                  notifier.duplicateInnerPage(pageIdx);
                  _syncControllersFromState();
                },
              ),
            if (canEditPage && doc.pages.length > 1)
              _pageActionPill(
                icon: Icons.delete_outline_rounded,
                label: 'Delete Page',
                destructive: true,
                lovio: lovio,
                onTap: () {
                  notifier.deleteInnerPage(pageIdx);
                  _syncControllersFromState();
                },
              ),
            _pageActionPill(
              icon: Icons.reorder_rounded,
              label: 'Rearrange (${doc.pages.length} pages)',
              lovio: lovio,
              onTap: _showPagesManagerSheet,
            ),
          ],
        ),
      ],
    );
  }

  Widget _pageActionPill({
    required IconData icon,
    required String label,
    required LovioColors lovio,
    required VoidCallback onTap,
    bool primary = false,
    bool destructive = false,
  }) {
    final color = destructive
        ? Colors.red
        : primary
            ? Colors.white
            : lovio.textPrimary;

    return AnimatedPressable(
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: primary ? lovio.primaryGradient : null,
          color: primary
              ? null
              : destructive
                  ? Colors.red.withOpacity(0.08)
                  : lovio.background,
          borderRadius: BorderRadius.circular(14),
          border: primary
              ? null
              : Border.all(
                  color: destructive
                      ? Colors.red.withOpacity(0.35)
                      : lovio.border,
                ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editorTabPill({
    required _BookEditorTab tab,
    required IconData icon,
    required String label,
    required LovioColors lovio,
  }) {
    final sel = !_isSheetCollapsed && _activeTab == tab;
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: LovioStudioPill(
        label: label,
        icon: icon,
        selected: sel,
        onTap: () => _openBookTab(tab),
      ),
    );
  }

  Widget _spreadPill({
    required LovioColors lovio,
    required String label,
    required bool selected,
    bool accentOutline = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, top: 2, bottom: 2),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            gradient: selected ? lovio.primaryGradient : null,
            color: selected
                ? null
                : accentOutline
                    ? lovio.accent.withOpacity(0.10)
                    : lovio.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : accentOutline
                      ? lovio.accent.withOpacity(0.35)
                      : lovio.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : accentOutline
                        ? lovio.accent
                        : lovio.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _studioCircleButton({
    required LovioColors lovio,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: lovio.surface,
          shape: BoxShape.circle,
          border: Border.all(color: lovio.border),
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          icon: Icon(icon, size: 16, color: lovio.textPrimary),
          onPressed: onTap,
        ),
      ),
    );
  }

  Widget _darkGlassPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool accent = false,
    LovioColors? lovio,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: accent && lovio != null
              ? lovio.accent.withOpacity(0.85)
              : Colors.black.withOpacity(0.55),
          child: InkWell(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.28)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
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
      ),
    );
  }
}

class _MiniBookTemplatesSheet extends StatefulWidget {
  final String activeTemplateId;
  final ValueChanged<MiniBookDocument> onSelectTemplate;

  const _MiniBookTemplatesSheet({
    required this.activeTemplateId,
    required this.onSelectTemplate,
  });

  @override
  State<_MiniBookTemplatesSheet> createState() =>
      _MiniBookTemplatesSheetState();
}

class _MiniBookTemplatesSheetState extends State<_MiniBookTemplatesSheet> {
  MiniBookCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final templates = _selectedCategory == null
        ? MiniBookTemplates.allTemplates
        : MiniBookTemplates.allTemplates
            .where((t) => t.category == _selectedCategory)
            .toList();

    return LovioExpandableGlassSheet(
      icon: Icons.auto_stories_rounded,
      title: 'Book Templates',
      subtitle: 'Pick a ready-made style & customize every page',
      initialHeightFraction: 0.50,
      maxHeightFraction: 0.60,
      bodyBuilder: (context, _) => Column(
        children: [
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: LovioStudioPill(
                    label: 'All (${MiniBookTemplates.allTemplates.length})',
                    selected: _selectedCategory == null,
                    onTap: () => setState(() => _selectedCategory = null),
                  ),
                ),
                for (final cat in MiniBookCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: LovioStudioPill(
                      label: '${cat.emoji} ${cat.label}',
                      selected: _selectedCategory == cat,
                      onTap: () => setState(() => _selectedCategory = cat),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(context).padding.bottom + 18,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.80,
              ),
              itemCount: templates.length,
              itemBuilder: (context, idx) {
                final tpl = templates[idx];
                final isSelected = tpl.id == widget.activeTemplateId;
                final colors = tpl.frontCover.themeColors
                    .map((c) => Color(c))
                    .toList();

                return AnimatedPressable(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).pop();
                    widget.onSelectTemplate(tpl);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: lovio.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? lovio.accent : lovio.border,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: colors,
                              ),
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  tpl.frontCover.badgeEmoji,
                                  style: const TextStyle(fontSize: 24),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tpl.frontCover.title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: CardCanvasSpec.resolveGoogleFontStyle(
                                    tpl.frontCover.fontFamily,
                                  ).copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tpl.category.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: lovio.accent,
                                ),
                              ),
                              Text(
                                '${tpl.pages.length} inner pages',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: lovio.textSecondary,
                                ),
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
    );
  }
}

class _ManageBookPagesSheet extends ConsumerWidget {
  final ValueChanged<int> onPageSelected;

  const _ManageBookPagesSheet({required this.onPageSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lovio = context.lovioColors;
    final st = ref.watch(shortBookProvider);
    final notifier = ref.read(shortBookProvider.notifier);
    final pages = st.document.pages;

    return LovioExpandableGlassSheet(
      icon: Icons.layers_rounded,
      title: 'Book Pages (${pages.length})',
      subtitle: 'Drag to rearrange, duplicate, or add pages',
      initialHeightFraction: 0.46,
      maxHeightFraction: 0.60,
      trailing: AnimatedPressable(
        onPressed: () {
          notifier.addInnerPage();
          Navigator.of(context).pop();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            gradient: lovio.primaryGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            '+ Page',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      bodyBuilder: (context, _) => ReorderableListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.of(context).padding.bottom + 20,
        ),
        itemCount: pages.length,
        onReorder: notifier.reorderInnerPages,
        itemBuilder: (context, idx) {
          final p = pages[idx];
          return Container(
            key: ValueKey<String>(p.id),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: lovio.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: lovio.border),
            ),
            child: ListTile(
              leading: CircleAvatar(
                radius: 15,
                backgroundColor: lovio.accent.withOpacity(0.14),
                child: Text(
                  '${idx + 1}',
                  style: TextStyle(
                    color: lovio.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Text(
                p.heading.isNotEmpty ? p.heading : 'Page ${idx + 1}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleSmall(color: lovio.textPrimary),
              ),
              subtitle: Text(
                '${p.layout.label} • ${p.elements.length} extras',
                style: AppTextStyles.labelSmall(color: lovio.textSecondary),
              ),
              onTap: () {
                Navigator.of(context).pop();
                onPageSelected(idx + 1);
              },
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    tooltip: 'Duplicate',
                    onPressed: () => notifier.duplicateInnerPage(idx),
                  ),
                  if (pages.length > 1)
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 18, color: Colors.red),
                      tooltip: 'Delete',
                      onPressed: () => notifier.deleteInnerPage(idx),
                    ),
                  const Icon(Icons.drag_handle_rounded, size: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MiniBookShareSheet extends ConsumerStatefulWidget {
  const _MiniBookShareSheet();

  @override
  ConsumerState<_MiniBookShareSheet> createState() =>
      _MiniBookShareSheetState();
}

class _MiniBookShareSheetState extends ConsumerState<_MiniBookShareSheet> {
  static const _channel = MethodChannel('app.lovio/native_share');
  late final TextEditingController _msgController;
  bool _isCopied = false;
  bool _isSyncing = true;
  bool _isSynced = false;

  @override
  void initState() {
    super.initState();
    _msgController = TextEditingController(
      text:
          "Hey! I made a mini book filled with special memories just for you 📖❤️ Open and flip through every page!",
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final ok = await ref.read(shortBookProvider.notifier).uploadForSharing();
      if (mounted) {
        setState(() {
          _isSyncing = false;
          _isSynced = ok;
        });
      }
    });
  }

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  String _shareUrl(MiniBookDocument doc) =>
      'https://lovio-e5990.web.app/p/${doc.shareToken}';

  Future<void> _nativeShare(MiniBookDocument doc) async {
    HapticFeedback.mediumImpact();
    final msg = _msgController.text.trim();
    final url = _shareUrl(doc);
    final payload = '''
📖 *${doc.frontCover.title}*

$msg

👉 Open Mini Book:
$url

📱 In Lovio App:
lovio://p/${doc.shareToken}''';
    unawaited(Clipboard.setData(ClipboardData(text: payload)).catchError((_) {}));
    try {
      await _channel.invokeMethod('shareText', {
        'text': payload,
        'title': 'Share Lovio Mini Book',
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Book link copied to clipboard')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final doc = ref.watch(shortBookProvider.select((s) => s.document));
    final url = _shareUrl(doc);

    return LovioExpandableGlassSheet(
      icon: Icons.menu_book_rounded,
      title: 'Share Mini Book',
      subtitle: _isSyncing
          ? 'Syncing book pages...'
          : _isSynced
              ? 'Live interactive book link ready'
              : '${doc.totalSpreads} spreads ready to share',
      initialHeightFraction: 0.50,
      maxHeightFraction: 0.60,
      bodyBuilder: (context, _) => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              decoration: BoxDecoration(
                color: lovio.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: lovio.accent.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.link_rounded, color: lovio.accent, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SelectableText(
                      url,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: lovio.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedPressable(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: url));
                      setState(() => _isCopied = true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _isCopied ? 'Copied' : 'Copy Link',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _msgController,
              maxLines: 2,
              style: TextStyle(fontSize: 13, color: lovio.textPrimary),
              decoration: InputDecoration(
                labelText: 'Sharing Message',
                filled: true,
                fillColor: lovio.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: lovio.border),
                ),
              ),
            ),
          ],
        ),
      ),
      footer: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
          child: SizedBox(
            width: double.infinity,
            child: AnimatedPressable(
              onPressed: () => _nativeShare(doc),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: lovio.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: lovio.glow,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.ios_share_rounded, color: Colors.white, size: 19),
                    SizedBox(width: 8),
                    Text(
                      'Share Mini Book',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Redesigned 3-field Text Editing Bottom Sheet with clear slot roles,
/// instant preview updates, and integrated formatting/alignment tools.
class _BookTextEditorSheet extends ConsumerStatefulWidget {
  final TextEditingController primaryCtrl;
  final TextEditingController secondaryCtrl;
  final TextEditingController tertiaryCtrl;
  final List<String> bookFonts;
  final List<int> textSwatches;

  const _BookTextEditorSheet({
    required this.primaryCtrl,
    required this.secondaryCtrl,
    required this.tertiaryCtrl,
    required this.bookFonts,
    required this.textSwatches,
  });

  @override
  ConsumerState<_BookTextEditorSheet> createState() =>
      _BookTextEditorSheetState();
}

class _BookTextEditorSheetState extends ConsumerState<_BookTextEditorSheet> {
  int _sectionIndex = 0; // 0 = 3 Text Slots, 1 = Typography & Align

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final st = ref.watch(shortBookProvider);
    final notifier = ref.read(shortBookProvider.notifier);
    final doc = st.document;

    final String sheetTitle = st.isFrontCover
        ? 'Front Cover Text'
        : st.isBackCover
            ? 'Back Cover Text'
            : 'Page ${st.activeInnerPageIndex + 1} Text';

    final String primaryLabel = st.isFrontCover
        ? 'Book Cover Title'
        : st.isBackCover
            ? 'Back Cover Headline'
            : 'Page Heading';
    final String primaryDesc = st.isFrontCover
        ? 'Displayed prominently on cover center'
        : st.isBackCover
            ? 'Closing title on the back cover'
            : 'Bold headline above your story';

    final String secondaryLabel = st.isFrontCover
        ? 'Cover Subtitle'
        : st.isBackCover
            ? 'Closing Blurb'
            : 'Story / Message';
    final String secondaryDesc = st.isFrontCover
        ? 'Tagline or dedication subtitle'
        : st.isBackCover
            ? 'Short heartfelt closing paragraph'
            : 'Main narrative text on this page';

    final String tertiaryLabel = st.isFrontCover
        ? 'Cover Dedication'
        : st.isBackCover
            ? 'Signature'
            : 'Top Chapter Label';
    final String tertiaryDesc = st.isFrontCover
        ? 'Small bottom dedication line'
        : st.isBackCover
            ? 'Personal signature below blurb'
            : 'Uppercase eyebrow tag at top';

    return LovioExpandableGlassSheet(
      icon: Icons.edit_note_rounded,
      title: sheetTitle,
      subtitle: 'Edit words, fonts, alignment & spacing live',
      initialHeightFraction: 0.52,
      maxHeightFraction: 0.60,
      bodyBuilder: (context, _) => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                LovioStudioPill(
                  label: 'Words (3 Fields)',
                  icon: Icons.notes_rounded,
                  selected: _sectionIndex == 0,
                  onTap: () => setState(() => _sectionIndex = 0),
                ),
                LovioStudioPill(
                  label: 'Style & Align',
                  icon: Icons.tune_rounded,
                  selected: _sectionIndex == 1,
                  onTap: () => setState(() => _sectionIndex = 1),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_sectionIndex == 0) ...[
              _sheetRoleBox(
                ctrl: widget.primaryCtrl,
                step: '1',
                label: primaryLabel,
                desc: primaryDesc,
                lovio: lovio,
                maxLines: 1,
                onChanged: (val) {
                  if (st.isFrontCover) {
                    notifier.updateFrontCover(
                      (c) => c.copyWith(title: val),
                      recordHistory: false,
                    );
                  } else if (st.isBackCover) {
                    notifier.updateBackCover(
                      (b) => b.copyWith(headline: val),
                      recordHistory: false,
                    );
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(heading: val),
                      recordHistory: false,
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              _sheetRoleBox(
                ctrl: widget.secondaryCtrl,
                step: '2',
                label: secondaryLabel,
                desc: secondaryDesc,
                lovio: lovio,
                maxLines: st.isFrontCover ? 2 : 4,
                onChanged: (val) {
                  if (st.isFrontCover) {
                    notifier.updateFrontCover(
                      (c) => c.copyWith(subtitle: val),
                      recordHistory: false,
                    );
                  } else if (st.isBackCover) {
                    notifier.updateBackCover(
                      (b) => b.copyWith(blurb: val),
                      recordHistory: false,
                    );
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(body: val),
                      recordHistory: false,
                    );
                  }
                },
              ),
              const SizedBox(height: 10),
              _sheetRoleBox(
                ctrl: widget.tertiaryCtrl,
                step: '3',
                label: tertiaryLabel,
                desc: tertiaryDesc,
                lovio: lovio,
                maxLines: 1,
                onChanged: (val) {
                  if (st.isFrontCover) {
                    notifier.updateFrontCover(
                      (c) => c.copyWith(dedication: val),
                      recordHistory: false,
                    );
                  } else if (st.isBackCover) {
                    notifier.updateBackCover(
                      (b) => b.copyWith(signature: val),
                      recordHistory: false,
                    );
                  } else {
                    notifier.updateInnerPage(
                      st.activeInnerPageIndex,
                      (p) => p.copyWith(caption: val),
                      recordHistory: false,
                    );
                  }
                },
              ),
            ] else ...[
              if (st.isBackCover)
                LovioSectionCard(
                  icon: Icons.sync_lock_rounded,
                  title: 'Synced With Front Cover',
                  child: Text(
                    'Back Cover typography automatically matches your Front Cover (${doc.frontCover.fontFamily}).',
                    style: AppTextStyles.bodySmall(color: lovio.textSecondary),
                  ),
                )
              else ...[
                LovioSectionCard(
                  icon: Icons.font_download_rounded,
                  title: 'Font Family',
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.bookFonts.map((font) {
                        final activeFont = st.isFrontCover
                            ? doc.frontCover.fontFamily
                            : doc.pages[st.activeInnerPageIndex].fontFamily;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: LovioStudioPill(
                            label: font,
                            textStyle: CardCanvasSpec.resolveGoogleFontStyle(font)
                                .copyWith(fontSize: 12),
                            selected: activeFont == font,
                            onTap: () {
                              if (st.isFrontCover) {
                                notifier.updateFrontCover(
                                    (c) => c.copyWith(fontFamily: font));
                              } else {
                                notifier.updateInnerPage(
                                  st.activeInnerPageIndex,
                                  (p) => p.copyWith(fontFamily: font),
                                );
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                if (!st.isFrontCover) ...[
                  const SizedBox(height: 10),
                  LovioSectionCard(
                    icon: Icons.format_align_center_rounded,
                    title: 'Format, Align & Spacing',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            LovioStudioPill(
                              label: 'Bold',
                              selected:
                                  doc.pages[st.activeInnerPageIndex].isBold,
                              onTap: () => notifier.updateInnerPage(
                                st.activeInnerPageIndex,
                                (p) => p.copyWith(isBold: !p.isBold),
                              ),
                            ),
                            LovioStudioPill(
                              label: 'Italic',
                              selected:
                                  doc.pages[st.activeInnerPageIndex].isItalic,
                              onTap: () => notifier.updateInnerPage(
                                st.activeInnerPageIndex,
                                (p) => p.copyWith(isItalic: !p.isItalic),
                              ),
                            ),
                            for (final a in const ['left', 'center', 'right'])
                              LovioStudioPill(
                                label: a[0].toUpperCase() + a.substring(1),
                                selected:
                                    doc.pages[st.activeInnerPageIndex].textAlign ==
                                        a,
                                onTap: () => notifier.updateInnerPage(
                                  st.activeInnerPageIndex,
                                  (p) => p.copyWith(textAlign: a),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              'Size (${doc.pages[st.activeInnerPageIndex].fontSize.round()})',
                              style: AppTextStyles.labelSmall(
                                  color: lovio.textSecondary),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: lovioModernSliderTheme(context, lovio),
                                child: Slider(
                                  value: doc
                                      .pages[st.activeInnerPageIndex].fontSize
                                      .clamp(12.0, 22.0),
                                  min: 12.0,
                                  max: 22.0,
                                  onChanged: (v) => notifier.updateInnerPage(
                                    st.activeInnerPageIndex,
                                    (p) => p.copyWith(fontSize: v),
                                    recordHistory: false,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text('Spacing',
                                style: AppTextStyles.labelSmall(
                                    color: lovio.textSecondary)),
                            Expanded(
                              child: SliderTheme(
                                data: lovioModernSliderTheme(context, lovio),
                                child: Slider(
                                  value: doc.pages[st.activeInnerPageIndex]
                                      .letterSpacing
                                      .clamp(-0.5, 4.0),
                                  min: -0.5,
                                  max: 4.0,
                                  onChanged: (v) => notifier.updateInnerPage(
                                    st.activeInnerPageIndex,
                                    (p) => p.copyWith(letterSpacing: v),
                                    recordHistory: false,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                LovioSectionCard(
                  icon: Icons.palette_rounded,
                  title: 'Text Color',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.textSwatches.map((c) {
                      final activeColor = st.isFrontCover
                          ? doc.frontCover.textColor
                          : doc.pages[st.activeInnerPageIndex].textColor;
                      final sel = activeColor == c;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (st.isFrontCover) {
                            notifier.updateFrontCover(
                                (fc) => fc.copyWith(textColor: c));
                          } else {
                            notifier.updateInnerPage(
                              st.activeInnerPageIndex,
                              (p) => p.copyWith(textColor: c),
                            );
                          }
                        },
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? lovio.accent : lovio.border,
                              width: sel ? 2.5 : 1.2,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      footer: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: AnimatedPressable(
              onPressed: () {
                notifier.pushHistorySnapshot();
                Navigator.of(context).pop();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  gradient: lovio.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: lovio.glow,
                ),
                child: const Center(
                  child: Text(
                    'Done Editing',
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
        ),
      ),
    );
  }

  Widget _sheetRoleBox({
    required TextEditingController ctrl,
    required String step,
    required String label,
    required String desc,
    required LovioColors lovio,
    required int maxLines,
    required ValueChanged<String> onChanged,
  }) {
    return LovioSectionCard(
      icon: step == '1'
          ? Icons.title_rounded
          : step == '2'
              ? Icons.subject_rounded
              : Icons.label_outline_rounded,
      title: '$step • $label',
      trailing: ValueListenableBuilder<TextEditingValue>(
        valueListenable: ctrl,
        builder: (_, v, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${v.text.length}',
              style: AppTextStyles.labelSmall(color: lovio.textMuted)
                  .copyWith(fontSize: 10.5),
            ),
            if (v.text.isNotEmpty) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  ctrl.clear();
                  onChanged('');
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded,
                      size: 14, color: lovio.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            desc,
            style: AppTextStyles.labelSmall(color: lovio.textMuted)
                .copyWith(fontSize: 10.5),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: ctrl,
            maxLines: maxLines,
            style: TextStyle(fontSize: 14, color: lovio.textPrimary),
            decoration: InputDecoration(
              hintText: 'Write $label...',
              filled: true,
              fillColor: lovio.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: lovio.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: lovio.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: lovio.accent, width: 1.5),
              ),
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
