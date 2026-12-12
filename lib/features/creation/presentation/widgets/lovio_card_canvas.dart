import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/entities/page_document.dart';
import 'animated_card_element.dart';
import 'animated_sticker_widget.dart';
import 'page_animated_background.dart';
import 'photo_shape_widget.dart';

/// Canonical Logical Card Design Dimensions & Shared WYSIWYG Renderer.
///
/// All saved [PageElementModel] coordinates (`x`, `y`, `width`, `height`,
/// `fontSize`) live in this device-independent logical coordinate space so that
/// resizing or rotating any screen never distorts or shifts card content, and
/// the Editor, Preview, Recipient Viewer, and Web Viewer render identically.
class CardCanvasSpec {
  CardCanvasSpec._();

  static const double logicalWidth = 360.0;
  static const double logicalHeight = 560.0;
  static const double safeMargin = 20.0;
  static const double stickerBaseSize = 72.0;

  /// Returns [logicalHeight] by default, or expands vertically only when
  /// a legacy document contains elements placed further down.
  static double computeLogicalHeight(
    PageDocument doc,
    PageBackgroundConfig bg,
  ) {
    double maxBottom = logicalHeight;
    for (final elem in doc.elements) {
      final size = measureLogicalElementSize(elem, bg);
      final halfExtraH = math.max(0.0, (size.height * (elem.scale - 1.0)) / 2);
      final bottom = elem.y + size.height + halfExtraH + 36.0;
      if (bottom > maxBottom) {
        maxBottom = bottom;
      }
    }
    return maxBottom;
  }

  /// Resolves the Google Font [TextStyle] for any supported font family.
  static TextStyle resolveGoogleFontStyle(String? fontName) {
    switch (fontName) {
      case 'Great Vibes':
        return GoogleFonts.greatVibes();
      case 'Dancing Script':
        return GoogleFonts.dancingScript();
      case 'Caveat':
        return GoogleFonts.caveat();
      case 'Poppins':
        return GoogleFonts.poppins();
      case 'Montserrat':
        return GoogleFonts.montserrat();
      case 'Cormorant Garamond':
        return GoogleFonts.cormorantGaramond();
      case 'Parisienne':
        return GoogleFonts.parisienne();
      case 'Cinzel':
        return GoogleFonts.cinzel();
      case 'Sacramento':
        return GoogleFonts.sacramento();
      case 'Pacifico':
        return GoogleFonts.pacifico();
      case 'Satisfy':
        return GoogleFonts.satisfy();
      case 'Alex Brush':
        return GoogleFonts.alexBrush();
      case 'Marck Script':
        return GoogleFonts.marckScript();
      case 'Lora':
        return GoogleFonts.lora();
      case 'Inter':
        return GoogleFonts.inter();
      case 'Playfair Display':
      default:
        return GoogleFonts.playfairDisplay();
    }
  }

  /// Resolves text color with smart contrast adaptation against card background.
  static Color resolveTextColor(
    PageElementModel elem,
    PageBackgroundConfig bg,
  ) {
    Color resolved = Color(elem.textColor ?? 0xFF0F172A);
    final isDefaultDarkInk = elem.textColor == null ||
        elem.textColor == 0xFF49383B ||
        elem.textColor == 0xFF0F172A;
    if (isDefaultDarkInk) {
      if (bg.type == PageBackgroundType.solid) {
        final lum = Color(bg.solidColor).computeLuminance();
        if (lum < 0.35) resolved = Colors.white;
      } else if (bg.gradientColors.isNotEmpty) {
        final firstColor = Color(bg.gradientColors.first);
        if (firstColor.computeLuminance() < 0.35) {
          resolved = Colors.white;
        } else if (elem.textColor != 0xFF0F172A &&
            firstColor.blue > 200 &&
            firstColor.red < 190) {
          resolved = const Color(0xFF1E3A8A);
        }
      }
    }
    return resolved.withOpacity(elem.textOpacity.clamp(0.1, 1.0));
  }

  static TextAlign resolveTextAlign(String? align) {
    switch (align) {
      case 'left':
        return TextAlign.left;
      case 'right':
        return TextAlign.right;
      case 'center':
      default:
        return TextAlign.center;
    }
  }

  /// Canonical max width for text wrapping inside the 360 logical width canvas.
  static double computeTextMaxWidth(PageElementModel elem) {
    final safeX = elem.x.clamp(0.0, logicalWidth - 140.0);
    return math.max(140.0, logicalWidth - safeX - 20.0);
  }

  /// Complete styled [TextStyle] matching rendered output 1:1.
  static TextStyle buildResolvedTextStyle(
    PageElementModel elem,
    PageBackgroundConfig bg,
  ) {
    return resolveGoogleFontStyle(elem.fontFamily).copyWith(
      fontSize: elem.fontSize ?? 20.0,
      fontWeight: elem.isBold ? FontWeight.bold : FontWeight.normal,
      fontStyle: elem.isItalic ? FontStyle.italic : FontStyle.normal,
      color: resolveTextColor(elem, bg),
      letterSpacing: elem.letterSpacing,
      height: elem.lineHeight ?? 1.45,
    );
  }

  /// Measures the unscaled logical bounding box of [elem] cleanly.
  static Size measureLogicalElementSize(
    PageElementModel elem,
    PageBackgroundConfig bg,
  ) {
    switch (elem.type) {
      case PageElementType.text:
        final text = elem.text ?? '';
        final maxW = computeTextMaxWidth(elem);
        final painter = TextPainter(
          text: TextSpan(
            text: text.isEmpty ? ' ' : text,
            style: buildResolvedTextStyle(elem, bg),
          ),
          textAlign: resolveTextAlign(elem.textAlign),
          textDirection: TextDirection.ltr,
          maxLines: null,
        )..layout(maxWidth: maxW);

        final extraPadW = elem.textBackgroundColor != null ? 16.0 : 0.0;
        final extraPadH = elem.textBackgroundColor != null ? 8.0 : 0.0;
        return Size(
          math.max(40.0, painter.width + extraPadW),
          math.max(28.0, painter.height + extraPadH),
        );

      case PageElementType.photo:
        if (elem.photoShape == PhotoShape.circle) {
          return Size(elem.width, elem.width);
        }
        if (elem.photoShape == PhotoShape.polaroidFrame) {
          return Size(elem.width, elem.width + 14.0);
        }
        return Size(elem.width, elem.height);

      case PageElementType.sticker:
        final symbol = elem.stickerSymbol ?? '❤️';
        final painter = TextPainter(
          text: TextSpan(
            text: symbol,
            style: const TextStyle(fontSize: stickerBaseSize, height: 1.1),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        return Size(
          math.max(stickerBaseSize, painter.width),
          math.max(stickerBaseSize, painter.height),
        );

      case PageElementType.decorative:
        return const Size(80.0, 80.0);
    }
  }

  /// Renders the canonical inner content widget of [elem] in logical coordinates.
  static Widget buildElementContent(
    PageElementModel elem,
    PageBackgroundConfig bg,
  ) {
    switch (elem.type) {
      case PageElementType.text:
        final maxW = computeTextMaxWidth(elem);
        return Container(
          constraints: BoxConstraints(maxWidth: maxW),
          decoration: elem.textBackgroundColor != null
              ? BoxDecoration(
                  color: Color(elem.textBackgroundColor!),
                  borderRadius: BorderRadius.circular(8),
                )
              : null,
          padding: elem.textBackgroundColor != null
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
              : EdgeInsets.zero,
          child: IntrinsicWidth(
            child: Text(
              elem.text ?? '',
              textAlign: resolveTextAlign(elem.textAlign),
              style: buildResolvedTextStyle(elem, bg),
            ),
          ),
        );

      case PageElementType.photo:
        return PhotoShapeWidget(
          imagePath: elem.imagePath,
          shape: elem.photoShape,
          width: elem.width,
          height: elem.height,
          borderColor: Color(elem.borderColor),
          borderWidth: elem.borderWidth,
          imageScale: elem.imageScale,
          imageOffsetX: elem.imageOffsetX,
          imageOffsetY: elem.imageOffsetY,
          imageFit: elem.imageFit,
        );

      case PageElementType.sticker:
        return AnimatedStickerWidget(
          symbol: elem.stickerSymbol ?? '❤️',
          animation: elem.stickerAnimation,
          size: stickerBaseSize,
        );

      case PageElementType.decorative:
        return const SizedBox.shrink();
    }
  }
}

/// Shared Read-Only WYSIWYG Logical Card Renderer for Preview & Recipient Viewer.
///
/// Renders elements in canonical [CardCanvasSpec.logicalWidth] space and scales
/// cleanly to fit any viewport without altering layout, wrapping, or alignment.
class LovioLogicalCardLayer extends StatelessWidget {
  final PageDocument document;
  final bool includeBackground;
  final bool animateEntrance;
  final void Function(PageElementModel elem)? onElementTap;

  const LovioLogicalCardLayer({
    super.key,
    required this.document,
    this.includeBackground = true,
    this.animateEntrance = true,
    this.onElementTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = document.background;
    final logicalHeight = CardCanvasSpec.computeLogicalHeight(document, bg);
    final sortedElements = document.elements;

    Widget stackLayer = Stack(
      clipBehavior: Clip.none,
      children: sortedElements.asMap().entries.map((entry) {
        final idx = entry.key;
        final elem = entry.value;
        Widget child = CardCanvasSpec.buildElementContent(elem, bg);
        child = AnimatedCardElement(
          element: elem,
          staggerIndex: idx,
          animateEntrance: animateEntrance,
          child: child,
        );
        if (onElementTap != null) {
          child = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onElementTap!(elem),
            child: child,
          );
        }

        return Positioned(
          left: elem.x,
          top: elem.y,
          child: Transform.rotate(
            angle: elem.rotation,
            child: Transform.scale(
              scale: elem.scale,
              child: child,
            ),
          ),
        );
      }).toList(),
    );

    if (includeBackground) {
      stackLayer = PageAnimatedBackground(
        config: bg,
        child: stackLayer,
      );
    }

    final Widget content = SizedBox(
      width: CardCanvasSpec.logicalWidth,
      height: logicalHeight,
      child: stackLayer,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.maxWidth;
        final availH = constraints.maxHeight;
        final baseScale = math.min(
          availW / CardCanvasSpec.logicalWidth,
          availH / CardCanvasSpec.logicalHeight,
        );
        final displayScale = baseScale.isFinite && baseScale > 0 ? baseScale : 1.0;
        final scaledW = CardCanvasSpec.logicalWidth * displayScale;
        final scaledH = logicalHeight * displayScale;
        final needsScroll = scaledH > availH + 1.0;

        final scaledWidget = SizedBox(
          width: scaledW,
          height: scaledH,
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.topCenter,
            child: content,
          ),
        );

        if (needsScroll) {
          return Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: scaledWidget,
            ),
          );
        }

        return Center(child: scaledWidget);
      },
    );
  }
}
