import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../constants/mini_book_templates.dart';
import '../../constants/sample_gallery_presets.dart';
import '../../domain/entities/mini_book_document.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';
import '../view_models/short_book_view_model.dart';
import '../widgets/interactive_mini_book_view.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/lovio_modern_sheet.dart';
import '../widgets/page_animated_background.dart';
import '../widgets/page_share_sheet.dart';
import '../widgets/surprise_opening_view.dart';

class SamplePreviewGalleryScreen extends ConsumerStatefulWidget {
  final String initialCategory;

  const SamplePreviewGalleryScreen({
    super.key,
    this.initialCategory = 'page',
  });

  @override
  ConsumerState<SamplePreviewGalleryScreen> createState() =>
      _SamplePreviewGalleryScreenState();
}

class _SamplePreviewGalleryScreenState
    extends ConsumerState<SamplePreviewGalleryScreen> {
  static const Uuid _uuid = Uuid();
  late String _category;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  List<SampleGalleryItem> get _pageBasedSamples {
    switch (_category) {
      case 'card':
        return SampleGalleryPresets.cardSamples;
      case 'loveLetter':
        return SampleGalleryPresets.letterSamples;
      case 'page':
      default:
        return SampleGalleryPresets.pageSamples;
    }
  }

  String get _headerTitle {
    switch (_category) {
      case 'shortBook':
        return 'Short Book Samples';
      case 'card':
        return 'Greeting Card Samples';
      case 'loveLetter':
        return 'Love Letter Samples';
      case 'page':
      default:
        return 'Page Sample Gallery';
    }
  }

  PageDocument _cloneSamplePage(PageDocument src) {
    final now = DateTime.now();
    final newId = _uuid.v4();
    final newToken = _uuid.v4().replaceAll('-', '').substring(0, 10);
    final clonedElements =
        src.elements.map((e) => e.copyWith(id: _uuid.v4())).toList();

    return src.copyWith(
      id: newId,
      shareToken: newToken,
      elements: clonedElements,
      createdAt: now,
      updatedAt: now,
    );
  }

  void _customizePageSample(PageDocument src) {
    HapticFeedback.lightImpact();
    final cloned = _cloneSamplePage(src);
    ref.read(pageEditorProvider.notifier).loadDocument(cloned);
    context.push(AppRoutes.createPageEditor);
  }

  Future<void> _sharePageSample(PageDocument src) async {
    HapticFeedback.mediumImpact();
    final cloned = _cloneSamplePage(src);
    ref.read(pageEditorProvider.notifier).loadDocument(cloned);
    await PageShareSheet.show(context);
  }

  void _customizeBookSample(MiniBookDocument tpl) {
    HapticFeedback.lightImpact();
    ref.read(shortBookProvider.notifier).startFromTemplate(tpl, freshCopy: true);
    context.push(AppRoutes.createShortBook);
  }

  Future<void> _shareBookSample(MiniBookDocument tpl) async {
    HapticFeedback.mediumImpact();
    ref.read(shortBookProvider.notifier).startFromTemplate(tpl, freshCopy: true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (_) => const _QuickBookShareSheet(),
    );
  }

  void _openInteractivePagePreview(SampleGalleryItem item) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (ctx) => _SamplePageInteractiveModal(
        item: item,
        onCustomize: () {
          Navigator.of(ctx).pop();
          _customizePageSample(item.document);
        },
        onShare: () {
          Navigator.of(ctx).pop();
          _sharePageSample(item.document);
        },
      ),
    );
  }

  void _openInteractiveBookPreview(MiniBookDocument tpl) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.68),
      builder: (ctx) => _SampleBookInteractiveModal(
        book: tpl,
        onCustomize: () {
          Navigator.of(ctx).pop();
          _customizeBookSample(tpl);
        },
        onShare: () {
          Navigator.of(ctx).pop();
          _shareBookSample(tpl);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final isBooks = _category == 'shortBook';
    final bookSamples = MiniBookTemplates.allTemplates;
    final cardSamples = _pageBasedSamples;

    return Scaffold(
      backgroundColor: lovio.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.create);
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _headerTitle,
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: lovio.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Preview live, personalize & share instantly',
                          style: AppTextStyles.labelSmall(
                            color: lovio.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: lovio.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${isBooks ? bookSamples.length : cardSamples.length} Samples',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Category Filter Strip
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final item in const [
                    ('page', 'Pages'),
                    ('shortBook', 'Short Books'),
                    ('card', 'Cards'),
                    ('loveLetter', 'Love Letters'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: LovioStudioPill(
                        label: item.$2,
                        selected: _category == item.$1,
                        onTap: () => setState(() => _category = item.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Gallery Grid
            Expanded(
              child: isBooks
                  ? GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.64,
                      ),
                      itemCount: bookSamples.length,
                      itemBuilder: (context, idx) {
                        final tpl = bookSamples[idx];
                        return _BookSampleCard(
                          book: tpl,
                          lovio: lovio,
                          onPreview: () => _openInteractiveBookPreview(tpl),
                          onModify: () => _customizeBookSample(tpl),
                        );
                      },
                    )
                  : GridView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.60,
                      ),
                      itemCount: cardSamples.length,
                      itemBuilder: (context, idx) {
                        final sample = cardSamples[idx];
                        return _PageSampleCard(
                          item: sample,
                          lovio: lovio,
                          onPreview: () => _openInteractivePagePreview(sample),
                          onModify: () =>
                              _customizePageSample(sample.document),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageSampleCard extends StatelessWidget {
  final SampleGalleryItem item;
  final LovioColors lovio;
  final VoidCallback onPreview;
  final VoidCallback onModify;

  const _PageSampleCard({
    required this.item,
    required this.lovio,
    required this.onPreview,
    required this.onModify,
  });

  @override
  Widget build(BuildContext context) {
    final doc = item.document;
    final colors = doc.background.gradientColors.length >= 2
        ? doc.background.gradientColors.map((c) => Color(c)).toList()
        : [lovio.primary, lovio.accent];
    final firstTextColor = doc.elements
            .where((e) => e.type == PageElementType.text)
            .map((e) => Color(e.textColor ?? 0xFFFFFFFF))
            .firstOrNull ??
        Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: lovio.border),
        boxShadow: AppShadows.softCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live Miniature Visual Card Preview
          Expanded(
            child: GestureDetector(
              onTap: onPreview,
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.28),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            item.tag,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      doc.elements
                              .where((e) => e.type == PageElementType.sticker)
                              .firstOrNull
                              ?.stickerSymbol ??
                          '✨',
                      style: const TextStyle(fontSize: 26),
                    ),
                    Text(
                      doc.writtenMessage,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 11.5,
                        height: 1.35,
                        fontStyle: FontStyle.italic,
                        color: firstTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Title & Action Buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall(color: lovio.textPrimary)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: lovio.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: onPreview,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: lovio.background,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: lovio.border),
                          ),
                          child: Center(
                            child: Text(
                              'Preview',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: lovio.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: GestureDetector(
                        onTap: onModify,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            gradient: lovio.primaryGradient,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Center(
                            child: Text(
                              'Customize',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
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
      ),
    );
  }
}

class _BookSampleCard extends StatelessWidget {
  final MiniBookDocument book;
  final LovioColors lovio;
  final VoidCallback onPreview;
  final VoidCallback onModify;

  const _BookSampleCard({
    required this.book,
    required this.lovio,
    required this.onPreview,
    required this.onModify,
  });

  @override
  Widget build(BuildContext context) {
    final colors = book.frontCover.themeColors.length >= 2
        ? book.frontCover.themeColors.map((c) => Color(c)).toList()
        : [const Color(0xFF831843), const Color(0xFFDB2777)];

    return Container(
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: lovio.border),
        boxShadow: AppShadows.softCard,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onPreview,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                ),
                child: Stack(
                  children: [
                    // Book Spine Strip
                    Positioned(
                      top: 0,
                      bottom: 0,
                      left: 0,
                      width: 12,
                      child: Container(
                        color: Colors.black.withOpacity(0.24),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Align(
                            alignment: Alignment.topRight,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.28),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                book.category.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                book.frontCover.badgeEmoji,
                                style: const TextStyle(fontSize: 28),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                book.frontCover.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: CardCanvasSpec.resolveGoogleFontStyle(
                                  book.frontCover.fontFamily,
                                ).copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${book.totalSpreads} spreads',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withOpacity(0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall(color: lovio.textPrimary)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: onPreview,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: lovio.background,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: lovio.border),
                          ),
                          child: Center(
                            child: Text(
                              'Read',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: lovio.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: GestureDetector(
                        onTap: onModify,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            gradient: lovio.primaryGradient,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Center(
                            child: Text(
                              'Customize',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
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
      ),
    );
  }
}

class _SamplePageInteractiveModal extends StatefulWidget {
  final SampleGalleryItem item;
  final VoidCallback onCustomize;
  final VoidCallback onShare;

  const _SamplePageInteractiveModal({
    required this.item,
    required this.onCustomize,
    required this.onShare,
  });

  @override
  State<_SamplePageInteractiveModal> createState() =>
      _SamplePageInteractiveModalState();
}

class _SamplePageInteractiveModalState
    extends State<_SamplePageInteractiveModal> {
  late bool _revealed;

  @override
  void initState() {
    super.initState();
    _revealed = !widget.item.document.hasSurpriseIntro;
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final doc = widget.item.document;

    return LovioGlassSheetContainer(
      maxHeightFraction: 0.90,
      padding: EdgeInsets.fromLTRB(
        18,
        4,
        18,
        MediaQuery.of(context).padding.bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          LovioGlassSheetHeader(
            icon: Icons.auto_awesome_rounded,
            title: doc.title,
            subtitle: widget.item.subtitle,
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: AspectRatio(
              aspectRatio: 360 / 560,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: _revealed
                    ? PageAnimatedBackground(
                        config: doc.background,
                        child: Center(
                          child: LovioLogicalCardLayer(
                            document: doc,
                            includeBackground: false,
                          ),
                        ),
                      )
                    : SurpriseOpeningView(
                        document: doc,
                        isEmbeddedPreview: true,
                        onRevealed: () => setState(() => _revealed = true),
                        onBack: () {},
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AnimatedPressable(
                  onPressed: widget.onCustomize,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      gradient: lovio.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: lovio.glow,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit_rounded, color: Colors.white, size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Modify & Edit',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedPressable(
                onPressed: widget.onShare,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  decoration: BoxDecoration(
                    color: lovio.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: lovio.accent.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.ios_share_rounded,
                          color: lovio.accent, size: 17),
                      const SizedBox(width: 6),
                      Text(
                        'Share',
                        style: TextStyle(
                          color: lovio.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SampleBookInteractiveModal extends StatefulWidget {
  final MiniBookDocument book;
  final VoidCallback onCustomize;
  final VoidCallback onShare;

  const _SampleBookInteractiveModal({
    required this.book,
    required this.onCustomize,
    required this.onShare,
  });

  @override
  State<_SampleBookInteractiveModal> createState() =>
      _SampleBookInteractiveModalState();
}

class _SampleBookInteractiveModalState
    extends State<_SampleBookInteractiveModal> {
  int _spreadIdx = 0;

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;

    return LovioGlassSheetContainer(
      maxHeightFraction: 0.90,
      padding: EdgeInsets.fromLTRB(
        18,
        4,
        18,
        MediaQuery.of(context).padding.bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          LovioGlassSheetHeader(
            icon: Icons.menu_book_rounded,
            title: widget.book.frontCover.title,
            subtitle:
                '${widget.book.category.label} • Swipe or tap arrows to turn pages',
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: InteractiveMiniBookView(
              document: widget.book,
              currentSpreadIndex: _spreadIdx,
              onSpreadChanged: (next) => setState(() => _spreadIdx = next),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AnimatedPressable(
                  onPressed: widget.onCustomize,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration: BoxDecoration(
                      gradient: lovio.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: lovio.glow,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit_rounded, color: Colors.white, size: 17),
                        SizedBox(width: 6),
                        Text(
                          'Customize Book',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedPressable(
                onPressed: widget.onShare,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  decoration: BoxDecoration(
                    color: lovio.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: lovio.accent.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.ios_share_rounded,
                          color: lovio.accent, size: 17),
                      const SizedBox(width: 6),
                      Text(
                        'Share',
                        style: TextStyle(
                          color: lovio.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickBookShareSheet extends ConsumerStatefulWidget {
  const _QuickBookShareSheet();

  @override
  ConsumerState<_QuickBookShareSheet> createState() =>
      _QuickBookShareSheetState();
}

class _QuickBookShareSheetState extends ConsumerState<_QuickBookShareSheet> {
  static const _channel = MethodChannel('app.lovio/native_share');
  late final TextEditingController _msgCtrl;
  bool _copied = false;
  bool _syncing = true;
  bool _synced = false;
  Future<bool>? _syncFuture;

  @override
  void initState() {
    super.initState();
    _msgCtrl = TextEditingController(
      text:
          "Hey! I made a mini book just for you 📖❤️ Tap the link to turn every page!",
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _runSync();
    });
  }

  Future<bool> _runSync() async {
    setState(() => _syncing = true);
    final fut = ref.read(shortBookProvider.notifier).uploadForSharing();
    _syncFuture = fut;
    final ok = await fut;
    if (mounted) {
      setState(() {
        _syncing = false;
        _synced = ok;
      });
    }
    return ok;
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final doc = ref.watch(shortBookProvider.select((s) => s.document));
    final url = 'https://lovio-e5990.web.app/p/${doc.shareToken}';

    return LovioGlassSheetContainer(
      maxHeightFraction: 0.72,
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.of(context).viewInsets.bottom +
            MediaQuery.of(context).padding.bottom +
            20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            LovioGlassSheetHeader(
              icon: Icons.menu_book_rounded,
              title: 'Share Mini Book',
              subtitle: _syncing
                  ? 'Syncing book link...'
                  : _synced
                      ? 'Book link is live'
                      : 'Ready to share',
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              decoration: BoxDecoration(
                color: lovio.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: lovio.border),
              ),
              child: Row(
                children: [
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
                      setState(() => _copied = true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: lovio.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _copied ? 'Copied' : 'Copy Link',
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
              controller: _msgCtrl,
              maxLines: 2,
              style: TextStyle(fontSize: 13, color: lovio.textPrimary),
              decoration: InputDecoration(
                labelText: 'Message',
                filled: true,
                fillColor: lovio.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: AnimatedPressable(
                onPressed: () async {
                  if (_syncing && _syncFuture != null) {
                    await _syncFuture;
                  } else if (!_synced) {
                    await _runSync();
                  }
                  if (!mounted) return;
                  final freshDoc = ref.read(shortBookProvider).document;
                  final freshUrl =
                      'https://lovio-e5990.web.app/p/${freshDoc.shareToken}';
                  final text = '${_msgCtrl.text.trim()}\n\n$freshUrl';
                  unawaited(
                    Clipboard.setData(ClipboardData(text: text))
                        .catchError((_) {}),
                  );
                  try {
                    await _channel.invokeMethod('shareText', {
                      'text': text,
                      'title': 'Share Mini Book',
                    });
                  } catch (_) {}
                },
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: lovio.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: lovio.glow,
                  ),
                  child: Center(
                    child: Text(
                      _syncing ? 'Publishing Book...' : 'Share Now',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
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
}
