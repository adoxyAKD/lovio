import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../domain/entities/page_document.dart';
import 'lovio_card_canvas.dart';
import 'surprise_objects_stage.dart';

/// Interactive Full-Screen Surprise Envelope & Gift Box Reveal Experience
class SurpriseOpeningView extends StatefulWidget {
  final PageDocument document;
  final VoidCallback onRevealed;
  final VoidCallback onBack;
  final bool isEmbeddedPreview;
  final bool showBackButton;

  const SurpriseOpeningView({
    super.key,
    required this.document,
    required this.onRevealed,
    required this.onBack,
    this.isEmbeddedPreview = false,
    this.showBackButton = true,
  });

  @override
  State<SurpriseOpeningView> createState() => _SurpriseOpeningViewState();
}

class _SurpriseOpeningViewState extends State<SurpriseOpeningView>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _revealController;
  late final AnimationController _ambientController;

  late final Animation<double> _flapAnimation;
  late final Animation<double> _cardRiseAnimation;
  late final Animation<double> _cardScaleAnimation;
  late final Animation<double> _fadeElementsAnimation;
  late final Animation<double> _burstAnimation;

  bool _isOpening = false;
  final List<_ParticleItem> _particles = [];
  final List<_AmbientParticleItem> _ambientParticles = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();

    final speed = widget.document.surpriseConfig.animationSpeed.clamp(0.5, 2.0);
    _pulseController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (2200 / speed).round()),
    )..repeat(reverse: true);

    _ambientController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (5000 / speed).round()),
    )..repeat();

    _revealController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (2200 / speed).round()),
    );

    _flapAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.0, 0.48, curve: Curves.easeInOutCubic),
      ),
    );

    _burstAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.24, 0.88, curve: Curves.easeOutQuad),
      ),
    );

    _cardRiseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.36, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    _cardScaleAnimation = Tween<double>(begin: 0.68, end: 1.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.65, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _fadeElementsAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _revealController,
        curve: const Interval(0.0, 0.30, curve: Curves.easeOut),
      ),
    );

    _revealController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onRevealed();
      }
    });

    _generateBurstParticles();
    _generateAmbientParticles();
  }

  @override
  void didUpdateWidget(covariant SurpriseOpeningView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document.openingStyle != widget.document.openingStyle ||
        oldWidget.document.surpriseConfig.particleEffect !=
            widget.document.surpriseConfig.particleEffect) {
      _generateBurstParticles();
      _generateAmbientParticles();
    }
    if (oldWidget.document.surpriseConfig.animationSpeed !=
        widget.document.surpriseConfig.animationSpeed) {
      final speed =
          widget.document.surpriseConfig.animationSpeed.clamp(0.5, 2.0);
      _pulseController.duration =
          Duration(milliseconds: (2200 / speed).round());
      _ambientController.duration =
          Duration(milliseconds: (5000 / speed).round());
      _revealController.duration =
          Duration(milliseconds: (2200 / speed).round());
      if (_pulseController.isAnimating) _pulseController.repeat(reverse: true);
      if (_ambientController.isAnimating) _ambientController.repeat();
    }
  }

  void _generateAmbientParticles() {
    final customEffect = widget.document.surpriseConfig.particleEffect;
    if (customEffect == BackgroundAnimationEffect.none &&
        widget.document.surpriseConfig.glowIntensity <= 0.01) {
      _ambientParticles.clear();
      return;
    }

    final effectSymbols = switch (customEffect) {
      BackgroundAnimationEffect.floatingPetals => ['🌸', '🌺', '🌷', '✨'],
      BackgroundAnimationEffect.starryNight => ['⭐', '✨', '🌟', '💫'],
      BackgroundAnimationEffect.pulsatingHearts => ['❤️', '💖', '💕', '💗'],
      BackgroundAnimationEffect.snowfallRomance => ['❄️', '🤍', '✨'],
      BackgroundAnimationEffect.confettiCelebration => [
          '🎉',
          '🎊',
          '🎈',
          '⭐'
        ],
      BackgroundAnimationEffect.rosePetalDrift => ['🌹', '🌸', '✨', '🤍'],
      BackgroundAnimationEffect.floatingBubbles => ['🫧', '✨', '💎'],
      BackgroundAnimationEffect.firefliesMagic => ['💫', '✨', '🌟'],
      _ => null,
    };

    final symbols = effectSymbols ??
        switch (widget.document.openingStyle) {
          OpeningRevealStyle.luxuryGiftBox => [
              '✨',
              '⭐',
              '🌟',
              '💖',
              '💛',
              '💎'
            ],
          OpeningRevealStyle.floralSurprise => [
              '🌸',
              '🌺',
              '🌷',
              '✨',
              '🤍',
              '🍃'
            ],
          OpeningRevealStyle.midnightStarlight => [
              '⭐',
              '✨',
              '🌟',
              '💫',
              '🌙'
            ],
          OpeningRevealStyle.confettiCelebration => [
              '🎉',
              '✨',
              '🎈',
              '⭐',
              '🎊'
            ],
          OpeningRevealStyle.secretHeartLock => ['❤️', '💖', '✨', '🔑', '💎'],
          OpeningRevealStyle.crystalGemMagic => ['💎', '✨', '🔮', '💠', '💜'],
          OpeningRevealStyle.cupidArrow => ['🏹', '💘', '❤️', '✨', '💖'],
          OpeningRevealStyle.polaroidMemoryString => [
              '✨',
              '💡',
              '💛',
              '🌸',
              '📸'
            ],
          OpeningRevealStyle.elegantLetter => ['📜', '✨', '⚜️', '💌', '🕯️'],
          OpeningRevealStyle.minimalCard => ['✨', '💎', '🔷', '💠', '💫'],
          OpeningRevealStyle.classicEnvelope => ['✉️', '⚜️', '✨', '💌', '🤍'],
          OpeningRevealStyle.romanticPinkEnvelope => [
              '❤️',
              '💖',
              '💕',
              '✨',
              '🌸'
            ],
          OpeningRevealStyle.floatingHeartReveal => [
              '💖',
              '💗',
              '💓',
              '✨',
              '💕'
            ],
          OpeningRevealStyle.velvetCurtainReveal => [
              '🎭',
              '✨',
              '🌟',
              '❤️',
              '🥂'
            ],
          OpeningRevealStyle.silkRibbonWrap => ['🎀', '🎁', '✨', '🌸', '💝'],
          OpeningRevealStyle.magicalSparklePortal => [
              '🪄',
              '✨',
              '💫',
              '🔮',
              '🌟'
            ],
          OpeningRevealStyle.birthdayCakeReveal => [
              '🎂',
              '🎈',
              '✨',
              '🕯️',
              '🎊'
            ],
          OpeningRevealStyle.flowerBouquetBloom => [
              '💐',
              '🌹',
              '🌸',
              '🌷',
              '✨'
            ],
          OpeningRevealStyle.floatingBalloons => ['🎈', '🎉', '✨', '🎊', '⭐'],
        };

    _ambientParticles.clear();
    for (int i = 0; i < 18; i++) {
      _ambientParticles.add(
        _AmbientParticleItem(
          symbol: symbols[_random.nextInt(symbols.length)],
          initialX: _random.nextDouble(),
          initialY: _random.nextDouble(),
          speed: 0.4 + _random.nextDouble() * 0.8,
          size: 14.0 + _random.nextDouble() * 12.0,
          driftFrequency: 1.0 + _random.nextDouble() * 2.0,
          driftAmplitude: 15.0 + _random.nextDouble() * 25.0,
          opacity: 0.45 + _random.nextDouble() * 0.45,
        ),
      );
    }
  }

  void _generateBurstParticles() {
    final symbols = switch (widget.document.openingStyle) {
      OpeningRevealStyle.luxuryGiftBox => [
          '✨',
          '⭐',
          '🌟',
          '💖',
          '💛',
          '👑',
          '🎉',
          '💎'
        ],
      OpeningRevealStyle.floralSurprise => [
          '🌸',
          '🌺',
          '🌷',
          '✨',
          '🤍',
          '🍃',
          '💕',
          '💐'
        ],
      OpeningRevealStyle.midnightStarlight => [
          '⭐',
          '✨',
          '🌟',
          '💫',
          '🌌',
          '🌠',
          '🪐',
          '🌙'
        ],
      OpeningRevealStyle.confettiCelebration => [
          '🎉',
          '🎊',
          '✨',
          '🎈',
          '🍾',
          '⭐',
          '🥳',
          '💥'
        ],
      OpeningRevealStyle.secretHeartLock => [
          '🔐',
          '🔑',
          '❤️',
          '💖',
          '✨',
          '🔒',
          '💛',
          '💎'
        ],
      OpeningRevealStyle.crystalGemMagic => [
          '💎',
          '✨',
          '🔮',
          '💠',
          '💍',
          '🌟',
          '💜',
          '🪄'
        ],
      OpeningRevealStyle.cupidArrow => [
          '🏹',
          '💘',
          '❤️',
          '✨',
          '💖',
          '🕊️',
          '🌹',
          '🎯'
        ],
      OpeningRevealStyle.polaroidMemoryString => [
          '📷',
          '✨',
          '💡',
          '🎞️',
          '💛',
          '🌸',
          '🪄',
          '📸'
        ],
      OpeningRevealStyle.elegantLetter => [
          '📜',
          '🖋️',
          '✨',
          '⚜️',
          '🕯️',
          '💌',
          '👑',
          '🕊️'
        ],
      OpeningRevealStyle.minimalCard => [
          '✨',
          '💎',
          '🔷',
          '💠',
          '💫',
          '🔹',
          '✨',
          '⚡'
        ],
      OpeningRevealStyle.classicEnvelope => [
          '✉️',
          '⚜️',
          '✨',
          '📜',
          '🕊️',
          '💌',
          '🤍',
          '⭐'
        ],
      OpeningRevealStyle.romanticPinkEnvelope => [
          '❤️',
          '💖',
          '💕',
          '✨',
          '💗',
          '🌸',
          '💌',
          '🌹'
        ],
      OpeningRevealStyle.floatingHeartReveal => [
          '💖',
          '❤️',
          '💗',
          '💓',
          '💕',
          '✨',
          '🌹',
          '💞'
        ],
      OpeningRevealStyle.velvetCurtainReveal => [
          '🎭',
          '🌟',
          '✨',
          '🥂',
          '🌹',
          '👑',
          '💫',
          '❤️'
        ],
      OpeningRevealStyle.silkRibbonWrap => [
          '🎀',
          '💝',
          '✨',
          '🌸',
          '💖',
          '🎁',
          '💫',
          '🌷'
        ],
      OpeningRevealStyle.magicalSparklePortal => [
          '🪄',
          '✨',
          '💫',
          '🌟',
          '🔮',
          '💠',
          '🌌',
          '⚡'
        ],
      OpeningRevealStyle.birthdayCakeReveal => [
          '🎂',
          '🎈',
          '🎉',
          '✨',
          '🕯️',
          '🥳',
          '🎁',
          '⭐'
        ],
      OpeningRevealStyle.flowerBouquetBloom => [
          '💐',
          '🌹',
          '🌸',
          '🌺',
          '🌷',
          '✨',
          '🤍',
          '🦋'
        ],
      OpeningRevealStyle.floatingBalloons => [
          '🎈',
          '🎉',
          '🎊',
          '✨',
          '💖',
          '⭐',
          '🥳',
          '🎁'
        ],
    };

    _particles.clear();
    for (int i = 0; i < 42; i++) {
      final angle = _random.nextDouble() * 2 * math.pi;
      final distance = 90.0 + _random.nextDouble() * 190.0;
      final symbol = symbols[_random.nextInt(symbols.length)];
      final size = 16.0 + _random.nextDouble() * 20.0;
      final rotation = (_random.nextDouble() - 0.5) * 5;

      _particles.add(_ParticleItem(
        symbol: symbol,
        dx: math.cos(angle) * distance,
        dy: math.sin(angle) * distance - 40,
        size: size,
        rotation: rotation,
      ));
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _ambientController.dispose();
    _revealController.dispose();
    super.dispose();
  }

  void _openSurprise() {
    if (_isOpening) return;
    HapticFeedback.heavyImpact();

    if (MediaQuery.of(context).disableAnimations) {
      widget.onRevealed();
      return;
    }

    setState(() => _isOpening = true);
    _revealController.forward();
  }

  void _skipImmediately() {
    HapticFeedback.selectionClick();
    if (_revealController.isAnimating) {
      _revealController.value = 1.0;
    }
    widget.onRevealed();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.document.openingStyle;
    final occasion = widget.document.occasion;
    final sc = widget.document.surpriseConfig;
    final customIntro = widget.document.openingIntroText.trim();
    final introMessage =
        customIntro.isNotEmpty ? customIntro : occasion.defaultIntroText;
    final introAlign =
        CardCanvasSpec.resolveTextAlign(widget.document.openingTextAlign);
    final introStyle = CardCanvasSpec.resolveGoogleFontStyle(
      widget.document.openingFontFamily,
    ).copyWith(
      fontSize: sc.introFontSize.clamp(13.0, 32.0),
      height: 1.45,
      fontWeight: FontWeight.w600,
      color: Color(widget.document.openingTextColor),
    );
    final buttonLabel = sc.buttonText.trim().isNotEmpty
        ? sc.buttonText.trim()
        : occasion.defaultRevealButtonText;

    final introBlock = FadeTransition(
      opacity: _fadeElementsAnimation,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          double textOpacity = 1.0;
          double textOffsetY = 0.0;
          double textScale = 1.0;
          if (sc.introTextAnimation == 'pulseGlow') {
            textScale = 1.0 + (_pulseController.value - 0.5) * 0.03;
          } else if (sc.introTextAnimation == 'float') {
            textOffsetY = (_pulseController.value - 0.5) * 6.0;
          } else if (sc.introTextAnimation == 'fadeIn') {
            textOpacity = 0.88 + _pulseController.value * 0.12;
          }
          return Opacity(
            opacity: textOpacity,
            child: Transform.translate(
              offset: Offset(0, textOffsetY),
              child: Transform.scale(scale: textScale, child: child),
            ),
          );
        },
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.white.withOpacity(0.24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(sc.buttonColor)
                        .withOpacity(0.18 * sc.glowIntensity),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(occasion.emoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 7),
                  Text(
                    occasion.label,
                    style: AppTextStyles.labelMedium(
                      color: Colors.white.withOpacity(0.96),
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              constraints: const BoxConstraints(maxWidth: 330),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                introMessage,
                textAlign: introAlign,
                style: introStyle,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    final objectBlock = GestureDetector(
      onTap: _isOpening ? _skipImmediately : _openSurprise,
      child: AnimatedBuilder(
        animation: Listenable.merge(
            [_revealController, _pulseController, _ambientController]),
        builder: (context, child) {
          final idle = sc.idleAnimation;
          double pulseScale = 1.0;
          double pulseRotation = 0.0;
          double floatY = 0.0;

          if (!_isOpening && idle != 'none') {
            final v = _pulseController.value - 0.5;
            if (idle == 'gentleBounce') {
              floatY = -v.abs() * 14.0;
              pulseScale = 1.0 + v * 0.03;
            } else if (idle == 'pulseGlow') {
              pulseScale = 1.0 + v * 0.08;
            } else if (idle == 'sway') {
              pulseRotation = v * 0.07;
            } else {
              floatY = v * 9.0;
              pulseScale = 1.0 + v * 0.045;
              pulseRotation = v * 0.025;
            }
          }

          return Transform.translate(
            offset: Offset(0, floatY + sc.objectOffsetY),
            child: Transform.rotate(
              angle: pulseRotation,
              child: Transform.scale(
                scale: pulseScale * sc.objectScale.clamp(0.7, 1.3),
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    SurpriseObjectStage(
                      style: style,
                      flap: _flapAnimation.value,
                      rise: _cardRiseAnimation.value,
                      cardScale: _cardScaleAnimation.value,
                      ambient: _ambientController.value,
                      pulse: _pulseController.value,
                      isOpening: _isOpening,
                      glowIntensity: sc.glowIntensity,
                    ),
                    if (_isOpening) ..._buildBurstParticles(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    final btnRadius = switch (sc.buttonShape) {
      'rounded' => 16.0,
      'softSquare' => 9.0,
      _ => 32.0,
    };
    final baseBtnColor = Color(sc.buttonColor);
    final btnGradient = sc.buttonStyle == 'gradient'
        ? LinearGradient(
            colors: [
              baseBtnColor,
              Color.lerp(baseBtnColor, const Color(0xFF8B5CF6), 0.55) ??
                  const Color(0xFF8B5CF6),
            ],
          )
        : null;

    final buttonBlock = FadeTransition(
      opacity: _fadeElementsAnimation,
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final intensity = sc.buttonAnimationIntensity.clamp(0.0, 1.0);
              double bScale = 1.0;
              double bOffsetY = 0.0;
              if (sc.buttonAnimation == 'pulse') {
                bScale =
                    1.0 + (_pulseController.value - 0.5) * 0.07 * intensity;
              } else if (sc.buttonAnimation == 'bounce') {
                bOffsetY =
                    -(_pulseController.value - 0.5).abs() * 8.0 * intensity;
              } else if (sc.buttonAnimation == 'shimmer') {
                bScale =
                    1.0 + (_pulseController.value - 0.5) * 0.04 * intensity;
              }
              return Transform.translate(
                offset: Offset(0, bOffsetY),
                child: Transform.scale(scale: bScale, child: child),
              );
            },
            child: GestureDetector(
              onTap: _isOpening ? null : _openSurprise,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 15),
                decoration: BoxDecoration(
                  gradient: btnGradient,
                  color: sc.buttonStyle == 'glass'
                      ? Colors.white.withOpacity(0.18)
                      : sc.buttonStyle == 'outline'
                          ? Colors.transparent
                          : (sc.buttonStyle == 'solid' ? baseBtnColor : null),
                  borderRadius: BorderRadius.circular(btnRadius),
                  border: Border.all(
                    color: sc.buttonStyle == 'outline'
                        ? baseBtnColor
                        : Colors.white.withOpacity(0.32),
                    width: sc.buttonStyle == 'outline' ? 2.0 : 1.2,
                  ),
                  boxShadow: sc.buttonGlowIntensity > 0.05
                      ? [
                          BoxShadow(
                            color: baseBtnColor.withOpacity(
                                0.55 * sc.buttonGlowIntensity.clamp(0.0, 1.0)),
                            blurRadius: 24 * sc.buttonGlowIntensity + 4,
                            spreadRadius: 1.5 * sc.buttonGlowIntensity,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(style.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        buttonLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.35,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!widget.isEmbeddedPreview) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: _skipImmediately,
              child: Text(
                'Skip animation ➔',
                style: AppTextStyles.labelMedium(
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final orderedStage = switch (sc.introTextPosition) {
      'center' => [
          objectBlock,
          const SizedBox(height: 20),
          introBlock,
          const SizedBox(height: 22),
          buttonBlock,
        ],
      'bottom' => [
          objectBlock,
          const SizedBox(height: 26),
          buttonBlock,
          const SizedBox(height: 18),
          introBlock,
        ],
      _ => [
          introBlock,
          const SizedBox(height: 24),
          objectBlock,
          const SizedBox(height: 30),
          buttonBlock,
        ],
    };

    final Widget stageBody = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: orderedStage,
      ),
    );

    return ColoredBox(
      color: const Color(0xFF0C0E14),
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: _buildAmbientBackground(style),
              ),
            ),
            if (widget.isEmbeddedPreview)
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: 340,
                    child: stageBody,
                  ),
                ),
              )
            else
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: stageBody,
                  ),
                ),
              ),
            if (!widget.isEmbeddedPreview && widget.showBackButton)
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                left: 16,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.35),
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 18),
                        tooltip: 'Back',
                        onPressed: widget.onBack,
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

  List<Widget> _buildBurstParticles() {
    final progress = _burstAnimation.value;
    if (progress <= 0.0) return [];

    return _particles.map((p) {
      final currentX = p.dx * progress;
      final currentY = p.dy * progress;
      final currentOpacity = (1.0 - progress).clamp(0.0, 1.0);
      final currentScale = 0.5 + progress * 0.7;

      return Positioned(
        left: 140 + currentX,
        top: 90 + currentY,
        child: Opacity(
          opacity: currentOpacity,
          child: Transform.rotate(
            angle: p.rotation * progress,
            child: Transform.scale(
              scale: currentScale,
              child: Text(
                p.symbol,
                style: TextStyle(fontSize: p.size),
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildAmbientBackground(OpeningRevealStyle style) {
    final (baseColor, glowPrimary, glowSecondary) = switch (style) {
      OpeningRevealStyle.midnightStarlight => (
          const Color(0xFF04060F),
          const Color(0xFF38BDF8),
          const Color(0xFF6366F1)
        ),
      OpeningRevealStyle.secretHeartLock => (
          const Color(0xFF0F0407),
          const Color(0xFFE11D48),
          const Color(0xFFF59E0B)
        ),
      OpeningRevealStyle.crystalGemMagic => (
          const Color(0xFF050814),
          const Color(0xFF06B6D4),
          const Color(0xFFA855F7)
        ),
      OpeningRevealStyle.confettiCelebration => (
          const Color(0xFF0F0804),
          const Color(0xFFF59E0B),
          const Color(0xFFEF4444)
        ),
      OpeningRevealStyle.cupidArrow => (
          const Color(0xFF0F0407),
          const Color(0xFFF43F5E),
          const Color(0xFFFB7185)
        ),
      OpeningRevealStyle.polaroidMemoryString => (
          const Color(0xFF0D0A07),
          const Color(0xFFFBBF24),
          const Color(0xFFFB923C)
        ),
      OpeningRevealStyle.elegantLetter => (
          const Color(0xFF0D0B09),
          const Color(0xFFD97706),
          const Color(0xFF92400E)
        ),
      OpeningRevealStyle.floralSurprise => (
          const Color(0xFF0E050A),
          const Color(0xFFF472B6),
          const Color(0xFF34D399)
        ),
      OpeningRevealStyle.luxuryGiftBox => (
          const Color(0xFF0A0413),
          const Color(0xFF9333EA),
          const Color(0xFFF59E0B)
        ),
      OpeningRevealStyle.minimalCard => (
          const Color(0xFF040A14),
          const Color(0xFF38BDF8),
          const Color(0xFF818CF8)
        ),
      OpeningRevealStyle.classicEnvelope => (
          const Color(0xFF0E0A08),
          const Color(0xFFD97706),
          const Color(0xFFB45309)
        ),
      OpeningRevealStyle.romanticPinkEnvelope => (
          const Color(0xFF0E050A),
          const Color(0xFFFF4B8B),
          const Color(0xFF7C3AED)
        ),
      OpeningRevealStyle.floatingHeartReveal => (
          const Color(0xFF110309),
          const Color(0xFFE11D48),
          const Color(0xFFFF4B8B)
        ),
      OpeningRevealStyle.velvetCurtainReveal => (
          const Color(0xFF0E0405),
          const Color(0xFFB91C1C),
          const Color(0xFFF59E0B)
        ),
      OpeningRevealStyle.silkRibbonWrap => (
          const Color(0xFF10060E),
          const Color(0xFFEC4899),
          const Color(0xFFFBCFE8)
        ),
      OpeningRevealStyle.magicalSparklePortal => (
          const Color(0xFF050714),
          const Color(0xFFA855F7),
          const Color(0xFF38BDF8)
        ),
      OpeningRevealStyle.birthdayCakeReveal => (
          const Color(0xFF12060D),
          const Color(0xFFF59E0B),
          const Color(0xFFEC4899)
        ),
      OpeningRevealStyle.flowerBouquetBloom => (
          const Color(0xFF110509),
          const Color(0xFFE11D48),
          const Color(0xFF10B981)
        ),
      OpeningRevealStyle.floatingBalloons => (
          const Color(0xFF060B1A),
          const Color(0xFF3B82F6),
          const Color(0xFFEC4899)
        ),
    };

    final sc = widget.document.surpriseConfig;
    final hasCustomSolid = sc.backgroundType == 'solid';
    final hasCustomGrad = sc.gradientColors.length >= 2;
    final glowScale = sc.glowIntensity.clamp(0.0, 1.0);

    Widget? bgImageWidget;
    final imgPath = sc.backgroundImagePath;
    if (imgPath != null && imgPath.isNotEmpty) {
      ImageProvider? provider;
      if (imgPath.startsWith('data:image')) {
        final idx = imgPath.indexOf(',');
        if (idx != -1) {
          provider = MemoryImage(base64Decode(imgPath.substring(idx + 1)));
        }
      } else if (imgPath.startsWith('http://') ||
          imgPath.startsWith('https://')) {
        provider = NetworkImage(imgPath);
      } else {
        final f = File(imgPath);
        if (f.existsSync()) {
          provider = FileImage(f);
        }
      }

      if (provider != null) {
        Widget img = Image(
          image: provider,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          opacity: AlwaysStoppedAnimation(
              sc.backgroundImageOpacity.clamp(0.05, 1.0)),
        );
        if (sc.backgroundBlur > 0.2) {
          img = ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: sc.backgroundBlur,
              sigmaY: sc.backgroundBlur,
              tileMode: ui.TileMode.clamp,
            ),
            child: img,
          );
        }
        bgImageWidget = Positioned.fill(child: img);
      }
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: BoxDecoration(
            color: hasCustomSolid ? Color(sc.backgroundColor) : null,
            gradient: !hasCustomSolid
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: hasCustomGrad
                        ? sc.gradientColors.map((c) => Color(c)).toList()
                        : [
                            Color.lerp(baseColor, glowPrimary, 0.25) ??
                                baseColor,
                            baseColor,
                          ],
                  )
                : null,
          ),
        ),
        if (bgImageWidget != null) bgImageWidget,
        if (glowScale > 0.02)
          Center(
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    glowPrimary.withOpacity(0.28 * glowScale),
                    glowSecondary.withOpacity(0.14 * glowScale),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        // Single-canvas GPU-friendly ambient particles (zero per-particle saveLayers)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambientController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _AmbientParticleCanvasPainter(
                    particles: _ambientParticles,
                    progress: _ambientController.value,
                    primary: glowPrimary,
                    secondary: glowSecondary,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _AmbientParticleCanvasPainter extends CustomPainter {
  final List<_AmbientParticleItem> particles;
  final double progress;
  final Color primary;
  final Color secondary;

  _AmbientParticleCanvasPainter({
    required this.particles,
    required this.progress,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (particles.isEmpty || size.isEmpty) return;

    for (int i = 0; i < particles.length; i++) {
      final p = particles[i];
      final yPos = ((p.initialY - (progress * p.speed)) % 1.0) * size.height;
      final xOffset = math.sin((progress * 2 * math.pi * p.driftFrequency) +
              (p.initialX * 10)) *
          p.driftAmplitude;
      final xPos = (p.initialX * size.width + xOffset)
          .clamp(6.0, math.max(6.0, size.width - 6.0))
          .toDouble();
      final currentOpacity = (p.opacity *
              (0.55 + 0.45 * math.sin(progress * 2 * math.pi + p.initialX * 5)))
          .clamp(0.1, 0.9)
          .toDouble();

      final color = i.isEven
          ? Color.lerp(primary, Colors.white, 0.45) ?? Colors.white
          : Color.lerp(secondary, Colors.white, 0.45) ?? Colors.white;
      final r = (p.size * 0.24).clamp(2.2, 6.5);
      final center = Offset(xPos, yPos);

      // Soft ambient bokeh halo
      canvas.drawCircle(
        center,
        r * 2.1,
        Paint()..color = color.withOpacity(currentOpacity * 0.22),
      );

      // Crisp star sparkle or orb center
      if (i % 3 == 0) {
        final star = Path()
          ..moveTo(center.dx, center.dy - r * 1.45)
          ..lineTo(center.dx + r * 0.42, center.dy - r * 0.42)
          ..lineTo(center.dx + r * 1.45, center.dy)
          ..lineTo(center.dx + r * 0.42, center.dy + r * 0.42)
          ..lineTo(center.dx, center.dy + r * 1.45)
          ..lineTo(center.dx - r * 0.42, center.dy + r * 0.42)
          ..lineTo(center.dx - r * 1.45, center.dy)
          ..lineTo(center.dx - r * 0.42, center.dy - r * 0.42)
          ..close();
        canvas.drawPath(
          star,
          Paint()..color = Colors.white.withOpacity(currentOpacity * 0.9),
        );
      } else {
        canvas.drawCircle(
          center,
          r,
          Paint()..color = color.withOpacity(currentOpacity * 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientParticleCanvasPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.particles.length != particles.length ||
      oldDelegate.primary != primary;
}

class _AmbientParticleItem {
  final String symbol;
  final double initialX;
  final double initialY;
  final double speed;
  final double size;
  final double driftFrequency;
  final double driftAmplitude;
  final double opacity;

  _AmbientParticleItem({
    required this.symbol,
    required this.initialX,
    required this.initialY,
    required this.speed,
    required this.size,
    required this.driftFrequency,
    required this.driftAmplitude,
    required this.opacity,
  });
}

class _ParticleItem {
  final String symbol;
  final double dx;
  final double dy;
  final double size;
  final double rotation;

  _ParticleItem({
    required this.symbol,
    required this.dx,
    required this.dy,
    required this.size,
    required this.rotation,
  });
}
