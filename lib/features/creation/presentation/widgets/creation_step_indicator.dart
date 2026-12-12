import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../core/extensions/context_extensions.dart';

class _StepMeta {
  final String shortLabel;
  final String fullTitle;
  final IconData icon;

  const _StepMeta({
    required this.shortLabel,
    required this.fullTitle,
    required this.icon,
  });
}

/// Consistent adaptive creation step progress bar shared across the entire
/// card creation journey:
/// - Direct Card Flow (`hasSurpriseIntro == false`): 4 steps
///   1. Content -> 2. Customize -> 3. Preview -> 4. Share
/// - Card with Surprise Intro (`hasSurpriseIntro == true`): 5 steps
///   1. Surprise -> 2. Content -> 3. Customize -> 4. Preview -> 5. Share
class CreationStepIndicator extends StatelessWidget {
  final int currentStep;
  final bool hasSurpriseIntro;
  final bool darkSurface;
  final bool compact;

  const CreationStepIndicator({
    super.key,
    required this.currentStep,
    required this.hasSurpriseIntro,
    this.darkSurface = false,
    this.compact = false,
  });

  static const List<_StepMeta> _directSteps = [
    _StepMeta(
      shortLabel: 'Content',
      fullTitle: 'Create Content',
      icon: Icons.edit_note_rounded,
    ),
    _StepMeta(
      shortLabel: 'Edit',
      fullTitle: 'Edit Card',
      icon: Icons.brush_rounded,
    ),
    _StepMeta(
      shortLabel: 'Preview',
      fullTitle: 'Preview Card',
      icon: Icons.visibility_rounded,
    ),
    _StepMeta(
      shortLabel: 'Share',
      fullTitle: 'Share Card',
      icon: Icons.ios_share_rounded,
    ),
  ];

  static const List<_StepMeta> _surpriseSteps = [
    _StepMeta(
      shortLabel: 'Surprise',
      fullTitle: 'Customize Surprise Intro',
      icon: Icons.card_giftcard_rounded,
    ),
    _StepMeta(
      shortLabel: 'Content',
      fullTitle: 'Create Content',
      icon: Icons.edit_note_rounded,
    ),
    _StepMeta(
      shortLabel: 'Edit',
      fullTitle: 'Edit Card',
      icon: Icons.brush_rounded,
    ),
    _StepMeta(
      shortLabel: 'Preview',
      fullTitle: 'Full Preview',
      icon: Icons.visibility_rounded,
    ),
    _StepMeta(
      shortLabel: 'Share',
      fullTitle: 'Share Card',
      icon: Icons.ios_share_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final steps = hasSurpriseIntro ? _surpriseSteps : _directSteps;
    final total = steps.length;
    final activeIdx = currentStep.clamp(1, total) - 1;
    final remaining = math.max(0, total - (activeIdx + 1));
    final activeMeta = steps[activeIdx];

    final Color containerBg = darkSurface
        ? Colors.black.withOpacity(0.52)
        : lovio.surface.withOpacity(0.92);
    final Color borderColor = darkSurface
        ? Colors.white.withOpacity(0.24)
        : Colors.white.withOpacity(0.85);
    final Color primaryText = darkSurface ? Colors.white : lovio.textPrimary;
    final Color mutedText =
        darkSurface ? Colors.white.withOpacity(0.68) : lovio.textSecondary;
    final Color trackInactive =
        darkSurface ? Colors.white.withOpacity(0.18) : lovio.border.withOpacity(0.85);

    final radius = BorderRadius.circular(compact ? 18 : 20);

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 11 : 13,
            vertical: compact ? 7 : 9,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: darkSurface
                  ? [
                      Colors.black.withOpacity(0.56),
                      const Color(0xFF141828).withOpacity(0.62),
                    ]
                  : [
                      containerBg,
                      Color.lerp(lovio.surface, lovio.accent, 0.04) ??
                          containerBg,
                    ],
            ),
            borderRadius: radius,
            border: Border.all(color: borderColor, width: 1.1),
            boxShadow: darkSurface
                ? null
                : [
                    ...AppShadows.softCard,
                    BoxShadow(
                      color: lovio.accent.withOpacity(0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 8 : 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: lovio.primaryGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: lovio.accent.withOpacity(0.26),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Step ${activeIdx + 1} of $total',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 9.5 : 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeMeta.fullTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11.5 : 12.2,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7.5, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: darkSurface
                          ? Colors.white.withOpacity(0.14)
                          : lovio.accent.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: darkSurface
                            ? Colors.white.withOpacity(0.16)
                            : lovio.accent.withOpacity(0.18),
                      ),
                    ),
                    child: Text(
                      remaining == 0 ? 'Final step' : '$remaining left',
                      style: TextStyle(
                        fontSize: compact ? 9.5 : 10,
                        fontWeight: FontWeight.w700,
                        color: darkSurface
                            ? Colors.white.withOpacity(0.92)
                            : lovio.accent,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 5.5 : 7.5),
              LayoutBuilder(
                builder: (context, constraints) {
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: math.max(360.0, constraints.maxWidth),
                      child: Row(
                        children: [
                          for (int i = 0; i < total; i++) ...[
                            _StepNode(
                              index: i + 1,
                              label: steps[i].shortLabel,
                              isCompleted: i < activeIdx,
                              isCurrent: i == activeIdx,
                              compact: compact,
                              darkSurface: darkSurface,
                              accent: lovio.accent,
                              primaryGradient: lovio.primaryGradient,
                              primaryText: primaryText,
                              mutedText: mutedText,
                              inactiveTrack: trackInactive,
                            ),
                            if (i < total - 1)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                      bottom: compact ? 12 : 14),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    height: 2.8,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 2),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      gradient: i < activeIdx
                                          ? lovio.primaryGradient
                                          : null,
                                      color: i < activeIdx
                                          ? null
                                          : trackInactive,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final int index;
  final String label;
  final bool isCompleted;
  final bool isCurrent;
  final bool compact;
  final bool darkSurface;
  final Color accent;
  final LinearGradient primaryGradient;
  final Color primaryText;
  final Color mutedText;
  final Color inactiveTrack;

  const _StepNode({
    required this.index,
    required this.label,
    required this.isCompleted,
    required this.isCurrent,
    required this.compact,
    required this.darkSurface,
    required this.accent,
    required this.primaryGradient,
    required this.primaryText,
    required this.mutedText,
    required this.inactiveTrack,
  });

  @override
  Widget build(BuildContext context) {
    final double circleSize = compact ? 18 : 20;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: circleSize,
          height: circleSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: (isCurrent || isCompleted) ? primaryGradient : null,
            color: (isCurrent || isCompleted)
                ? null
                : (darkSurface
                    ? Colors.white.withOpacity(0.10)
                    : Colors.transparent),
            border: (isCurrent || isCompleted)
                ? null
                : Border.all(color: inactiveTrack, width: 1.4),
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: accent.withOpacity(0.35),
                      blurRadius: 8,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
          child: isCompleted
              ? Icon(Icons.check_rounded,
                  size: compact ? 11 : 12, color: Colors.white)
              : Text(
                  '$index',
                  style: TextStyle(
                    fontSize: compact ? 9.5 : 10,
                    fontWeight: FontWeight.w700,
                    color: isCurrent ? Colors.white : mutedText,
                  ),
                ),
        ),
        const SizedBox(height: 2.5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: compact ? 8.3 : 9.5,
              fontWeight: isCurrent
                  ? FontWeight.w700
                  : (isCompleted ? FontWeight.w600 : FontWeight.w500),
              color: isCurrent
                  ? (darkSurface ? Colors.white : accent)
                  : (isCompleted ? primaryText : mutedText),
            ),
          ),
        ),
      ],
    );
  }
}
