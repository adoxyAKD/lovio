import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Interactive capsule slider control with haptic feedback, lightweight gleam,
/// elastic snap-back for incomplete drags, and reliable drag-cancel recovery.
class SlideToShareBar extends StatefulWidget {
  final VoidCallback onSlideComplete;
  final String label;
  final String releaseLabel;
  final IconData thumbIcon;
  final double height;

  const SlideToShareBar({
    super.key,
    required this.onSlideComplete,
    this.label = 'Slide to Share Surprise',
    this.releaseLabel = 'Release to Share ✨',
    this.thumbIcon = Icons.ios_share_rounded,
    this.height = 54,
  });

  @override
  State<SlideToShareBar> createState() => _SlideToShareBarState();
}

class _SlideToShareBarState extends State<SlideToShareBar>
    with TickerProviderStateMixin {
  static const double _activationThreshold = 0.78;

  late final AnimationController _shimmerController;
  late final AnimationController _snapBackController;
  Timer? _resetTimer;
  double _progress = 0.0;
  double _snapStart = 0.0;
  bool _thresholdHapticSent = false;
  bool _isCompleted = false;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _snapBackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(() {
        if (mounted) {
          setState(() {
            _progress = ui.lerpDouble(
                  _snapStart,
                  0.0,
                  Curves.easeOutCubic.transform(_snapBackController.value),
                ) ??
                0.0;
          });
        }
      });
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    _shimmerController.dispose();
    _snapBackController.dispose();
    super.dispose();
  }

  void _nudgeHint() {
    if (_isCompleted || _progress > 0.02) return;
    HapticFeedback.selectionClick();
    _snapStart = 0.12;
    _snapBackController.forward(from: 0.0);
  }

  void _handleDragStart(DragStartDetails details) {
    if (_isCompleted) return;
    _snapBackController.stop();
    _isDragging = true;
    _thresholdHapticSent = false;
    HapticFeedback.selectionClick();
  }

  void _handleDragUpdate(DragUpdateDetails details, double maxTravel) {
    if (_isCompleted || maxTravel <= 0) return;
    final next = (_progress + (details.delta.dx / maxTravel)).clamp(0.0, 1.0);
    if (next >= _activationThreshold && !_thresholdHapticSent) {
      _thresholdHapticSent = true;
      HapticFeedback.mediumImpact();
    } else if (next < _activationThreshold && _thresholdHapticSent) {
      _thresholdHapticSent = false;
    }
    setState(() => _progress = next);
  }

  void _handleDragEnd([DragEndDetails? details]) {
    _isDragging = false;
    if (_isCompleted) return;
    if (_progress >= _activationThreshold) {
      _triggerCompletion();
    } else {
      _snapStart = _progress;
      _snapBackController.forward(from: 0.0);
    }
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    _isDragging = false;
    if (_isCompleted) return;
    if (_progress >= _activationThreshold) {
      _triggerCompletion();
    } else if (_progress > 0.0) {
      _snapStart = _progress;
      _snapBackController.forward(from: 0.0);
    }
  }

  void _triggerCompletion() {
    if (_isCompleted) return;
    HapticFeedback.heavyImpact();
    _shimmerController.stop();
    setState(() {
      _isCompleted = true;
      _progress = 1.0;
    });
    widget.onSlideComplete();
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 520), () {
      if (!mounted) return;
      _isCompleted = false;
      _thresholdHapticSent = false;
      _snapStart = 1.0;
      _snapBackController.forward(from: 0.0);
      if (!_shimmerController.isAnimating) {
        _shimmerController.repeat();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final thumbSize = widget.height - 8;

    return Semantics(
      button: true,
      label: '${widget.label}. Drag right to continue.',
      onTap: widget.onSlideComplete,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final trackWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 280.0;
          final maxTravel = (trackWidth - thumbSize - 8).clamp(1.0, 1000.0);
          final thumbOffset = _progress.clamp(0.0, 1.0) * maxTravel;
          final readyToRelease = _progress >= _activationThreshold;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _nudgeHint,
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: (d) => _handleDragUpdate(d, maxTravel),
            onHorizontalDragEnd: _handleDragEnd,
            onHorizontalDragCancel: _handleDragCancel,
            child: Container(
              height: widget.height,
              width: double.infinity,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.height / 2),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: readyToRelease
                      ? [
                          const Color(0xFF10B981),
                          lovio.accent,
                        ]
                      : [
                          lovio.primaryGradient.colors.first,
                          lovio.primaryGradient.colors.last,
                        ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: (readyToRelease
                            ? const Color(0xFF10B981)
                            : lovio.accent)
                        .withOpacity(readyToRelease ? 0.42 : 0.28),
                    blurRadius: readyToRelease ? 16 : 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Progressive Illuminated Fill Trail
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(widget.height / 2),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: ((thumbOffset + thumbSize) / trackWidth)
                              .clamp(0.0, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withOpacity(0.18),
                                  Colors.white.withOpacity(0.06),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Lightweight Animated Gleam Sweep (No ShaderMask saveLayer!)
                  if (!readyToRelease && !_isCompleted)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(widget.height / 2),
                        child: AnimatedBuilder(
                          animation: _shimmerController,
                          builder: (context, _) {
                            final dx = (_shimmerController.value * 1.4 - 0.2) *
                                trackWidth;
                            return Transform.translate(
                              offset: Offset(dx, 0),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  width: 56,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withOpacity(0.0),
                                        Colors.white.withOpacity(0.16),
                                        Colors.white.withOpacity(0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                  // Clean Label Prompt
                  if (!readyToRelease)
                    Positioned.fill(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: thumbSize * 0.65,
                            right: 14,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.label,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(
                                      (1.0 - _progress * 1.15).clamp(0.0, 1.0),
                                    ),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.25,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.keyboard_double_arrow_right_rounded,
                                  color: Colors.white.withOpacity(
                                    (0.9 * (1.0 - _progress * 1.15))
                                        .clamp(0.0, 1.0),
                                  ),
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Release Status Prompt Near End of Drag
                  if (readyToRelease)
                    Positioned.fill(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.releaseLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Draggable Thumb Knob
                  Positioned(
                    left: thumbOffset,
                    child: Transform.scale(
                      scale: _isCompleted
                          ? 1.06
                          : readyToRelease
                              ? 1.05
                              : 1.0,
                      child: Container(
                        width: thumbSize,
                        height: thumbSize,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.22),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            readyToRelease || _isCompleted
                                ? Icons.check_rounded
                                : widget.thumbIcon,
                            color: readyToRelease || _isCompleted
                                ? const Color(0xFF10B981)
                                : lovio.accent,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
