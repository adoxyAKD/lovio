import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../domain/entities/page_document.dart';

class PageAnimatedBackground extends StatefulWidget {
  final PageBackgroundConfig config;
  final Widget? child;

  const PageAnimatedBackground({
    super.key,
    required this.config,
    this.child,
  });

  @override
  State<PageAnimatedBackground> createState() => _PageAnimatedBackgroundState();
}

class _PageAnimatedBackgroundState extends State<PageAnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Uint8List? _cachedMemoryBytes;
  String? _cachedImagePath;

  @override
  void initState() {
    super.initState();
    final speed = widget.config.animationSpeed.clamp(0.5, 2.0);
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (10000 / speed).round()),
    );
    _syncParticleAnimation();
    _syncDecodedBackgroundImage();
  }

  void _syncParticleAnimation() {
    final hasAnimation = widget.config.animationEffect != BackgroundAnimationEffect.none;
    if (hasAnimation && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!hasAnimation && _controller.isAnimating) {
      _controller.stop();
    }
  }

  void _syncDecodedBackgroundImage() {
    final path = widget.config.imagePath;
    if (path == _cachedImagePath) return;
    _cachedImagePath = path;

    if (path != null && path.startsWith('data:image')) {
      try {
        final commaIdx = path.indexOf(',');
        final base64Data = commaIdx != -1 ? path.substring(commaIdx + 1) : path;
        _cachedMemoryBytes = base64Decode(base64Data);
      } catch (_) {
        _cachedMemoryBytes = null;
      }
    } else {
      _cachedMemoryBytes = null;
    }
  }

  @override
  void didUpdateWidget(covariant PageAnimatedBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.animationSpeed != widget.config.animationSpeed) {
      final speed = widget.config.animationSpeed.clamp(0.5, 2.0);
      _controller.duration = Duration(milliseconds: (10000 / speed).round());
      if (_controller.isAnimating) {
        _controller.repeat();
      }
    }
    if (oldWidget.config.animationEffect != widget.config.animationEffect) {
      _syncParticleAnimation();
    }
    if (oldWidget.config.imagePath != widget.config.imagePath) {
      _syncDecodedBackgroundImage();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildBackgroundImage(PageBackgroundConfig config) {
    final path = config.imagePath;
    if (path == null || path.isEmpty) return const SizedBox.shrink();

    final fit = config.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover;
    final align = Alignment(
      -config.imageOffsetX.clamp(-1.0, 1.0),
      -config.imageOffsetY.clamp(-1.0, 1.0),
    );

    Widget img;
    if (_cachedMemoryBytes != null) {
      img = Image.memory(
        _cachedMemoryBytes!,
        fit: fit,
        alignment: align,
        gaplessPlayback: true,
        cacheWidth: 1080,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
      img = Image.network(
        path,
        fit: fit,
        alignment: align,
        gaplessPlayback: true,
        cacheWidth: 1080,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    } else {
      final file = File(path);
      if (file.existsSync()) {
        img = Image.file(
          file,
          fit: fit,
          alignment: align,
          gaplessPlayback: true,
          cacheWidth: 1080,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        );
      } else {
        return const SizedBox.shrink();
      }
    }

    final scale = config.imageScale.clamp(1.0, 3.0);
    if ((scale - 1.0).abs() > 0.001) {
      img = Transform.scale(
        scale: scale,
        alignment: align,
        child: img,
      );
    }

    return Positioned.fill(
      child: Opacity(
        opacity: config.imageOpacity.clamp(0.0, 1.0),
        child: ClipRect(child: img),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;

    BoxDecoration decoration;
    if (config.type == PageBackgroundType.solid) {
      decoration = BoxDecoration(
        color: Color(config.solidColor),
      );
    } else {
      decoration = BoxDecoration(
        gradient: LinearGradient(
          colors: config.gradientColors.isNotEmpty
              ? config.gradientColors.map((c) => Color(c)).toList()
              : const [Color(0xFFF6B8C8), Color(0xFFEC8FA8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
    }

    final hasAnimation = config.animationEffect != BackgroundAnimationEffect.none;
    final blurSigma = config.blurSigma.clamp(0.0, 24.0);
    final hasBlur = blurSigma > 0.1;
    final glowLevel = config.ambientGlowIntensity.clamp(0.0, 1.0);
    final overlayStyle = config.backgroundOverlayStyle;

    final Color accentHue = config.ambientGlowColor != null
        ? Color(config.ambientGlowColor!)
        : (config.type == PageBackgroundType.solid
            ? Color(config.solidColor)
            : (config.gradientColors.isNotEmpty
                ? Color(config.gradientColors.first)
                : const Color(0xFFFF4B8B)));

    // Static background layer (cached in RepaintBoundary so particle ticks do not re-blur)
    Widget backdropLayer = Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(decoration: decoration),
        if (!config.hasBackgroundImage && hasBlur) ...[
          Positioned(
            top: -40,
            left: -30,
            width: 240,
            height: 240,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withOpacity(0.45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -30,
            width: 260,
            height: 260,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (config.type == PageBackgroundType.solid
                            ? Color(config.solidColor)
                            : Color(config.gradientColors.last))
                        .withOpacity(0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ],
        if (config.hasBackgroundImage) _buildBackgroundImage(config),
      ],
    );

    if (hasBlur) {
      backdropLayer = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(
          sigmaX: blurSigma,
          sigmaY: blurSigma,
          tileMode: TileMode.clamp,
        ),
        child: backdropLayer,
      );
    }

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  backdropLayer,
                  if (glowLevel > 0.02) ...[
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(-0.55, -0.65),
                            radius: 1.05,
                            colors: [
                              Colors.white.withOpacity(0.24 * glowLevel),
                              accentHue.withOpacity(0.16 * glowLevel),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0.15, 0.25),
                            radius: 0.92,
                            colors: [
                              accentHue.withOpacity(0.24 * glowLevel),
                              Colors.white.withOpacity(0.08 * glowLevel),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (overlayStyle != 'none')
                    IgnorePointer(
                      child: _buildSurfaceOverlay(overlayStyle, glowLevel, accentHue),
                    ),
                ],
              ),
            ),
          ),
          if (hasAnimation)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _BackgroundParticlePainter(
                        effect: config.animationEffect,
                        progress: _controller.value,
                      ),
                    );
                  },
                ),
              ),
            ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }

  Widget _buildSurfaceOverlay(
      String overlayStyle, double glowLevel, Color accentHue) {
    final g = (0.35 + glowLevel * 0.65).clamp(0.0, 1.0);
    switch (overlayStyle) {
      case 'romanticAura':
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.55, 0.7),
              radius: 1.0,
              colors: [
                const Color(0xFFFF4B8B).withOpacity(0.24 * g),
                Colors.transparent,
              ],
            ),
          ),
        );
      case 'starlightHalo':
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.0, -0.75),
              radius: 0.95,
              colors: [
                const Color(0xFFBAE6FD).withOpacity(0.26 * g),
                const Color(0xFF818CF8).withOpacity(0.1 * g),
                Colors.transparent,
              ],
            ),
          ),
        );
      case 'goldenRim':
        return Padding(
          padding: const EdgeInsets.all(10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFFDE68A).withOpacity(0.55 * g),
                width: 1.4,
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFFEF3C7).withOpacity(0.14 * g),
                  Colors.transparent,
                  const Color(0xFFFDE68A).withOpacity(0.12 * g),
                ],
              ),
            ),
          ),
        );
      case 'frostedVignette':
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.95,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.22 * g),
              ],
            ),
          ),
        );
      case 'softSilk':
      default:
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.18 * g),
                Colors.transparent,
                accentHue.withOpacity(0.12 * g),
              ],
            ),
          ),
        );
    }
  }
}

class _Particle {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double phase;
  final double rotationSpeed;

  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.phase,
    required this.rotationSpeed,
  });
}

class _BackgroundParticlePainter extends CustomPainter {
  final BackgroundAnimationEffect effect;
  final double progress;

  static final List<_Particle> _petals = List.generate(24, (i) {
    final r = math.Random(i * 137);
    return _Particle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      size: 8.0 + r.nextDouble() * 10.0,
      speed: 0.6 + r.nextDouble() * 0.8,
      phase: r.nextDouble() * math.pi * 2,
      rotationSpeed: (r.nextDouble() - 0.5) * 2.5,
    );
  });

  static final List<_Particle> _stars = List.generate(36, (i) {
    final r = math.Random(i * 251);
    return _Particle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      size: 2.0 + r.nextDouble() * 4.0,
      speed: 0.2 + r.nextDouble() * 0.4,
      phase: r.nextDouble() * math.pi * 2,
      rotationSpeed: 0,
    );
  });

  static final List<_Particle> _hearts = List.generate(20, (i) {
    final r = math.Random(i * 311);
    return _Particle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      size: 10.0 + r.nextDouble() * 12.0,
      speed: 0.4 + r.nextDouble() * 0.6,
      phase: r.nextDouble() * math.pi * 2,
      rotationSpeed: (r.nextDouble() - 0.5) * 1.5,
    );
  });

  static final List<_Particle> _sparkles = List.generate(28, (i) {
    final r = math.Random(i * 409);
    return _Particle(
      x: r.nextDouble(),
      y: r.nextDouble(),
      size: 3.0 + r.nextDouble() * 5.0,
      speed: 0.5 + r.nextDouble() * 0.7,
      phase: r.nextDouble() * math.pi * 2,
      rotationSpeed: (r.nextDouble() - 0.5) * 3,
    );
  });

  _BackgroundParticlePainter({
    required this.effect,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (effect) {
      case BackgroundAnimationEffect.floatingPetals:
        _paintPetals(canvas, size, const Color(0xFFFFB7C5));
        break;
      case BackgroundAnimationEffect.rosePetalDrift:
        _paintPetals(canvas, size, const Color(0xFFE53935));
        break;
      case BackgroundAnimationEffect.starryNight:
        _paintStars(canvas, size);
        break;
      case BackgroundAnimationEffect.pulsatingHearts:
        _paintHearts(canvas, size);
        break;
      case BackgroundAnimationEffect.glowingParticles:
        _paintSparkles(canvas, size);
        break;
      case BackgroundAnimationEffect.softGlow:
        _paintSoftGlow(canvas, size);
        break;
      case BackgroundAnimationEffect.auroraWaves:
        _paintAuroraWaves(canvas, size);
        break;
      case BackgroundAnimationEffect.floatingBubbles:
        _paintBubbles(canvas, size);
        break;
      case BackgroundAnimationEffect.confettiCelebration:
        _paintConfetti(canvas, size);
        break;
      case BackgroundAnimationEffect.snowfallRomance:
        _paintSnowfall(canvas, size);
        break;
      case BackgroundAnimationEffect.firefliesMagic:
        _paintFireflies(canvas, size);
        break;
      case BackgroundAnimationEffect.bokehShimmer:
        _paintBokeh(canvas, size);
        break;
      case BackgroundAnimationEffect.none:
        break;
    }
  }

  void _paintPetals(Canvas canvas, Size size, Color petalColor) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _petals) {
      final currentY = ((p.y + progress * p.speed) % 1.2) * size.height - 20;
      final sway = math.sin(progress * math.pi * 4 + p.phase) * 20.0;
      final currentX = ((p.x * size.width + sway) % size.width);
      final currentAngle = progress * math.pi * 2 * p.rotationSpeed + p.phase;

      paint.color = petalColor.withOpacity(0.55);

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate(currentAngle);

      final path = Path();
      path.moveTo(0, -p.size);
      path.quadraticBezierTo(p.size * 0.8, -p.size * 0.3, p.size * 0.5, p.size);
      path.quadraticBezierTo(0, p.size * 0.7, -p.size * 0.5, p.size);
      path.quadraticBezierTo(-p.size * 0.8, -p.size * 0.3, 0, -p.size);
      path.close();

      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  void _paintSoftGlow(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.45;
    final pulse = 0.85 + 0.15 * math.sin(progress * math.pi * 2);
    final radius = math.max(size.width, size.height) * 0.55 * pulse;

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withOpacity(0.28),
          Colors.pinkAccent.withOpacity(0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius));

    canvas.drawCircle(Offset(cx, cy), radius, paint);
  }

  void _paintAuroraWaves(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final w = size.width;
    final h = size.height;

    for (int wave = 0; wave < 3; wave++) {
      final waveProgress = (progress + wave * 0.33) % 1.0;
      final waveY = h * 0.3 + wave * (h * 0.15);
      final path = Path()..moveTo(0, waveY);

      for (double x = 0; x <= w; x += 20) {
        final y = waveY +
            math.sin((x / w * 4 * math.pi) + (waveProgress * 2 * math.pi)) * 24;
        path.lineTo(x, y);
      }
      path.lineTo(w, h);
      path.lineTo(0, h);
      path.close();

      paint.color = (wave == 0
              ? const Color(0xFF00F5D4)
              : wave == 1
                  ? const Color(0xFF7B2CBF)
                  : const Color(0xFFFF70A6))
          .withOpacity(0.08);

      canvas.drawPath(path, paint);
    }
  }

  void _paintBubbles(Canvas canvas, Size size) {
    for (final p in _hearts) {
      final currentY =
          (1.1 - ((p.y + progress * p.speed * 0.7) % 1.2)) * size.height;
      final sway = math.sin(progress * math.pi * 2 + p.phase) * 14.0;
      final currentX = ((p.x * size.width + sway) % size.width);
      final r = p.size * 0.9;
      final center = Offset(currentX, currentY);

      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [
              Colors.white.withOpacity(0.32),
              Colors.white.withOpacity(0.06),
              const Color(0xFFFBCFE8).withOpacity(0.24),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withOpacity(0.42),
      );
      canvas.drawCircle(
        Offset(currentX - r * 0.34, currentY - r * 0.34),
        r * 0.2,
        Paint()..color = Colors.white.withOpacity(0.7),
      );
    }
  }

  void _paintConfetti(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final colors = [
      const Color(0xFFFF595E),
      const Color(0xFFFFCA3A),
      const Color(0xFF8AC926),
      const Color(0xFF1982C4),
      const Color(0xFF6A4C93),
    ];

    for (int i = 0; i < _sparkles.length; i++) {
      final p = _sparkles[i];
      final currentY = ((p.y + progress * p.speed * 1.4) % 1.2) * size.height - 20;
      final currentX = ((p.x * size.width + math.sin(progress * 6 + p.phase) * 18) % size.width);
      final rot = progress * math.pi * 4 * p.rotationSpeed + p.phase;

      paint.color = colors[i % colors.length].withOpacity(0.75);

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate(rot);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size * 1.4, height: p.size * 0.7), paint);
      canvas.restore();
    }
  }

  void _paintSnowfall(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _stars) {
      final currentY = ((p.y + progress * p.speed * 0.8) % 1.2) * size.height - 10;
      final sway = math.sin(progress * math.pi * 3 + p.phase) * 12.0;
      final currentX = ((p.x * size.width + sway) % size.width);

      paint.color = Colors.white.withOpacity(0.65);
      canvas.drawCircle(Offset(currentX, currentY), p.size * 0.7, paint);
    }
  }

  void _paintFireflies(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _sparkles) {
      final swayX = math.sin(progress * 3 + p.phase) * 25.0;
      final swayY = math.cos(progress * 2 + p.phase) * 20.0;
      final currentX = ((p.x * size.width + swayX) % size.width);
      final currentY = ((p.y * size.height + swayY) % size.height);
      final glow = 0.4 + 0.6 * math.sin(progress * math.pi * 4 + p.phase).abs();

      paint.color = const Color(0xFFE2F952).withOpacity(glow * 0.8);
      canvas.drawCircle(Offset(currentX, currentY), p.size * 0.8, paint);

      final haloPaint = Paint()
        ..color = const Color(0xFFC7F464).withOpacity(glow * 0.25)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(currentX, currentY), p.size * 2.2, haloPaint);
    }
  }

  void _paintBokeh(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _hearts) {
      final currentY = (1.1 - ((p.y + progress * p.speed * 0.3) % 1.2)) * size.height;
      final currentX = p.x * size.width;
      final pulse = 0.15 + 0.12 * math.sin(progress * math.pi * 2 + p.phase);

      paint.color = Colors.white.withOpacity(pulse.clamp(0.05, 0.3));
      canvas.drawCircle(Offset(currentX, currentY), p.size * 2.5, paint);
    }
  }

  void _paintStars(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _stars) {
      final opacity =
          ((math.sin(progress * math.pi * 6 + p.phase) + 1.0) / 2.0) * 0.7 +
              0.2;
      paint.color = Colors.white.withOpacity(opacity.clamp(0.0, 1.0));

      final x = p.x * size.width;
      final y = p.y * size.height;

      canvas.drawCircle(Offset(x, y), p.size / 2, paint);

      // Star sparkle cross
      if (p.size > 3.5) {
        final strokePaint = Paint()
          ..color = Colors.white.withOpacity(opacity * 0.7)
          ..strokeWidth = 1.0
          ..style = PaintingStyle.stroke;
        canvas.drawLine(
            Offset(x - p.size, y), Offset(x + p.size, y), strokePaint);
        canvas.drawLine(
            Offset(x, y - p.size), Offset(x, y + p.size), strokePaint);
      }
    }
  }

  void _paintHearts(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _hearts) {
      // Floating upwards
      final currentY =
          (1.1 - ((p.y + progress * p.speed) % 1.2)) * size.height;
      final sway = math.sin(progress * math.pi * 3 + p.phase) * 16.0;
      final currentX = ((p.x * size.width + sway) % size.width);
      final pulse = 1.0 + 0.15 * math.sin(progress * math.pi * 6 + p.phase);

      paint.color = const Color(0xFFFF6B8B).withOpacity(0.4);

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.scale(pulse, pulse);

      final path = Path();
      final s = p.size;
      path.moveTo(0, s * 0.3);
      path.cubicTo(-s * 0.5, -s * 0.4, -s, s * 0.1, 0, s);
      path.cubicTo(s, s * 0.1, s * 0.5, -s * 0.4, 0, s * 0.3);
      path.close();

      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  void _paintSparkles(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in _sparkles) {
      final currentY =
          (1.1 - ((p.y + progress * p.speed) % 1.2)) * size.height;
      final currentX =
          ((p.x * size.width + math.sin(progress * 4 + p.phase) * 12) %
              size.width);
      final opacity =
          ((math.sin(progress * math.pi * 8 + p.phase) + 1.0) / 2.0) * 0.75 +
              0.2;

      paint.color = const Color(0xFFFFD700).withOpacity(opacity.clamp(0.0, 0.9));

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate(progress * math.pi * 2 * p.rotationSpeed);

      final r = p.size;
      final path = Path();
      path.moveTo(0, -r * 1.5);
      path.quadraticBezierTo(0, 0, r * 1.5, 0);
      path.quadraticBezierTo(0, 0, 0, r * 1.5);
      path.quadraticBezierTo(0, 0, -r * 1.5, 0);
      path.quadraticBezierTo(0, 0, 0, -r * 1.5);
      path.close();

      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BackgroundParticlePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.effect != effect;
  }
}

