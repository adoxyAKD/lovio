import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';

/// Shared modern frosted-glass modal bottom sheet container used across Lovio's
/// card creation studio and sharing flows.
class LovioGlassSheetContainer extends StatelessWidget {
  final Widget child;
  final double? maxHeightFraction;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final bool showDragHandle;

  const LovioGlassSheetContainer({
    super.key,
    required this.child,
    this.maxHeightFraction,
    this.height,
    this.padding,
    this.showDragHandle = true,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenH = MediaQuery.of(context).size.height;

    final innerSurface = Container(
      height: height,
      constraints: maxHeightFraction != null
          ? BoxConstraints(maxHeight: screenH * maxHeightFraction!)
          : null,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lovio.surface.withOpacity(isDark ? 0.94 : 0.97),
            (Color.lerp(lovio.surface, lovio.background, 0.42) ?? lovio.surface)
                .withOpacity(isDark ? 0.95 : 0.98),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.14)
              : Colors.white.withOpacity(0.82),
          width: 1.2,
        ),
        boxShadow: [
          ...AppShadows.floating,
          BoxShadow(
            color: lovio.accent.withOpacity(0.09),
            blurRadius: 28,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: showDragHandle
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        lovio.border.withOpacity(0.6),
                        lovio.accent.withOpacity(0.35),
                        lovio.border.withOpacity(0.6),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Flexible(child: child),
              ],
            )
          : child,
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: innerSurface,
      ),
    );
  }
}

/// Consistent header bar for modern Lovio sheets with a luminous gradient badge.
class LovioGlassSheetHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Color>? badgeColors;
  final Widget? trailing;

  const LovioGlassSheetHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.badgeColors,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final gradient = badgeColors != null && badgeColors!.length >= 2
        ? LinearGradient(
            colors: badgeColors!,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : lovio.primaryGradient;
    final glowColor = badgeColors?.first ?? lovio.accent;

    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: glowColor.withOpacity(0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: lovio.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 1.5),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall(
                    color: lovio.textSecondary,
                  ).copyWith(fontSize: 11.5),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

/// Sleek animated pill selector replacing plain Material ChoiceChips across
/// studio customization panels and bottom sheets.
class LovioStudioPill extends StatelessWidget {
  final String label;
  final TextStyle? textStyle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;

  const LovioStudioPill({
    super.key,
    required this.label,
    this.textStyle,
    this.icon,
    required this.selected,
    required this.onTap,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final accent = activeColor ?? lovio.accent;

    return AnimatedPressable(
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
        decoration: BoxDecoration(
          gradient: selected
              ? (activeColor != null
                  ? LinearGradient(
                      colors: [accent, accent.withOpacity(0.82)],
                    )
                  : lovio.primaryGradient)
              : null,
          color: selected ? null : lovio.background.withOpacity(0.85),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : lovio.border.withOpacity(0.9),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withOpacity(0.24),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13.5,
                color: selected ? Colors.white : lovio.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: (textStyle ??
                      const TextStyle(
                        fontSize: 11.5,
                        letterSpacing: 0.1,
                      ))
                  .copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? Colors.white : lovio.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Consistent modern slider styling used across studio sheets & customizers.
SliderThemeData lovioModernSliderTheme(BuildContext context, LovioColors lovio) {
  return SliderTheme.of(context).copyWith(
    trackHeight: 4,
    activeTrackColor: lovio.accent,
    inactiveTrackColor: lovio.border.withOpacity(0.7),
    thumbColor: Colors.white,
    thumbShape: const RoundSliderThumbShape(
      enabledThumbRadius: 7.5,
      elevation: 3,
      pressedElevation: 6,
    ),
    overlayColor: lovio.accent.withOpacity(0.16),
    overlayShape: const RoundSliderOverlayShape(overlayRadius: 15),
  );
}

/// Reusable swipeable and expandable frosted-glass modal sheet that opens at
/// [initialHeightFraction] (~42%) and smoothly expands up to [maxHeightFraction] (60%).
class LovioExpandableGlassSheet extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final double initialHeightFraction;
  final double maxHeightFraction;
  final Widget Function(BuildContext context, ScrollController scrollController)
      bodyBuilder;
  final Widget? footer;

  const LovioExpandableGlassSheet({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.initialHeightFraction = 0.46,
    this.maxHeightFraction = 0.60,
    required this.bodyBuilder,
    this.footer,
  });

  @override
  State<LovioExpandableGlassSheet> createState() =>
      _LovioExpandableGlassSheetState();
}

class _LovioExpandableGlassSheetState extends State<LovioExpandableGlassSheet> {
  late double _fraction;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _fraction = widget.initialHeightFraction
        .clamp(0.30, widget.maxHeightFraction);
  }

  void _toggleExpand() {
    HapticFeedback.selectionClick();
    setState(() {
      final mid = (widget.initialHeightFraction + widget.maxHeightFraction) / 2;
      _fraction = _fraction >= mid
          ? widget.initialHeightFraction
          : widget.maxHeightFraction;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final media = MediaQuery.of(context);
    final screenH = media.size.height;
    final kbInset = media.viewInsets.bottom;
    final baseMax = widget.maxHeightFraction.clamp(0.45, 0.90);
    // When keyboard opens, guarantee room above the keyboard up to 90% screen height
    final effectiveH = kbInset > 60
        ? (screenH * 0.60 + kbInset).clamp(300.0, screenH * 0.92)
        : (screenH * _fraction).clamp(240.0, screenH * baseMax);

    final isExpanded =
        _fraction >= (widget.initialHeightFraction + baseMax) / 2;

    return AnimatedContainer(
      duration:
          _dragging ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: effectiveH,
      child: LovioGlassSheetContainer(
        showDragHandle: false,
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (_) => setState(() => _dragging = true),
              onVerticalDragUpdate: (details) {
                final nextH = (screenH * _fraction) - details.delta.dy;
                setState(() {
                  _fraction = (nextH / screenH).clamp(0.28, baseMax);
                });
              },
              onVerticalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0.0;
                setState(() => _dragging = false);
                if (v > 720 || _fraction < 0.30) {
                  Navigator.of(context).maybePop();
                  return;
                }
                setState(() {
                  if (v < -480 || _fraction >= (widget.initialHeightFraction + baseMax) / 2) {
                    _fraction = baseMax;
                  } else {
                    _fraction = widget.initialHeightFraction;
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42,
                      height: 4.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            lovio.border.withOpacity(0.6),
                            lovio.accent.withOpacity(0.38),
                            lovio.border.withOpacity(0.6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 10),
                    LovioGlassSheetHeader(
                      icon: widget.icon,
                      title: widget.title,
                      subtitle: widget.subtitle,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.trailing != null) ...[
                            widget.trailing!,
                            const SizedBox(width: 6),
                          ],
                          InkWell(
                            onTap: _toggleExpand,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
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
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: lovio.border.withOpacity(0.65)),
            Expanded(
              child: widget.bodyBuilder(context, ScrollController()),
            ),
            if (widget.footer != null) widget.footer!,
          ],
        ),
      ),
    );
  }
}

/// Consistent rounded editing group card matching PageEditorScreen and Book Studio.
class LovioSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  const LovioSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: lovio.background.withOpacity(0.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: lovio.border.withOpacity(0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: lovio.accent.withOpacity(0.11),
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
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
