import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/mini_book_document.dart';
import '../../domain/entities/page_document.dart';
import 'animated_sticker_widget.dart';
import 'lovio_card_canvas.dart';
import 'page_animated_background.dart';
import 'photo_shape_widget.dart';

/// Interactive, 3D page-turning Mini Book renderer displaying:
/// - Stacked page edges & spine crease shadow
/// - Front Cover (spread 0), Inner Pages (1..N), and theme-matched Back Cover (N+1)
/// - Realistic 3D page-turn perspective transition on swipe or button tap
/// - Optional interactive multi-element selection & dragging on inner pages
class InteractiveMiniBookView extends StatefulWidget {
  final MiniBookDocument document;
  final int currentSpreadIndex;
  final ValueChanged<int> onSpreadChanged;
  final bool showControls;
  final VoidCallback? onTapCurrentPage;
  final String? selectedElementId;
  final ValueChanged<String?>? onSelectElement;
  final VoidCallback? onElementDragStart;
  final void Function(String elementId, Offset delta)? onElementDragUpdate;

  const InteractiveMiniBookView({
    super.key,
    required this.document,
    required this.currentSpreadIndex,
    required this.onSpreadChanged,
    this.showControls = true,
    this.onTapCurrentPage,
    this.selectedElementId,
    this.onSelectElement,
    this.onElementDragStart,
    this.onElementDragUpdate,
  });

  @override
  State<InteractiveMiniBookView> createState() =>
      _InteractiveMiniBookViewState();
}

class _InteractiveMiniBookViewState extends State<InteractiveMiniBookView> {
  bool _flippingForward = true;

  @override
  void didUpdateWidget(covariant InteractiveMiniBookView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentSpreadIndex != oldWidget.currentSpreadIndex) {
      _flippingForward =
          widget.currentSpreadIndex >= oldWidget.currentSpreadIndex;
    }
  }

  void _turnPrevious() {
    if (widget.currentSpreadIndex <= 0) return;
    HapticFeedback.selectionClick();
    widget.onSpreadChanged(widget.currentSpreadIndex - 1);
  }

  void _turnNext() {
    if (widget.currentSpreadIndex >= widget.document.totalSpreads - 1) return;
    HapticFeedback.selectionClick();
    widget.onSpreadChanged(widget.currentSpreadIndex + 1);
  }

  String _spreadLabel() {
    if (widget.currentSpreadIndex == 0) return 'Front Cover';
    if (widget.currentSpreadIndex >= widget.document.pages.length + 1) {
      return 'Back Cover';
    }
    return 'Page ${widget.currentSpreadIndex} of ${widget.document.pages.length}';
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.document.totalSpreads;
    final idx = widget.currentSpreadIndex.clamp(0, total - 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double controlsH = widget.showControls ? 46.0 : 0.0;

        // Intrinsic book dimensions
        const double bookNativeW = 280.0;
        const double bookNativeH = 390.0;
        const double bookAspect = bookNativeH / bookNativeW;

        final double availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : bookNativeW + 24.0;
        final double availH = constraints.maxHeight.isFinite
            ? math.max(168.0, constraints.maxHeight - controlsH - 10.0)
            : bookNativeH;

        // Scale to fill as much of the available space as possible while
        // maintaining the native 280×390 aspect ratio.
        final double scaleByW = availW / bookNativeW;
        final double scaleByH = availH / bookNativeH;
        final double scale =
            math.min(scaleByW, scaleByH).clamp(0.4, 2.8);

        final double bookW = (bookNativeW * scale).clamp(112.0, availW);
        final double bookH = bookW * bookAspect;

        return SizedBox(
          width: constraints.maxWidth.isFinite ? constraints.maxWidth : bookW,
          height: constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : bookH + controlsH + 10.0,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: bookW,
                height: bookH,
                child: GestureDetector(
                  onTap: () {
                    if (widget.onSelectElement != null &&
                        widget.selectedElementId != null) {
                      widget.onSelectElement!(null);
                    }
                    widget.onTapCurrentPage?.call();
                  },
                  onHorizontalDragEnd: (details) {
                    final v = details.primaryVelocity ?? 0.0;
                    if (v < -220) {
                      _turnNext();
                    } else if (v > 220) {
                      _turnPrevious();
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 3D Stacked Paper Thickness Effect behind the cover/pages
                      Positioned(
                        top: 5,
                        bottom: 5,
                        right: -6,
                        left: 10,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7E2D8),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(14),
                              left: Radius.circular(6),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.28),
                                blurRadius: 24,
                                offset: const Offset(4, 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 2.5,
                        bottom: 2.5,
                        right: -3,
                        left: 5,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F1E8),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(14),
                              left: Radius.circular(6),
                            ),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.08),
                            ),
                          ),
                        ),
                      ),

                      // Realistic 3D Perspective Page Turn Animation
                      Positioned.fill(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 520),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            return AnimatedBuilder(
                              animation: animation,
                              child: child,
                              builder: (context, innerChild) {
                                final isEntering =
                                    (child.key as ValueKey<int>?)?.value == idx;
                                final t = animation.value;
                                double angle;
                                if (_flippingForward) {
                                  angle = isEntering
                                      ? (1.0 - t) * (math.pi * 0.48)
                                      : -(1.0 - t) * (math.pi * 0.48);
                                } else {
                                  angle = isEntering
                                      ? -(1.0 - t) * (math.pi * 0.48)
                                      : (1.0 - t) * (math.pi * 0.48);
                                }

                                final opacity = (t * 1.4).clamp(0.0, 1.0);
                                return Opacity(
                                  opacity: opacity,
                                  child: Transform(
                                    alignment: _flippingForward
                                        ? (isEntering
                                            ? Alignment.centerRight
                                            : Alignment.centerLeft)
                                        : (isEntering
                                            ? Alignment.centerLeft
                                            : Alignment.centerRight),
                                    transform: Matrix4.identity()
                                      ..setEntry(3, 2, 0.0014)
                                      ..rotateY(angle),
                                    child: innerChild,
                                  ),
                                );
                              },
                            );
                          },
                          child: _BookPageFrame(
                            key: ValueKey<int>(idx),
                            document: widget.document,
                            spreadIndex: idx,
                            selectedElementId: widget.selectedElementId,
                            onSelectElement: widget.onSelectElement,
                            onElementDragStart: widget.onElementDragStart,
                            onElementDragUpdate: widget.onElementDragUpdate,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.showControls) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TurnCircleButton(
                      icon: Icons.chevron_left_rounded,
                      enabled: idx > 0,
                      onTap: _turnPrevious,
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.18)),
                      ),
                      child: Text(
                        _spreadLabel(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _TurnCircleButton(
                      icon: Icons.chevron_right_rounded,
                      enabled: idx < total - 1,
                      onTap: _turnNext,
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TurnCircleButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _TurnCircleButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled
              ? Colors.black.withOpacity(0.62)
              : Colors.black.withOpacity(0.22),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withOpacity(enabled ? 0.30 : 0.10),
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? Colors.white : Colors.white38,
        ),
      ),
    );
  }
}

class _BookPageFrame extends StatelessWidget {
  final MiniBookDocument document;
  final int spreadIndex;
  final String? selectedElementId;
  final ValueChanged<String?>? onSelectElement;
  final VoidCallback? onElementDragStart;
  final void Function(String elementId, Offset delta)? onElementDragUpdate;

  const _BookPageFrame({
    super.key,
    required this.document,
    required this.spreadIndex,
    this.selectedElementId,
    this.onSelectElement,
    this.onElementDragStart,
    this.onElementDragUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFront = spreadIndex == 0;
    final bool isBack = spreadIndex >= document.pages.length + 1;

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.horizontal(
          right: Radius.circular(15),
          left: Radius.circular(5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(2, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 280,
          height: 390,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isFront)
                _FrontCoverSurface(cover: document.frontCover)
              else if (isBack)
                _BackCoverSurface(
                  frontCover: document.frontCover,
                  back: document.backCover,
                )
              else
                _InnerPageSurface(
                  page: document.pages[spreadIndex - 1],
                  pageNumber: spreadIndex,
                  totalPages: document.pages.length,
                  selectedElementId: selectedElementId,
                  onSelectElement: onSelectElement,
                  onElementDragStart: onElementDragStart,
                  onElementDragUpdate: onElementDragUpdate,
                ),

              // Realistic Left Bookbinding Spine Crease & Shadow
              Positioned(
                top: 0,
                bottom: 0,
                left: 0,
                width: isFront || isBack ? 18 : 14,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black
                              .withOpacity(isFront || isBack ? 0.34 : 0.14),
                          Colors.white.withOpacity(0.14),
                          Colors.black.withOpacity(0.08),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.28, 0.55, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrontCoverSurface extends StatelessWidget {
  final MiniBookCoverConfig cover;

  const _FrontCoverSurface({required this.cover});

  @override
  Widget build(BuildContext context) {
    final colors = cover.themeColors.length >= 2
        ? cover.themeColors.map((c) => Color(c)).toList()
        : [const Color(0xFF831843), const Color(0xFFDB2777)];
    final textColor = Color(cover.textColor);
    final accentColor = Color(cover.accentColor);
    final hasPhoto = cover.imagePath != null && cover.imagePath!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPhoto)
            Opacity(
              opacity: 0.35,
              child: _BookImageWidget(
                imagePath: cover.imagePath!,
                fit: BoxFit.cover,
              ),
            ),

          // Foil / Material Border matching coverStyle
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: accentColor.withOpacity(
                    cover.coverStyle == MiniBookCoverStyle.leatherFoil
                        ? 0.65
                        : 0.35,
                  ),
                  width:
                      cover.coverStyle == MiniBookCoverStyle.leatherFoil ? 1.6 : 1,
                ),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accentColor.withOpacity(0.4)),
                    ),
                    child: Text(
                      '${cover.badgeEmoji} ${cover.coverStyle.label.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 8.5,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 210,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (hasPhoto) ...[
                              Container(
                                width: 82,
                                height: 82,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border:
                                      Border.all(color: accentColor, width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.28),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: _BookImageWidget(
                                  imagePath: cover.imagePath!,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 10),
                            ] else ...[
                              Text(
                                cover.badgeEmoji,
                                style: const TextStyle(fontSize: 30),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              cover.title.isNotEmpty
                                  ? cover.title
                                  : 'Untitled Book',
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: CardCanvasSpec.resolveGoogleFontStyle(
                                cover.fontFamily,
                              ).copyWith(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.18,
                                color: textColor,
                              ),
                            ),
                            if (cover.subtitle.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                cover.subtitle,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  height: 1.35,
                                  color: textColor.withOpacity(0.84),
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 42,
                        height: 1.5,
                        color: accentColor.withOpacity(0.6),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cover.dedication.isNotEmpty
                            ? cover.dedication
                            : 'Made with Lovio',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.4,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Back cover consistently mirrors Front Cover's theme colors, material border,
/// font family, crest emblem, and subtle cover photo wash.
class _BackCoverSurface extends StatelessWidget {
  final MiniBookCoverConfig frontCover;
  final MiniBookBackCoverConfig back;

  const _BackCoverSurface({
    required this.frontCover,
    required this.back,
  });

  @override
  Widget build(BuildContext context) {
    final colors = frontCover.themeColors.length >= 2
        ? frontCover.themeColors.map((c) => Color(c)).toList()
        : [const Color(0xFF831843), const Color(0xFFDB2777)];
    final textColor = Color(frontCover.textColor);
    final accentColor = Color(frontCover.accentColor);
    final hasCoverPhoto =
        frontCover.imagePath != null && frontCover.imagePath!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasCoverPhoto)
            Opacity(
              opacity: 0.18,
              child: _BookImageWidget(
                imagePath: frontCover.imagePath!,
                fit: BoxFit.cover,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: accentColor.withOpacity(
                    frontCover.coverStyle == MiniBookCoverStyle.leatherFoil
                        ? 0.65
                        : 0.35,
                  ),
                  width: frontCover.coverStyle == MiniBookCoverStyle.leatherFoil
                      ? 1.6
                      : 1,
                ),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 24,
                        height: 1,
                        color: accentColor.withOpacity(0.55),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          frontCover.badgeEmoji,
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                      Container(
                        width: 24,
                        height: 1,
                        color: accentColor.withOpacity(0.55),
                      ),
                    ],
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: 210,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              back.headline.isNotEmpty
                                  ? back.headline
                                  : 'Always Yours',
                              textAlign: TextAlign.center,
                              style: CardCanvasSpec.resolveGoogleFontStyle(
                                      frontCover.fontFamily)
                                  .copyWith(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              back.blurb,
                              textAlign: TextAlign.center,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.55,
                                color: textColor.withOpacity(0.88),
                              ),
                            ),
                            if (back.signature.trim().isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Text(
                                back.signature,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  fontStyle: FontStyle.italic,
                                  color: accentColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 1.2,
                        color: accentColor.withOpacity(0.5),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'LOVIO • ${frontCover.coverStyle.label.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w700,
                          color: accentColor.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InnerPageSurface extends StatelessWidget {
  final MiniBookPage page;
  final int pageNumber;
  final int totalPages;
  final String? selectedElementId;
  final ValueChanged<String?>? onSelectElement;
  final VoidCallback? onElementDragStart;
  final void Function(String elementId, Offset delta)? onElementDragUpdate;

  const _InnerPageSurface({
    required this.page,
    required this.pageNumber,
    required this.totalPages,
    this.selectedElementId,
    this.onSelectElement,
    this.onElementDragStart,
    this.onElementDragUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final colors = page.backgroundColors.length >= 2
        ? page.backgroundColors.map((c) => Color(c)).toList()
        : [const Color(0xFFFFFBF7), const Color(0xFFFDF2F8)];
    final textColor = Color(page.textColor);
    final accentColor = Color(page.accentColor);
    final align = CardCanvasSpec.resolveTextAlign(page.textAlign);
    final hasPhoto = page.imagePath != null && page.imagePath!.isNotEmpty;
    final bodyStyle =
        CardCanvasSpec.resolveGoogleFontStyle(page.fontFamily).copyWith(
      fontSize: page.fontSize.clamp(11.0, 22.0),
      height: page.lineHeight.clamp(1.0, 2.2),
      letterSpacing: page.letterSpacing.clamp(-1.0, 4.0),
      fontWeight: page.isBold ? FontWeight.w700 : FontWeight.w500,
      fontStyle: page.isItalic ? FontStyle.italic : FontStyle.normal,
      color: textColor,
    );

    final sortedElements = List<PageElementModel>.from(page.elements)
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    Widget pageContent;
    if (page.layout == MiniBookPageLayout.fullPhotoCaption && hasPhoto) {
      pageContent = Stack(
        fit: StackFit.expand,
        children: [
          _BookImageWidget(imagePath: page.imagePath!, fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.18),
                  Colors.black.withOpacity(0.74),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 16, 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (page.heading.isNotEmpty)
                  Text(
                    page.heading,
                    textAlign: align,
                    style: bodyStyle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                const SizedBox(height: 5),
                Text(
                  page.body,
                  textAlign: align,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: bodyStyle.copyWith(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.92),
                  ),
                ),
                const SizedBox(height: 8),
                _PageFooter(
                  caption: page.caption,
                  pageNumber: pageNumber,
                  accentColor: Colors.white70,
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      pageContent = Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    page.caption.isNotEmpty
                        ? page.caption.toUpperCase()
                        : 'CHAPTER $pageNumber',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: accentColor,
                    ),
                  ),
                ),
                Text(
                  '$pageNumber / $totalPages',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: textColor.withOpacity(0.45),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(height: 1, color: accentColor.withOpacity(0.18)),
            const SizedBox(height: 10),
            Expanded(
              child: switch (page.layout) {
                MiniBookPageLayout.photoTopStory => Column(
                    children: [
                      Expanded(
                        flex: 5,
                        child: _PhotoSlotFrame(
                          imagePath: page.imagePath,
                          accentColor: accentColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (page.heading.isNotEmpty) ...[
                        Text(
                          page.heading,
                          textAlign: align,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bodyStyle.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Expanded(
                        flex: 4,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Text(
                            page.body,
                            textAlign: align,
                            style: bodyStyle.copyWith(
                              fontSize: math.min(page.fontSize, 13.5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                MiniBookPageLayout.splitMemory => Column(
                    children: [
                      if (page.heading.isNotEmpty) ...[
                        Text(
                          page.heading,
                          textAlign: align,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bodyStyle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _PhotoSlotFrame(
                                imagePath: page.imagePath,
                                accentColor: accentColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: Text(
                                  page.body,
                                  textAlign: TextAlign.left,
                                  style: bodyStyle.copyWith(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                MiniBookPageLayout.chapterSpotlight => Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accentColor.withOpacity(0.14),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accentColor.withOpacity(0.45),
                              ),
                            ),
                            child: Text(
                              '$pageNumber',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (page.heading.isNotEmpty) ...[
                            Text(
                              page.heading,
                              textAlign: align,
                              style: bodyStyle.copyWith(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            page.body,
                            textAlign: align,
                            style: bodyStyle,
                          ),
                        ],
                      ),
                    ),
                  ),
                MiniBookPageLayout.letterNote => Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: accentColor.withOpacity(0.35),
                          width: 2,
                        ),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (page.heading.isNotEmpty) ...[
                            Text(
                              page.heading,
                              textAlign: TextAlign.left,
                              style: bodyStyle.copyWith(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            page.body,
                            textAlign: align,
                            style:
                                bodyStyle.copyWith(fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ),
                MiniBookPageLayout.editorialQuote ||
                MiniBookPageLayout.fullPhotoCaption =>
                  Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasPhoto) ...[
                            SizedBox(
                              height: 92,
                              child: _PhotoSlotFrame(
                                imagePath: page.imagePath,
                                accentColor: accentColor,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (page.heading.isNotEmpty) ...[
                            Text(
                              page.heading,
                              textAlign: align,
                              style: bodyStyle.copyWith(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            page.body,
                            textAlign: align,
                            style: bodyStyle,
                          ),
                        ],
                      ),
                    ),
                  ),
              },
            ),
            const SizedBox(height: 6),
            _PageFooter(
              caption: '',
              pageNumber: pageNumber,
              accentColor: textColor.withOpacity(0.45),
            ),
          ],
        ),
      );
    }

    final Widget baseBackground = page.backgroundConfig != null
        ? PageAnimatedBackground(
            config: page.backgroundConfig!,
            child: const SizedBox.expand(),
          )
        : Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
            ),
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        baseBackground,
        pageContent,
        if (page.borderStyle != MiniBookPageBorderStyle.none)
          IgnorePointer(
            child: CustomPaint(
              painter: _BookPageBorderPainter(
                style: page.borderStyle,
                color: Color(page.borderColor),
                strokeWidth: page.borderWidth,
              ),
            ),
          ),
        // Freeform multi-element layer (Texts, Framed Photos, Animated Stickers)
        for (final el in sortedElements)
          _BookPageElementLayer(
            key: ValueKey<String>(el.id),
            element: el,
            isSelected: selectedElementId == el.id,
            onTap: onSelectElement != null
                ? () {
                    HapticFeedback.selectionClick();
                    onSelectElement!(el.id);
                  }
                : null,
            onDragStart: onElementDragStart,
            onDragUpdate: onElementDragUpdate != null
                ? (delta) => onElementDragUpdate!(el.id, delta)
                : null,
          ),
      ],
    );
  }
}

class _BookPageElementLayer extends StatelessWidget {
  final PageElementModel element;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onDragStart;
  final ValueChanged<Offset>? onDragUpdate;

  const _BookPageElementLayer({
    super.key,
    required this.element,
    required this.isSelected,
    this.onTap,
    this.onDragStart,
    this.onDragUpdate,
  });

  @override
  Widget build(BuildContext context) {
    Widget visual;
    switch (element.type) {
      case PageElementType.text:
        final align = CardCanvasSpec.resolveTextAlign(element.textAlign);
        visual = ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 210),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: element.textBackgroundColor != null
                ? BoxDecoration(
                    color: Color(element.textBackgroundColor!),
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            child: Text(
              element.text ?? '',
              textAlign: align,
              style: CardCanvasSpec.resolveGoogleFontStyle(element.fontFamily)
                  .copyWith(
                fontSize: (element.fontSize ?? 16.0).clamp(10.0, 34.0),
                letterSpacing: element.letterSpacing.clamp(-1.0, 6.0),
                height: (element.lineHeight ?? 1.4).clamp(1.0, 2.2),
                color: Color(element.textColor ?? 0xFF1E1B2E)
                    .withOpacity(element.textOpacity),
                fontWeight:
                    element.isBold ? FontWeight.w700 : FontWeight.w500,
                fontStyle:
                    element.isItalic ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        );
        break;
      case PageElementType.photo:
        visual = PhotoShapeWidget(
          imagePath: element.imagePath,
          shape: element.photoShape,
          width: element.width,
          height: element.height,
          borderWidth: element.borderWidth,
          borderColor: Color(element.borderColor),
          imageScale: element.imageScale,
          imageOffsetX: element.imageOffsetX,
          imageOffsetY: element.imageOffsetY,
          imageFit: element.imageFit,
        );
        break;
      case PageElementType.sticker:
      case PageElementType.decorative:
        visual = AnimatedStickerWidget(
          symbol: element.stickerSymbol ?? '✨',
          animation: element.stickerAnimation,
          size: 42,
        );
        break;
    }

    final decorated = Container(
      decoration: isSelected
          ? BoxDecoration(
              border: Border.all(color: const Color(0xFFEC4899), width: 1.6),
              borderRadius: BorderRadius.circular(10),
              color: const Color(0xFFEC4899).withOpacity(0.06),
            )
          : null,
      child: Transform.rotate(
        angle: element.rotation,
        child: Transform.scale(
          scale: element.scale.clamp(0.35, 3.0),
          child: visual,
        ),
      ),
    );

    return Positioned(
      left: element.x,
      top: element.y,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onPanStart: onDragUpdate != null
            ? (_) {
                onTap?.call();
                onDragStart?.call();
              }
            : null,
        onPanUpdate: onDragUpdate != null
            ? (details) => onDragUpdate!(details.delta)
            : null,
        child: decorated,
      ),
    );
  }
}

class _BookPageBorderPainter extends CustomPainter {
  final MiniBookPageBorderStyle style;
  final Color color;
  final double strokeWidth;

  const _BookPageBorderPainter({
    required this.style,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth.clamp(0.8, 4.0);

    final rect = Rect.fromLTWH(
      18,
      10,
      math.max(20, size.width - 28),
      math.max(20, size.height - 20),
    );

    switch (style) {
      case MiniBookPageBorderStyle.none:
        break;
      case MiniBookPageBorderStyle.thin:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          paint,
        );
        break;
      case MiniBookPageBorderStyle.doubleGold:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          paint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(4), const Radius.circular(6)),
          paint..strokeWidth = 0.9,
        );
        break;
      case MiniBookPageBorderStyle.dashedJournal:
        final path = Path()
          ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
        for (final metric in path.computeMetrics()) {
          double d = 0;
          while (d < metric.length) {
            final end = math.min(d + 7, metric.length);
            canvas.drawPath(metric.extractPath(d, end), paint);
            d += 12;
          }
        }
        break;
      case MiniBookPageBorderStyle.ornateCorners:
        const corner = 22.0;
        // Top-left
        canvas.drawLine(
            rect.topLeft, rect.topLeft + const Offset(corner, 0), paint);
        canvas.drawLine(
            rect.topLeft, rect.topLeft + const Offset(0, corner), paint);
        // Top-right
        canvas.drawLine(
            rect.topRight, rect.topRight + const Offset(-corner, 0), paint);
        canvas.drawLine(
            rect.topRight, rect.topRight + const Offset(0, corner), paint);
        // Bottom-left
        canvas.drawLine(
            rect.bottomLeft, rect.bottomLeft + const Offset(corner, 0), paint);
        canvas.drawLine(
            rect.bottomLeft, rect.bottomLeft + const Offset(0, -corner), paint);
        // Bottom-right
        canvas.drawLine(rect.bottomRight,
            rect.bottomRight + const Offset(-corner, 0), paint);
        canvas.drawLine(rect.bottomRight,
            rect.bottomRight + const Offset(0, -corner), paint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _BookPageBorderPainter old) =>
      old.style != style ||
      old.color != color ||
      old.strokeWidth != strokeWidth;
}

class _PageFooter extends StatelessWidget {
  final String caption;
  final int pageNumber;
  final Color accentColor;

  const _PageFooter({
    required this.caption,
    required this.pageNumber,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (caption.isNotEmpty) ...[
          Flexible(
            child: Text(
              caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9, color: accentColor),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          '• $pageNumber •',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: accentColor,
          ),
        ),
      ],
    );
  }
}

class _PhotoSlotFrame extends StatelessWidget {
  final String? imagePath;
  final Color accentColor;

  const _PhotoSlotFrame({
    required this.imagePath,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasImg = imagePath != null && imagePath!.isNotEmpty;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withOpacity(0.28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImg
          ? _BookImageWidget(imagePath: imagePath!, fit: BoxFit.cover)
          : Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined,
                        size: 24, color: accentColor.withOpacity(0.65)),
                    const SizedBox(height: 3),
                    Text(
                      'Add Photo',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: accentColor.withOpacity(0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _BookImageWidget extends StatefulWidget {
  final String imagePath;
  final BoxFit fit;

  const _BookImageWidget({
    required this.imagePath,
    required this.fit,
  });

  @override
  State<_BookImageWidget> createState() => _BookImageWidgetState();
}

class _BookImageWidgetState extends State<_BookImageWidget> {
  Uint8List? _decodedBytes;

  @override
  void initState() {
    super.initState();
    _decodeIfDataUri();
  }

  @override
  void didUpdateWidget(covariant _BookImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imagePath != widget.imagePath) {
      _decodeIfDataUri();
    }
  }

  void _decodeIfDataUri() {
    if (widget.imagePath.startsWith('data:image')) {
      try {
        final b64 = widget.imagePath.split(',').last;
        _decodedBytes = base64Decode(b64);
      } catch (_) {
        _decodedBytes = null;
      }
    } else {
      _decodedBytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_decodedBytes != null) {
      return Image.memory(_decodedBytes!, fit: widget.fit);
    }
    if (widget.imagePath.startsWith('http')) {
      return Image.network(widget.imagePath, fit: widget.fit);
    }
    return Image.file(
      File(widget.imagePath),
      fit: widget.fit,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
}

/// Full-bleed blurred theme-matched ambient backdrop for full-screen recipient
/// and preview Mini Book experiences across any screen ratio.
class BookAmbientBackdrop extends StatelessWidget {
  final MiniBookDocument document;
  final int spreadIndex;
  final Widget child;

  const BookAmbientBackdrop({
    super.key,
    required this.document,
    required this.spreadIndex,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCover =
        spreadIndex == 0 || spreadIndex >= document.pages.length + 1;
    final MiniBookPage? page = !isCover &&
            spreadIndex - 1 >= 0 &&
            spreadIndex - 1 < document.pages.length
        ? document.pages[spreadIndex - 1]
        : null;

    List<Color> colors;
    String? bgImage;
    Color accent;

    if (page != null) {
      final rawCols = (page.backgroundConfig?.gradientColors.length ?? 0) >= 2
          ? page.backgroundConfig!.gradientColors
          : (page.backgroundColors.length >= 2
              ? page.backgroundColors
              : document.frontCover.themeColors);
      colors = rawCols.map((c) => Color(c)).toList();
      bgImage = (page.backgroundConfig?.imagePath?.isNotEmpty ?? false)
          ? page.backgroundConfig!.imagePath
          : page.imagePath;
      accent = Color(page.accentColor);
    } else {
      final fcCols = document.frontCover.themeColors.length >= 2
          ? document.frontCover.themeColors
          : const [0xFF831843, 0xFFDB2777];
      colors = fcCols.map((c) => Color(c)).toList();
      bgImage = document.frontCover.imagePath;
      accent = Color(document.frontCover.accentColor);
    }

    if (colors.length < 2) {
      colors = [const Color(0xFF1E1B2E), const Color(0xFF831843)];
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(colors.first, const Color(0xFF0A0D16), 0.38) ??
                    colors.first,
                Color.lerp(colors.last, const Color(0xFF0A0D16), 0.48) ??
                    colors.last,
              ],
            ),
          ),
        ),
        if (bgImage != null && bgImage.isNotEmpty)
          Positioned.fill(
            child: Opacity(
              opacity: 0.42,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: _BookImageWidget(
                  imagePath: bgImage,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.92,
                colors: [
                  accent.withOpacity(0.14),
                  Colors.black.withOpacity(0.46),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
