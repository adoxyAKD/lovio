import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/entities/page_document.dart';

/// Smooth Entrance, Ambient Motion & Luminous Glow Wrapper for Main Card Elements.
/// Brings cinematic stagger entrances (`fadeSlideUp`, `softZoom`, `cinematicReveal`,
/// `floatGentle`) and subtle continuous motion (`float`, `pulse`, `shimmerGlow`, `sway`)
/// to Text, Photos, and Stickers on the Main Card Canvas.
class AnimatedCardElement extends StatefulWidget {
  final PageElementModel element;
  final int staggerIndex;
  final bool animateEntrance;
  final Widget child;

  const AnimatedCardElement({
    super.key,
    required this.element,
    required this.staggerIndex,
    required this.animateEntrance,
    required this.child,
  });

  @override
  State<AnimatedCardElement> createState() => _AnimatedCardElementState();
}

class _AnimatedCardElementState extends State<AnimatedCardElement>
    with TickerProviderStateMixin {
  AnimationController? _entranceController;
  Animation<double>? _entranceCurve;
  Timer? _staggerTimer;

  AnimationController? _motionController;

  @override
  void initState() {
    super.initState();
    _initEntrance();
    _initMotion();
  }

  void _initEntrance() {
    if (!widget.animateEntrance ||
        widget.element.entranceAnimation == 'none') {
      return;
    }
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 660),
    );
    _entranceCurve = CurvedAnimation(
      parent: _entranceController!,
      curve: Curves.easeOutCubic,
    );
    final delayMs = (widget.staggerIndex.clamp(0, 6)) * 110;
    if (delayMs == 0) {
      _entranceController!.forward();
    } else {
      _staggerTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) _entranceController?.forward();
      });
    }
  }

  void _initMotion() {
    final m = widget.element.motionEffect;
    if (m == 'none' || m.isEmpty) {
      _motionController?.dispose();
      _motionController = null;
      return;
    }
    _motionController ??= AnimationController(
      vsync: this,
      duration: Duration(milliseconds: m == 'sway' ? 3200 : 2600),
    );
    if (!_motionController!.isAnimating) {
      _motionController!.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedCardElement oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element.motionEffect != widget.element.motionEffect) {
      _initMotion();
    }
  }

  @override
  void dispose() {
    _staggerTimer?.cancel();
    _entranceController?.dispose();
    _motionController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;

    // Optional soft romantic aura / shadow behind photos & text
    final glow = widget.element.glowIntensity.clamp(0.0, 1.0);
    if (glow > 0.05) {
      final glowCol = widget.element.type == PageElementType.text
          ? Color(widget.element.textColor ?? 0xFFFFFFFF)
          : Color(widget.element.borderColor);
      content = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: glowCol.withOpacity(0.35 * glow),
              blurRadius: 18 * glow + 4,
              spreadRadius: 1.5 * glow,
            ),
          ],
        ),
        child: content,
      );
    }

    // Continuous Ambient Motion (60fps lightweight Transform)
    final motion = widget.element.motionEffect;
    if (_motionController != null && motion != 'none') {
      content = AnimatedBuilder(
        animation: _motionController!,
        builder: (context, child) {
          final v = _motionController!.value;
          final wave = math.sin(v * math.pi * 2);
          switch (motion) {
            case 'float':
              return Transform.translate(
                offset: Offset(0, wave * 5.0),
                child: child,
              );
            case 'pulse':
              return Transform.scale(
                scale: 1.0 + wave * 0.032,
                child: child,
              );
            case 'sway':
              return Transform.rotate(
                angle: wave * 0.028,
                child: child,
              );
            case 'shimmerGlow':
              return Transform.scale(
                scale: 1.0 + (v - 0.5) * 0.025,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.14 + v * 0.22),
                        blurRadius: 14 + v * 8,
                      ),
                    ],
                  ),
                  child: child,
                ),
              );
            default:
              return child!;
          }
        },
        child: content,
      );
    }

    // One-time Staggered Entrance Animation on Reveal/Preview
    if (_entranceCurve != null) {
      final mode = widget.element.entranceAnimation;
      content = AnimatedBuilder(
        animation: _entranceCurve!,
        builder: (context, child) {
          final t = _entranceCurve!.value.clamp(0.0, 1.0);
          double dy = 0.0;
          double sc = 1.0;
          switch (mode) {
            case 'softZoom':
              sc = 0.86 + t * 0.14;
              break;
            case 'cinematicReveal':
              dy = (1.0 - t) * 14.0;
              sc = 0.92 + t * 0.08;
              break;
            case 'floatGentle':
              dy = (1.0 - t) * 26.0;
              break;
            case 'fadeSlideUp':
            default:
              dy = (1.0 - t) * 18.0;
              break;
          }
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(scale: sc, child: child),
            ),
          );
        },
        child: content,
      );
    }

    return content;
  }
}
