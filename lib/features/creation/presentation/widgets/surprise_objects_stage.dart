import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/entities/page_document.dart';

/// Futuristic, Layered 3D-Perspective & CustomPainter Surprise Object Engine
/// Renders each [OpeningRevealStyle] with bespoke vector geometry, volumetric
/// lighting, metallic/glass specular highlights, and distinct reveal choreography.
class SurpriseObjectStage extends StatelessWidget {
  final OpeningRevealStyle style;
  final double flap;
  final double rise;
  final double cardScale;
  final double ambient;
  final double pulse;
  final bool isOpening;
  final double glowIntensity;

  const SurpriseObjectStage({
    super.key,
    required this.style,
    required this.flap,
    required this.rise,
    required this.cardScale,
    required this.ambient,
    required this.pulse,
    required this.isOpening,
    required this.glowIntensity,
  });

  @override
  Widget build(BuildContext context) {
    final (glowA, glowB) = _stagePalette(style);

    return SizedBox(
      width: 290,
      height: 225,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Volumetric stage depth aura + upward reveal beam
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _VolumetricStagePainter(
                  primary: glowA,
                  secondary: glowB,
                  ambient: ambient,
                  flap: flap,
                  rise: rise,
                  glowIntensity: glowIntensity,
                ),
              ),
            ),
          ),

          // Style-specific futuristic animated object
          _buildStyleObject(),
        ],
      ),
    );
  }

  (Color, Color) _stagePalette(OpeningRevealStyle style) {
    return switch (style) {
      OpeningRevealStyle.romanticPinkEnvelope => (
          const Color(0xFFFF4B8B),
          const Color(0xFFA855F7)
        ),
      OpeningRevealStyle.luxuryGiftBox => (
          const Color(0xFFA855F7),
          const Color(0xFFFBBF24)
        ),
      OpeningRevealStyle.classicEnvelope => (
          const Color(0xFFF59E0B),
          const Color(0xFFB91C1C)
        ),
      OpeningRevealStyle.floralSurprise => (
          const Color(0xFFF472B6),
          const Color(0xFF34D399)
        ),
      OpeningRevealStyle.elegantLetter => (
          const Color(0xFFFBBF24),
          const Color(0xFF92400E)
        ),
      OpeningRevealStyle.minimalCard => (
          const Color(0xFF38BDF8),
          const Color(0xFF818CF8)
        ),
      OpeningRevealStyle.midnightStarlight => (
          const Color(0xFF38BDF8),
          const Color(0xFF6366F1)
        ),
      OpeningRevealStyle.confettiCelebration => (
          const Color(0xFFEF4444),
          const Color(0xFFFBBF24)
        ),
      OpeningRevealStyle.secretHeartLock => (
          const Color(0xFFE11D48),
          const Color(0xFFF59E0B)
        ),
      OpeningRevealStyle.crystalGemMagic => (
          const Color(0xFF22D3EE),
          const Color(0xFFC084FC)
        ),
      OpeningRevealStyle.cupidArrow => (
          const Color(0xFFF43F5E),
          const Color(0xFFFBCFE8)
        ),
      OpeningRevealStyle.polaroidMemoryString => (
          const Color(0xFFFBBF24),
          const Color(0xFFFB923C)
        ),
      OpeningRevealStyle.floatingHeartReveal => (
          const Color(0xFFFF4B8B),
          const Color(0xFFE11D48)
        ),
      OpeningRevealStyle.velvetCurtainReveal => (
          const Color(0xFFDC2626),
          const Color(0xFFFBBF24)
        ),
      OpeningRevealStyle.silkRibbonWrap => (
          const Color(0xFFEC4899),
          const Color(0xFFFCE7F3)
        ),
      OpeningRevealStyle.magicalSparklePortal => (
          const Color(0xFFA855F7),
          const Color(0xFF22D3EE)
        ),
      OpeningRevealStyle.birthdayCakeReveal => (
          const Color(0xFFF59E0B),
          const Color(0xFFEC4899)
        ),
      OpeningRevealStyle.flowerBouquetBloom => (
          const Color(0xFFE11D48),
          const Color(0xFF10B981)
        ),
      OpeningRevealStyle.floatingBalloons => (
          const Color(0xFF38BDF8),
          const Color(0xFFEC4899)
        ),
    };
  }

  Widget _buildStyleObject() {
    switch (style) {
      case OpeningRevealStyle.romanticPinkEnvelope:
        return _buildEnvelopeScene(
          bodyTop: const Color(0xFFFF85B3),
          bodyBottom: const Color(0xFFBE185D),
          flapClosedTop: const Color(0xFFFFB6D2),
          flapClosedBottom: const Color(0xFFF43F5E),
          flapOpenColor: const Color(0xFF9D174D),
          trimColor: const Color(0xFFFDE68A),
          cardGradient: const [Color(0xFFFFF5F8), Color(0xFFFFE4EE)],
          sealColor: const Color(0xFFE11D48),
          heartSeal: true,
        );
      case OpeningRevealStyle.classicEnvelope:
        return _buildEnvelopeScene(
          bodyTop: const Color(0xFFF5EFE6),
          bodyBottom: const Color(0xFFD6C7B2),
          flapClosedTop: const Color(0xFFFFFCF7),
          flapClosedBottom: const Color(0xFFE7DBC8),
          flapOpenColor: const Color(0xFFBCAAA4),
          trimColor: const Color(0xFFD97706),
          cardGradient: const [Color(0xFFFFFDF9), Color(0xFFFEF3C7)],
          sealColor: const Color(0xFF991B1B),
          heartSeal: false,
        );
      case OpeningRevealStyle.minimalCard:
        return _buildHoloOrigamiScene();
      case OpeningRevealStyle.luxuryGiftBox:
        return _buildGiftCubeScene(
          boxTop: const Color(0xFF581C87),
          boxBottom: const Color(0xFF2E1065),
          lidTop: const Color(0xFF7E22CE),
          lidBottom: const Color(0xFF4C1D95),
          ribbonStart: const Color(0xFFFEF08A),
          ribbonEnd: const Color(0xFFF59E0B),
          crestAccent: const Color(0xFFD97706),
          crestBg: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
        );
      case OpeningRevealStyle.confettiCelebration:
        return _buildPartyCelebrationScene();
      case OpeningRevealStyle.floralSurprise:
        return _buildBotanicalLotusScene();
      case OpeningRevealStyle.elegantLetter:
        return _buildRoyalScrollScene();
      case OpeningRevealStyle.midnightStarlight:
        return _buildAstrolabeScene();
      case OpeningRevealStyle.secretHeartLock:
        return _buildHeartVaultScene();
      case OpeningRevealStyle.crystalGemMagic:
        return _buildPrismCrystalScene();
      case OpeningRevealStyle.cupidArrow:
        return _buildWingedCupidScene();
      case OpeningRevealStyle.polaroidMemoryString:
        return _buildFairyPolaroidScene();
      case OpeningRevealStyle.floatingHeartReveal:
        return _buildSculptedHeartOrbScene();
      case OpeningRevealStyle.velvetCurtainReveal:
        return _buildCinemaVelvetScene();
      case OpeningRevealStyle.silkRibbonWrap:
        return _buildSilkParcelScene();
      case OpeningRevealStyle.magicalSparklePortal:
        return _buildArcanePortalScene();
      case OpeningRevealStyle.birthdayCakeReveal:
        return _buildArtisanCakeScene();
      case OpeningRevealStyle.flowerBouquetBloom:
        return _buildRoseBouquetScene();
      case OpeningRevealStyle.floatingBalloons:
        return _buildHeliumBalloonsScene();
    }
  }

  Widget _emergingGlassCrest({
    required double offsetY,
    required List<Color> gradient,
    required Color borderColor,
    required Widget emblem,
  }) {
    final revealGlow = rise.clamp(0.0, 1.0);
    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.scale(
        scale: isOpening ? (0.84 + cardScale * 0.16) : 0.86,
        child: Container(
          width: 224,
          height: 144,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor.withOpacity(0.85),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: borderColor.withOpacity(0.32 + revealGlow * 0.35),
                blurRadius: 18 + revealGlow * 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Subtle diagonal specular glaze
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(-1.2 + ambient * 2.2, -1),
                        end: Alignment(-0.4 + ambient * 2.2, 1),
                        colors: [
                          Colors.white.withOpacity(0.0),
                          Colors.white.withOpacity(0.32),
                          Colors.white.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              emblem,
            ],
          ),
        ),
      ),
    );
  }

  // 1 & 3. Luminous Envelope + 3D Flap + Faceted Seal
  Widget _buildEnvelopeScene({
    required Color bodyTop,
    required Color bodyBottom,
    required Color flapClosedTop,
    required Color flapClosedBottom,
    required Color flapOpenColor,
    required Color trimColor,
    required List<Color> cardGradient,
    required Color sealColor,
    required bool heartSeal,
  }) {
    final flapAngle = flap * math.pi;
    final cardOffset = -rise * 116.0;
    final sealBreak = (1.0 - flap * 2.8).clamp(0.0, 1.0);

    return SizedBox(
      width: 280,
      height: 205,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Envelope Interior Chamber
          Container(
            width: 266,
            height: 172,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  bodyBottom,
                  Color.lerp(bodyBottom, Colors.black, 0.25) ?? bodyBottom,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: trimColor.withOpacity(0.5), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: bodyBottom.withOpacity(0.45),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
          ),

          // Emerging Luminous Crest
          Positioned(
            top: 22 + cardOffset,
            child: _emergingGlassCrest(
              offsetY: 0,
              gradient: cardGradient,
              borderColor: trimColor,
              emblem: Icon(
                heartSeal ? Icons.favorite_rounded : Icons.auto_awesome_rounded,
                size: 40,
                color: sealColor,
              ),
            ),
          ),

          // Bevel Pocket Front
          Positioned(
            bottom: 14,
            child: CustomPaint(
              size: const Size(266, 114),
              painter: _LuminousEnvelopePocketPainter(
                topColor: bodyTop,
                bottomColor: bodyBottom,
                trimColor: trimColor,
              ),
            ),
          ),

          // 3D Hinged Top Flap
          Positioned(
            top: 19,
            child: Transform(
              alignment: Alignment.topCenter,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0022)
                ..rotateX(-flapAngle),
              child: CustomPaint(
                size: const Size(266, 98),
                painter: _LuminousEnvelopeFlapPainter(
                  topColor: flap > 0.5 ? flapOpenColor : flapClosedTop,
                  bottomColor: flap > 0.5 ? bodyBottom : flapClosedBottom,
                  trimColor: trimColor,
                  isFlipped: flap > 0.5,
                ),
              ),
            ),
          ),

          // Sculpted Faceted Wax / Crystal Seal (Splits & dissolves smoothly)
          if (sealBreak > 0.01)
            Positioned(
              top: 84,
              child: Opacity(
                opacity: sealBreak,
                child: Transform.scale(
                  scale: 1.0 + (1.0 - sealBreak) * 0.25,
                  child: CustomPaint(
                    size: const Size(52, 52),
                    painter: _WaxSealPainter(
                      primary: sealColor,
                      rim: trimColor,
                      heartCore: heartSeal,
                      shimmer: pulse,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 2. Luxury Faceted Gift Cube + Untying Silk Bow
  Widget _buildGiftCubeScene({
    required Color boxTop,
    required Color boxBottom,
    required Color lidTop,
    required Color lidBottom,
    required Color ribbonStart,
    required Color ribbonEnd,
    required Color crestAccent,
    required List<Color> crestBg,
  }) {
    final lidLift = -flap * 108.0;
    final ribbonUntie = flap * 24.0;
    final cardOffset = -rise * 104.0;

    return SizedBox(
      width: 268,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Rising Crest
          Positioned(
            top: 34 + cardOffset,
            child: _emergingGlassCrest(
              offsetY: 0,
              gradient: crestBg,
              borderColor: ribbonEnd,
              emblem: Icon(Icons.card_giftcard_rounded,
                  size: 40, color: crestAccent),
            ),
          ),

          // Cube Body with Metallic Vertical Ribbon
          Positioned(
            bottom: 12,
            child: Container(
              width: 224,
              height: 132,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [boxTop, boxBottom],
                ),
                borderRadius: BorderRadius.circular(18),
                border:
                    Border.all(color: Colors.white.withOpacity(0.2), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: boxTop.withOpacity(0.5),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 30,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [ribbonEnd, ribbonStart, ribbonEnd],
                      ),
                    ),
                  ),
                  // Horizontal Subtle Rim Highlight
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(17)),
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withOpacity(0.24),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Beveled Lifting Lid + Vector 3D Ribbon Bow
          Positioned(
            top: 44 + lidLift,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.002)
                ..rotateX(flap * 0.35)
                ..rotateZ(-flap * 0.14),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 242,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [lidTop, lidBottom],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.28), width: 1.2),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [ribbonEnd, ribbonStart, ribbonEnd],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: -28,
                    child: CustomPaint(
                      size: const Size(116, 42),
                      painter: _RibbonBowPainter(
                        ribbonLight: ribbonStart,
                        ribbonDark: ribbonEnd,
                        untieSpread: ribbonUntie,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 6. Futuristic Smoked Cyber-Glass Origami Capsule
  Widget _buildHoloOrigamiScene() {
    final openProgress = flap;
    final cardOffset = -rise * 116.0;

    return SizedBox(
      width: 276,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 26 + cardOffset,
            child: _emergingGlassCrest(
              offsetY: 0,
              gradient: const [Color(0xFF0F172A), Color(0xFF1E293B)],
              borderColor: const Color(0xFF38BDF8),
              emblem: const Icon(Icons.diamond_rounded,
                  size: 38, color: Color(0xFF38BDF8)),
            ),
          ),
          Positioned(
            bottom: 14,
            child: Container(
              width: 256,
              height: 130,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF0F172A).withOpacity(0.92),
                    const Color(0xFF1E1B4B).withOpacity(0.92),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: const Color(0xFF38BDF8).withOpacity(0.55),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0EA5E9).withOpacity(0.35),
                    blurRadius: 26,
                  ),
                ],
              ),
            ),
          ),
          // Twin Split Origami Wings Opening Laterally in 3D Perspective
          Positioned(
            bottom: 14,
            left: 10,
            child: Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0025)
                ..rotateY(-openProgress * math.pi * 0.48),
              child: CustomPaint(
                size: const Size(128, 130),
                painter: _HoloWingPanelPainter(isLeft: true),
              ),
            ),
          ),
          Positioned(
            bottom: 14,
            right: 10,
            child: Transform(
              alignment: Alignment.centerRight,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0025)
                ..rotateY(openProgress * math.pi * 0.48),
              child: CustomPaint(
                size: const Size(128, 130),
                painter: _HoloWingPanelPainter(isLeft: false),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Botanical Double-Ring Lotus Bloom
  Widget _buildBotanicalLotusScene() {
    final bloom = flap;
    final breath = math.sin(ambient * 2 * math.pi) * 0.04;
    final cardOffset = -rise * 114.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 32 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFF1F2), Color(0xFFFCE7F3)],
                borderColor: const Color(0xFFF472B6),
                emblem: const Icon(Icons.local_florist_rounded,
                    size: 40, color: Color(0xFFEC4899)),
              ),
            ),
          Transform.scale(
            scale: 1.0 + breath + bloom * 0.3,
            child: Opacity(
              opacity: (1.0 - bloom * 0.72).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(210, 210),
                painter: _BotanicalPetalRingPainter(
                  bloom: bloom,
                  ambient: ambient,
                  outerColor: const Color(0xFFF472B6),
                  innerColor: const Color(0xFFFB7185),
                  coreColor: const Color(0xFFFDE68A),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 5. Royal Unfurling Parchment Scroll
  Widget _buildRoyalScrollScene() {
    final unfurl = flap;
    final currentH = 62.0 + unfurl * 116.0;
    const gold = Color(0xFFD97706);

    return SizedBox(
      width: 268,
      height: 215,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Unfurling Vellum Sheet
          Container(
            width: 216,
            height: currentH,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFFDF7), Color(0xFFFEF3C7), Color(0xFFFDE68A)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: gold, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: gold.withOpacity(0.35),
                  blurRadius: 24,
                ),
              ],
            ),
            child: unfurl > 0.35
                ? Opacity(
                    opacity: ((unfurl - 0.35) * 1.6).clamp(0.0, 1.0),
                    child: const Center(
                      child: Icon(Icons.history_edu_rounded,
                          size: 36, color: Color(0xFF92400E)),
                    ),
                  )
                : null,
          ),

          // Top Turned-Gold Finial Cylinder
          Positioned(
            top: 105 - currentH / 2 - 12,
            child: _scrollCylinderBar(gold),
          ),

          // Bottom Turned-Gold Finial Cylinder
          Positioned(
            top: 105 + currentH / 2 - 12,
            child: _scrollCylinderBar(gold),
          ),

          // Central Clasp Seal fading out as scroll unfurls
          if (unfurl < 0.45)
            Opacity(
              opacity: (1.0 - unfurl * 2.2).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(48, 48),
                painter: _WaxSealPainter(
                  primary: const Color(0xFF991B1B),
                  rim: const Color(0xFFFDE68A),
                  heartCore: false,
                  shimmer: pulse,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _scrollCylinderBar(Color gold) {
    return Container(
      width: 248,
      height: 22,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDE68A), Color(0xFFD97706), Color(0xFF78350F)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFEF3C7), width: 0.8),
        boxShadow: const [
          BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
    );
  }

  // 7. Celestial Orbital Astrolabe
  Widget _buildAstrolabeScene() {
    final openProgress = flap;
    final split = openProgress * 64.0;
    final cardOffset = -rise * 116.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFF1E1B4B), Color(0xFF0F172A)],
                borderColor: const Color(0xFF38BDF8),
                emblem: const Icon(Icons.nights_stay_rounded,
                    size: 40, color: Color(0xFFFDE68A)),
              ),
            ),
          Transform.scale(
            scale: 1.0 + openProgress * 0.25,
            child: Opacity(
              opacity: (1.0 - openProgress * 0.82).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(216, 216),
                painter: _AstrolabeOrbPainter(
                  ambient: ambient,
                  split: split,
                  primary: const Color(0xFF38BDF8),
                  gold: const Color(0xFFFDE68A),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 8. Party Confetti Celebration Box with Launching Ribbons
  Widget _buildPartyCelebrationScene() {
    final launch = flap;
    final cardOffset = -rise * 112.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 30 + cardOffset,
            child: _emergingGlassCrest(
              offsetY: 0,
              gradient: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
              borderColor: const Color(0xFFF59E0B),
              emblem: const Icon(Icons.celebration_rounded,
                  size: 40, color: Color(0xFFEF4444)),
            ),
          ),
          // Painted Celebration Streamers arcing out when lid pops
          if (launch > 0.05)
            CustomPaint(
              size: const Size(260, 200),
              painter: _StreamerArcPainter(progress: launch),
            ),
          Positioned(
            bottom: 12,
            child: _buildGiftCubeScene(
              boxTop: const Color(0xFFEF4444),
              boxBottom: const Color(0xFFB91C1C),
              lidTop: const Color(0xFFF87171),
              lidBottom: const Color(0xFFDC2626),
              ribbonStart: const Color(0xFFFEF08A),
              ribbonEnd: const Color(0xFFF59E0B),
              crestAccent: const Color(0xFFEF4444),
              crestBg: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
            ),
          ),
        ],
      ),
    );
  }

  // 9. Precision CNC Heart Vault Padlock
  Widget _buildHeartVaultScene() {
    final unlock = flap;
    final doorSwing = unlock * math.pi * 0.48;
    final shackleLift = unlock * 28.0;
    final cardOffset = -rise * 112.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Brushed Gold Shackle Arch
          Positioned(
            top: 16 - shackleLift,
            child: Container(
              width: 118,
              height: 92,
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(59)),
                border: Border.all(
                  color: const Color(0xFFFDE68A),
                  width: 13,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF59E0B).withOpacity(0.45),
                    blurRadius: 16,
                  ),
                ],
              ),
            ),
          ),

          if (isOpening)
            Positioned(
              top: 32 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
                borderColor: const Color(0xFFE11D48),
                emblem: const Icon(Icons.lock_open_rounded,
                    size: 38, color: Color(0xFFE11D48)),
              ),
            ),

          // Left Vault Wing
          Positioned(
            left: 34,
            bottom: 14,
            child: Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0022)
                ..rotateY(-doorSwing),
              child: Container(
                width: 104,
                height: 136,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF9F1239), Color(0xFF4C0519)],
                  ),
                  borderRadius:
                      const BorderRadius.horizontal(left: Radius.circular(24)),
                  border: Border.all(
                      color: const Color(0xFFFDE68A).withOpacity(0.75),
                      width: 1.5),
                ),
              ),
            ),
          ),

          // Right Vault Wing
          Positioned(
            right: 34,
            bottom: 14,
            child: Transform(
              alignment: Alignment.centerRight,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0022)
                ..rotateY(doorSwing),
              child: Container(
                width: 104,
                height: 136,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF881337), Color(0xFF3F0415)],
                  ),
                  borderRadius:
                      const BorderRadius.horizontal(right: Radius.circular(24)),
                  border: Border.all(
                      color: const Color(0xFFFDE68A).withOpacity(0.75),
                      width: 1.5),
                ),
              ),
            ),
          ),

          // Rotating Gold Keyhole Medallion
          if (unlock < 0.55)
            Positioned(
              bottom: 60,
              child: Opacity(
                opacity: (1.0 - unlock * 1.8).clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: unlock * math.pi * 0.5,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0xFFFEF3C7), Color(0xFFD97706)],
                      ),
                      border: Border.all(color: Colors.white70, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFBBF24).withOpacity(0.55),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.vpn_key_rounded,
                        size: 22, color: Color(0xFF78350F)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 10. Multi-Facet Refractive Diamond Prism
  Widget _buildPrismCrystalScene() {
    final openProgress = flap;
    final cardOffset = -rise * 116.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFECFEFF), Color(0xFFF5F3FF)],
                borderColor: const Color(0xFF22D3EE),
                emblem: const Icon(Icons.auto_awesome_rounded,
                    size: 40, color: Color(0xFF06B6D4)),
              ),
            ),
          Transform.scale(
            scale: 1.0 + openProgress * 0.22,
            child: Opacity(
              opacity: (1.0 - openProgress * 0.85).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(190, 190),
                painter: _FacetedGemPainter(
                  ambient: ambient,
                  split: openProgress * 42.0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 11. Winged Rose-Gold Heart + Gliding Cupid Arrow
  Widget _buildWingedCupidScene() {
    final openProgress = flap;
    final wingFlap = math.sin(ambient * 2 * math.pi) * 0.14;
    final cardOffset = -rise * 114.0;

    return SizedBox(
      width: 284,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFF1F2), Color(0xFFFFD6E0)],
                borderColor: const Color(0xFFF43F5E),
                emblem: const Icon(Icons.favorite_rounded,
                    size: 40, color: Color(0xFFE11D48)),
              ),
            ),
          Opacity(
            opacity: (1.0 - openProgress * 0.82).clamp(0.0, 1.0),
            child: CustomPaint(
              size: const Size(256, 175),
              painter: _WingedHeartArrowPainter(
                wingAngle: wingFlap - openProgress * 0.45,
                arrowTravel: openProgress,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 12. Catenary Warm Fairy-Light Polaroid Garland
  Widget _buildFairyPolaroidScene() {
    final split = flap * 72.0;
    final cardOffset = -rise * 112.0;

    return SizedBox(
      width: 286,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 8,
            child: CustomPaint(
              size: const Size(280, 62),
              painter: _FairyStringPainter(ambient: ambient),
            ),
          ),
          if (isOpening)
            Positioned(
              top: 36 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFFDF5), Color(0xFFFEF3C7)],
                borderColor: const Color(0xFFF59E0B),
                emblem: const Icon(Icons.photo_camera_rounded,
                    size: 38, color: Color(0xFFD97706)),
              ),
            ),
          Positioned(
            left: 26 - split,
            top: 44,
            child: _polaroidCardFrame(
              angle: -0.1 - flap * 0.16,
              colors: const [Color(0xFFFF85B3), Color(0xFFFB7185)],
              icon: Icons.favorite_rounded,
            ),
          ),
          Positioned(
            right: 26 - split,
            top: 44,
            child: _polaroidCardFrame(
              angle: 0.1 + flap * 0.16,
              colors: const [Color(0xFFFBBF24), Color(0xFFF97316)],
              icon: Icons.auto_awesome_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _polaroidCardFrame({
    required double angle,
    required List<Color> colors,
    required IconData icon,
  }) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: 96,
        height: 120,
        padding: const EdgeInsets.fromLTRB(7, 7, 7, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Colors.black38,
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
          child: Center(child: Icon(icon, color: Colors.white, size: 28)),
        ),
      ),
    );
  }

  // 13. Levitating Sculpted 3D Glass Heart Orb
  Widget _buildSculptedHeartOrbScene() {
    final bloom = flap;
    final cardOffset = -rise * 118.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          for (int i = 0; i < 3; i++)
            Container(
              width: 144 + i * 38 + bloom * 68,
              height: 144 + i * 38 + bloom * 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFFF4B8B)
                      .withOpacity((0.36 - i * 0.09) * (1 - bloom * 0.65)),
                  width: 1.6,
                ),
              ),
            ),
          if (isOpening)
            Positioned(
              top: 32 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFF1F2), Color(0xFFFCE7F3)],
                borderColor: const Color(0xFFFF4B8B),
                emblem: const Icon(Icons.favorite_rounded,
                    size: 40, color: Color(0xFFE11D48)),
              ),
            ),
          Transform.scale(
            scale: 1.0 + bloom * 0.3,
            child: Opacity(
              opacity: (1.0 - bloom * 0.85).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(146, 140),
                painter: _HeartLobePainter(
                  primary: const Color(0xFFFF4B8B),
                  deep: const Color(0xFF9F1239),
                  pulse: pulse,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 14. Pleated Crimson Velvet Drapes under Warm Spotlights
  Widget _buildCinemaVelvetScene() {
    final part = flap;
    final cardOffset = -rise * 112.0;

    return SizedBox(
      width: 282,
      height: 215,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 268,
            height: 186,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1A1025), Color(0xFF09070F)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFBBF24), width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF59E0B).withOpacity(0.28),
                  blurRadius: 24,
                ),
              ],
            ),
          ),
          if (isOpening)
            Positioned(
              top: 26 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                borderColor: const Color(0xFFFBBF24),
                emblem: const Icon(Icons.theater_comedy_rounded,
                    size: 38, color: Color(0xFFB45309)),
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 264,
              height: 182,
              child: CustomPaint(
                painter: _VelvetDrapePainter(partProgress: part),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 15. Frosted Silk Ribbon Wrap Parcel
  Widget _buildSilkParcelScene() {
    final part = flap;
    final split = part * 128.0;
    final cardOffset = -rise * 112.0;

    return SizedBox(
      width: 276,
      height: 215,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFF5F8), Color(0xFFFCE7F3)],
                borderColor: const Color(0xFFEC4899),
                emblem: const Icon(Icons.redeem_rounded,
                    size: 40, color: Color(0xFFDB2777)),
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              width: 244,
              height: 168,
              child: Stack(
                children: [
                  Positioned(
                    left: -split,
                    top: 0,
                    bottom: 0,
                    width: 122,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFFBCFE8), Color(0xFFF472B6)],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -split,
                    top: 0,
                    bottom: 0,
                    width: 122,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFF472B6), Color(0xFFEC4899)],
                        ),
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: (1 - part * 1.4).clamp(0.0, 1.0),
                    child: Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            height: 20,
                            width: 244,
                            color: const Color(0xFFBE185D).withOpacity(0.85),
                          ),
                          Container(
                            width: 20,
                            height: 168,
                            color: const Color(0xFFDB2777).withOpacity(0.9),
                          ),
                          CustomPaint(
                            size: const Size(110, 44),
                            painter: _RibbonBowPainter(
                              ribbonLight: const Color(0xFFFCE7F3),
                              ribbonDark: const Color(0xFFDB2777),
                              untieSpread: part * 28.0,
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
    );
  }

  // 16. Arcane Geometric Sparkle Portal
  Widget _buildArcanePortalScene() {
    final openProgress = flap;
    final cardOffset = -rise * 116.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFF1E1B4B), Color(0xFF312E81)],
                borderColor: const Color(0xFF38BDF8),
                emblem: const Icon(Icons.auto_fix_high_rounded,
                    size: 40, color: Color(0xFF38BDF8)),
              ),
            ),
          Transform.scale(
            scale: 1.0 + openProgress * 0.45,
            child: Opacity(
              opacity: (1.0 - openProgress * 0.85).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(216, 216),
                painter: _AstrolabeOrbPainter(
                  ambient: ambient,
                  split: openProgress * 56.0,
                  primary: const Color(0xFFA855F7),
                  gold: const Color(0xFF22D3EE),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 17. Artisan Multi-Tier Celebration Cake + Flickering Vector Flames
  Widget _buildArtisanCakeScene() {
    final openProgress = flap;
    final cardOffset = -rise * 114.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                borderColor: const Color(0xFFF59E0B),
                emblem: const Icon(Icons.cake_rounded,
                    size: 40, color: Color(0xFFEC4899)),
              ),
            ),
          Opacity(
            opacity: (1.0 - openProgress * 0.78).clamp(0.0, 1.0),
            child: CustomPaint(
              size: const Size(220, 186),
              painter: _ArtisanCakePainter(
                ambient: ambient,
                blowOut: openProgress,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 18. Sculpted Geometric Rose Bouquet
  Widget _buildRoseBouquetScene() {
    final bloom = flap;
    final cardOffset = -rise * 114.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
                borderColor: const Color(0xFFE11D48),
                emblem: const Icon(Icons.spa_rounded,
                    size: 40, color: Color(0xFFE11D48)),
              ),
            ),
          Transform.scale(
            scale: 1.0 + bloom * 0.25,
            child: Opacity(
              opacity: (1.0 - bloom * 0.8).clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(220, 200),
                painter: _RoseBouquetPainter(
                  bloom: bloom,
                  ambient: ambient,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 19. Translucent Glossy 3D Helium Balloons
  Widget _buildHeliumBalloonsScene() {
    final lift = flap;
    final cardOffset = -rise * 114.0;

    return SizedBox(
      width: 276,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (isOpening)
            Positioned(
              top: 28 + cardOffset,
              child: _emergingGlassCrest(
                offsetY: 0,
                gradient: const [Color(0xFFEFF6FF), Color(0xFFFDF2F8)],
                borderColor: const Color(0xFF3B82F6),
                emblem: const Icon(Icons.celebration_rounded,
                    size: 40, color: Color(0xFFEC4899)),
              ),
            ),
          Opacity(
            opacity: (1.0 - lift * 0.88).clamp(0.0, 1.0),
            child: CustomPaint(
              size: const Size(246, 210),
              painter: _HeliumBalloonsPainter(
                ambient: ambient,
                lift: lift,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// BESPOKE CUSTOM PAINTERS
// =============================================================================

class _VolumetricStagePainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final double ambient;
  final double flap;
  final double rise;
  final double glowIntensity;

  _VolumetricStagePainter({
    required this.primary,
    required this.secondary,
    required this.ambient,
    required this.flap,
    required this.rise,
    required this.glowIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 8);
    final g = glowIntensity.clamp(0.0, 1.0);
    if (g <= 0.01) return;

    // 1. Subtle Orbital Halo Ring
    final ringRadius = 104.0 + flap * 26.0;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = SweepGradient(
        startAngle: ambient * 2 * math.pi,
        endAngle: ambient * 2 * math.pi + 2 * math.pi,
        colors: [
          primary.withOpacity(0.02),
          primary.withOpacity(0.45 * g),
          secondary.withOpacity(0.45 * g),
          Colors.white.withOpacity(0.25 * g),
          primary.withOpacity(0.02),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: ringRadius));
    canvas.drawCircle(center, ringRadius, ringPaint);

    // 2. Volumetric Light Beam Emerging During Open
    if (flap > 0.05) {
      final beamOpacity = (flap * 0.42 * g).clamp(0.0, 0.55);
      final beamPath = Path()
        ..moveTo(center.dx - 28, center.dy)
        ..lineTo(center.dx - 115, 0)
        ..lineTo(center.dx + 115, 0)
        ..lineTo(center.dx + 28, center.dy)
        ..close();

      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.white.withOpacity(beamOpacity),
            primary.withOpacity(beamOpacity * 0.55),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, center.dy));
      canvas.drawPath(beamPath, beamPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _VolumetricStagePainter old) =>
      old.primary != primary ||
      old.ambient != ambient ||
      old.flap != flap ||
      old.glowIntensity != glowIntensity;
}

class _LuminousEnvelopePocketPainter extends CustomPainter {
  final Color topColor;
  final Color bottomColor;
  final Color trimColor;

  _LuminousEnvelopePocketPainter({
    required this.topColor,
    required this.bottomColor,
    required this.trimColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height * 0.54)
      ..lineTo(0, 0)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(rect);

    final borderPaint = Paint()
      ..color = trimColor.withOpacity(0.55)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _LuminousEnvelopePocketPainter old) =>
      old.topColor != topColor || old.bottomColor != bottomColor;
}

class _LuminousEnvelopeFlapPainter extends CustomPainter {
  final Color topColor;
  final Color bottomColor;
  final Color trimColor;
  final bool isFlipped;

  _LuminousEnvelopeFlapPainter({
    required this.topColor,
    required this.bottomColor,
    required this.trimColor,
    required this.isFlipped,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = Path();
    if (!isFlipped) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width / 2, 0)
        ..close();
    }

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(rect);
    final border = Paint()
      ..color = trimColor.withOpacity(0.6)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, paint);
    canvas.drawPath(path, border);
  }

  @override
  bool shouldRepaint(covariant _LuminousEnvelopeFlapPainter old) =>
      old.isFlipped != isFlipped || old.topColor != topColor;
}

class _WaxSealPainter extends CustomPainter {
  final Color primary;
  final Color rim;
  final bool heartCore;
  final double shimmer;

  _WaxSealPainter({
    required this.primary,
    required this.rim,
    required this.heartCore,
    required this.shimmer,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.45;

    // Scalloped Organic Wax Edge
    final sealPath = Path();
    const lobes = 12;
    for (int i = 0; i <= lobes * 6; i++) {
      final a = (i / (lobes * 6)) * 2 * math.pi;
      final wave = 1.0 + math.sin(a * lobes) * 0.08;
      final pt = Offset(c.dx + math.cos(a) * r * wave,
          c.dy + math.sin(a) * r * wave);
      if (i == 0) {
        sealPath.moveTo(pt.dx, pt.dy);
      } else {
        sealPath.lineTo(pt.dx, pt.dy);
      }
    }
    sealPath.close();

    canvas.drawCircle(
      Offset(c.dx, c.dy + 3),
      r * 1.12,
      Paint()..color = Colors.black.withOpacity(0.28),
    );
    canvas.drawPath(
      sealPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            Color.lerp(primary, Colors.white, 0.25) ?? primary,
            primary,
            Color.lerp(primary, Colors.black, 0.3) ?? primary,
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawCircle(
      c,
      r * 0.72,
      Paint()
        ..color = rim.withOpacity(0.75 + shimmer * 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Center Embossed Emblem
    if (heartCore) {
      final hp = _heartPath(c, r * 0.42);
      canvas.drawPath(hp, Paint()..color = rim.withOpacity(0.92));
    } else {
      final star = Path();
      for (int i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        final rad = i.isEven ? r * 0.42 : r * 0.16;
        final pt = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
        if (i == 0) {
          star.moveTo(pt.dx, pt.dy);
        } else {
          star.lineTo(pt.dx, pt.dy);
        }
      }
      star.close();
      canvas.drawPath(star, Paint()..color = rim.withOpacity(0.95));
    }
  }

  @override
  bool shouldRepaint(covariant _WaxSealPainter old) =>
      old.shimmer != shimmer || old.primary != primary;
}

class _RibbonBowPainter extends CustomPainter {
  final Color ribbonLight;
  final Color ribbonDark;
  final double untieSpread;

  _RibbonBowPainter({
    required this.ribbonLight,
    required this.ribbonDark,
    required this.untieSpread,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.6);
    final dx = untieSpread * 0.65;

    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [ribbonLight, ribbonDark],
      ).createShader(Offset.zero & size);

    final leftLoop = Path()
      ..moveTo(c.dx - dx, c.dy)
      ..cubicTo(c.dx - 46 - dx, c.dy - 30, c.dx - 50 - dx, c.dy + 12,
          c.dx - 6 - dx, c.dy + 6)
      ..close();
    final rightLoop = Path()
      ..moveTo(c.dx + dx, c.dy)
      ..cubicTo(c.dx + 46 + dx, c.dy - 30, c.dx + 50 + dx, c.dy + 12,
          c.dx + 6 + dx, c.dy + 6)
      ..close();

    canvas.drawPath(leftLoop, fill);
    canvas.drawPath(rightLoop, fill);
    canvas.drawCircle(c, 9, Paint()..color = ribbonLight);
    canvas.drawCircle(
      c,
      9,
      Paint()
        ..color = ribbonDark.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _RibbonBowPainter old) =>
      old.untieSpread != untieSpread;
}

class _HoloWingPanelPainter extends CustomPainter {
  final bool isLeft;

  _HoloWingPanelPainter({required this.isLeft});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (isLeft) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, size.height * 0.5)
        ..lineTo(0, size.height)
        ..close();
    } else {
      path
        ..moveTo(size.width, 0)
        ..lineTo(0, size.height * 0.5)
        ..lineTo(size.width, size.height)
        ..close();
    }

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1E293B).withOpacity(0.92),
            const Color(0xFF0F172A).withOpacity(0.95),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF38BDF8).withOpacity(0.65)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _HoloWingPanelPainter old) =>
      old.isLeft != isLeft;
}

class _BotanicalPetalRingPainter extends CustomPainter {
  final double bloom;
  final double ambient;
  final Color outerColor;
  final Color innerColor;
  final Color coreColor;

  _BotanicalPetalRingPainter({
    required this.bloom,
    required this.ambient,
    required this.outerColor,
    required this.innerColor,
    required this.coreColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final phase = ambient * 2 * math.pi;

    // Outer 8-petal corolla opening radially
    for (int i = 0; i < 8; i++) {
      final angle = (i * math.pi / 4) + bloom * 0.55 + math.sin(phase) * 0.04;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final petalDist = 18.0 + bloom * 38.0;
      final petalPath = Path()
        ..moveTo(0, -petalDist * 0.35)
        ..cubicTo(22, -petalDist - 36, -22, -petalDist - 36, 0, -petalDist * 0.35);
      canvas.drawPath(
        petalPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [outerColor.withOpacity(0.9), Colors.white.withOpacity(0.92)],
          ).createShader(Rect.fromCenter(
              center: Offset(0, -petalDist - 14), width: 42, height: 48)),
      );
      canvas.restore();
    }

    // Inner 6-petal tier
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - bloom * 0.4;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      final petalDist = 10.0 + bloom * 22.0;
      final petalPath = Path()
        ..moveTo(0, -petalDist * 0.2)
        ..cubicTo(16, -petalDist - 24, -16, -petalDist - 24, 0, -petalDist * 0.2);
      canvas.drawPath(
        petalPath,
        Paint()..color = innerColor.withOpacity(0.95),
      );
      canvas.restore();
    }

    // Glowing Nectar Pearl Core
    canvas.drawCircle(
      c,
      20 + bloom * 6,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, coreColor, innerColor],
        ).createShader(Rect.fromCircle(center: c, radius: 26)),
    );
  }

  @override
  bool shouldRepaint(covariant _BotanicalPetalRingPainter old) =>
      old.bloom != bloom || old.ambient != ambient;
}

class _AstrolabeOrbPainter extends CustomPainter {
  final double ambient;
  final double split;
  final Color primary;
  final Color gold;

  _AstrolabeOrbPainter({
    required this.ambient,
    required this.split,
    required this.primary,
    required this.gold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final theta = ambient * 2 * math.pi;

    // Counter-rotating concentric celestial rings
    final outerR = 78.0 + split * 0.45;
    final midR = 54.0 + split * 0.25;
    canvas.drawCircle(
      c,
      outerR,
      Paint()
        ..color = primary.withOpacity(0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(
      c,
      midR,
      Paint()
        ..color = gold.withOpacity(0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Tilted Orbital Ellipses
    for (int r = 0; r < 2; r++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate((r == 0 ? theta : -theta) * 0.5 + r * 1.1);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: outerR * 1.9, height: 68),
        Paint()
          ..color = (r == 0 ? primary : gold).withOpacity(0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      canvas.restore();
    }

    // Rotating Orbit Nodes
    for (int i = 0; i < 6; i++) {
      final a = theta + i * (math.pi / 3);
      final pt = Offset(c.dx + math.cos(a) * outerR, c.dy + math.sin(a) * outerR);
      canvas.drawCircle(pt, 3.6, Paint()..color = gold);
    }

    // Glowing Core Star
    canvas.drawCircle(
      c,
      26,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, gold.withOpacity(0.85), primary.withOpacity(0.1)],
        ).createShader(Rect.fromCircle(center: c, radius: 28)),
    );
  }

  @override
  bool shouldRepaint(covariant _AstrolabeOrbPainter old) =>
      old.ambient != ambient || old.split != split;
}

class _StreamerArcPainter extends CustomPainter {
  final double progress;

  _StreamerArcPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const colors = [
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
      Color(0xFF38BDF8),
      Color(0xFF10B981),
    ];
    final origin = Offset(size.width / 2, size.height * 0.58);
    for (int i = 0; i < 6; i++) {
      final side = i.isEven ? -1.0 : 1.0;
      final spread = (28.0 + (i ~/ 2) * 32.0) * progress * side;
      final endY = origin.dy - (95.0 + (i % 3) * 28.0) * progress;
      final p = Path()
        ..moveTo(origin.dx, origin.dy)
        ..quadraticBezierTo(
          origin.dx + spread * 0.45,
          origin.dy - 95 * progress,
          origin.dx + spread,
          endY,
        );
      canvas.drawPath(
        p,
        Paint()
          ..color = colors[i % colors.length].withOpacity((1.0 - progress * 0.6).clamp(0.0, 1.0))
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StreamerArcPainter old) =>
      old.progress != progress;
}

class _FacetedGemPainter extends CustomPainter {
  final double ambient;
  final double split;

  _FacetedGemPainter({required this.ambient, required this.split});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final shift = (ambient - 0.5) * 24;
    final top = Offset(c.dx, c.dy - 74 - split * 0.35);
    final left = Offset(c.dx - 66 - split * 0.3, c.dy - 14);
    final right = Offset(c.dx + 66 + split * 0.3, c.dy - 14);
    final bottom = Offset(c.dx, c.dy + 78 + split * 0.25);
    final crownL = Offset(c.dx - 32, c.dy - 14);
    final crownR = Offset(c.dx + 32, c.dy - 14);

    void drawFacet(List<Offset> pts, List<Color> cols) {
      final path = Path()..addPolygon(pts, true);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment(-1 + (shift / 40), -1),
            end: const Alignment(1, 1),
            colors: cols,
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withOpacity(0.55)
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke,
      );
    }

    drawFacet([left, crownL, top],
        const [Color(0xFF67E8F9), Color(0xFF06B6D4)]);
    drawFacet([top, crownL, crownR],
        const [Color(0xFFFFFFFF), Color(0xFFA5F3FC)]);
    drawFacet([top, crownR, right],
        const [Color(0xFFC084FC), Color(0xFF7E22CE)]);
    drawFacet([left, crownL, bottom],
        const [Color(0xFF0EA5E9), Color(0xFF4F46E5)]);
    drawFacet([crownL, crownR, bottom],
        const [Color(0xFF38BDF8), Color(0xFFA855F7)]);
    drawFacet([crownR, right, bottom],
        const [Color(0xFFEC4899), Color(0xFF7E22CE)]);
  }

  @override
  bool shouldRepaint(covariant _FacetedGemPainter old) =>
      old.ambient != ambient || old.split != split;
}

class _WingedHeartArrowPainter extends CustomPainter {
  final double wingAngle;
  final double arrowTravel;

  _WingedHeartArrowPainter({
    required this.wingAngle,
    required this.arrowTravel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);

    // Feathered Left & Right Wings
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx + side * 28, c.dy);
      canvas.rotate(side * wingAngle);
      for (int f = 0; f < 3; f++) {
        final wing = Path()
          ..moveTo(0, f * 8.0 - 8)
          ..quadraticBezierTo(side * (66 - f * 12), -34 + f * 12,
              side * (84 - f * 16), -8 + f * 14)
          ..quadraticBezierTo(side * 34, 8 + f * 6, 0, f * 8.0 + 4)
          ..close();
        canvas.drawPath(
          wing,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.white.withOpacity(0.95),
                const Color(0xFFFBCFE8).withOpacity(0.85),
              ],
            ).createShader(wing.getBounds()),
        );
      }
      canvas.restore();
    }

    // Center Gloss Heart Medallion
    final heart = _heartPath(c, 36);
    canvas.drawPath(
      heart,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF80B5), Color(0xFFE11D48)],
        ).createShader(heart.getBounds()),
    );

    // Sleek Golden Arrow Gliding Diagonally
    final offset = -48.0 + arrowTravel * 100.0;
    canvas.save();
    canvas.translate(c.dx + offset, c.dy - offset * 0.45);
    canvas.rotate(-0.42);
    canvas.drawLine(
      const Offset(-54, 0),
      const Offset(48, 0),
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    final tip = Path()
      ..moveTo(56, 0)
      ..lineTo(42, -7)
      ..lineTo(45, 0)
      ..lineTo(42, 7)
      ..close();
    canvas.drawPath(tip, Paint()..color = const Color(0xFFF59E0B));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WingedHeartArrowPainter old) =>
      old.wingAngle != wingAngle || old.arrowTravel != arrowTravel;
}

class _FairyStringPainter extends CustomPainter {
  final double ambient;

  _FairyStringPainter({required this.ambient});

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Path()
      ..moveTo(0, 12)
      ..quadraticBezierTo(size.width / 2, size.height * 0.72, size.width, 12);
    canvas.drawPath(
      wire,
      Paint()
        ..color = const Color(0xFFD97706).withOpacity(0.85)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );

    for (int i = 1; i <= 5; i++) {
      final t = i / 6.0;
      final x = size.width * t;
      final y = (1 - t) * (1 - t) * 12 +
          2 * (1 - t) * t * (size.height * 0.72) +
          t * t * 12;
      final glow = 0.55 + 0.45 * math.sin(ambient * 2 * math.pi + i * 1.3);
      canvas.drawCircle(
        Offset(x, y + 4),
        10,
        Paint()..color = const Color(0xFFFBBF24).withOpacity(0.32 * glow),
      );
      canvas.drawCircle(
        Offset(x, y + 4),
        4.2,
        Paint()..color = Color.lerp(const Color(0xFFF59E0B), Colors.white, glow)!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FairyStringPainter old) =>
      old.ambient != ambient;
}

class _HeartLobePainter extends CustomPainter {
  final Color primary;
  final Color deep;
  final double pulse;

  _HeartLobePainter({
    required this.primary,
    required this.deep,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final path = _heartPath(c, size.width * 0.39);
    canvas.drawCircle(
      c,
      size.width * 0.44,
      Paint()..color = primary.withOpacity(0.24),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.38),
          colors: [
            const Color(0xFFFFB6D2),
            primary,
            deep,
          ],
        ).createShader(path.getBounds()),
    );
    // Specular Glass Highlight
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx - size.width * 0.14, c.dy - size.height * 0.16),
        width: 24,
        height: 12,
      ),
      Paint()..color = Colors.white.withOpacity(0.36 + pulse * 0.14),
    );
  }

  @override
  bool shouldRepaint(covariant _HeartLobePainter old) => old.pulse != pulse;
}

class _VelvetDrapePainter extends CustomPainter {
  final double partProgress;

  _VelvetDrapePainter({required this.partProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final openRatio = (1.0 - partProgress * 0.78).clamp(0.22, 1.0);
    final drapeW = (size.width / 2) * openRatio;

    // Warm Spotlight Beams behind parted curtains
    if (partProgress > 0.05) {
      final beam = Path()
        ..moveTo(size.width * 0.5, 0)
        ..lineTo(size.width * 0.18, size.height)
        ..lineTo(size.width * 0.82, size.height)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFDE68A).withOpacity(0.38 * partProgress),
              Colors.transparent,
            ],
          ).createShader(Offset.zero & size),
      );
    }

    for (final isLeft in [true, false]) {
      final startX = isLeft ? 0.0 : size.width - drapeW;
      const pleats = 4;
      final pleatW = drapeW / pleats;
      for (int p = 0; p < pleats; p++) {
        final px = startX + p * pleatW;
        final rect = Rect.fromLTWH(px, 0, pleatW + 1, size.height);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              colors: [
                Color(0xFF7F1D1D),
                Color(0xFFDC2626),
                Color(0xFF991B1B),
              ],
            ).createShader(rect),
        );
      }
      // Gold Rope Border
      final borderX = isLeft ? drapeW : startX;
      canvas.drawLine(
        Offset(borderX, 0),
        Offset(borderX, size.height),
        Paint()
          ..color = const Color(0xFFFDE68A)
          ..strokeWidth = 2.4,
      );
    }

    // Valance Top Bar
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 16),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFFDE68A), Color(0xFFD97706)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, 16)),
    );
  }

  @override
  bool shouldRepaint(covariant _VelvetDrapePainter old) =>
      old.partProgress != partProgress;
}

class _ArtisanCakePainter extends CustomPainter {
  final double ambient;
  final double blowOut;

  _ArtisanCakePainter({required this.ambient, required this.blowOut});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final flicker = math.sin(ambient * 8 * math.pi);

    // Bottom Tier
    final baseRect =
        RRect.fromRectAndRadius(Rect.fromLTWH(cx - 86, 114, 172, 58), const Radius.circular(16));
    canvas.drawRRect(
      baseRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF472B6), Color(0xFFDB2777)],
        ).createShader(baseRect.outerRect),
    );

    // Top Tier
    final topRect =
        RRect.fromRectAndRadius(Rect.fromLTWH(cx - 62, 74, 124, 42), const Radius.circular(14));
    canvas.drawRRect(
      topRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFEF3C7), Color(0xFFFBCFE8)],
        ).createShader(topRect.outerRect),
    );

    // Scalloped Drip Frosting Trim
    for (int i = -2; i <= 2; i++) {
      canvas.drawCircle(
        Offset(cx + i * 24.0, 114),
        9,
        Paint()..color = const Color(0xFFFFF1F2),
      );
    }

    // 3 Candles + Live Flickering Teardrop Flames
    for (int i = -1; i <= 1; i++) {
      final canX = cx + i * 28.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(canX - 4.5, 44, 9, 30), const Radius.circular(4)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFDE68A), Color(0xFFF472B6)],
          ).createShader(Rect.fromLTWH(canX - 4.5, 44, 9, 30)),
      );

      final flameOpacity = (1.0 - blowOut * 1.5).clamp(0.0, 1.0);
      if (flameOpacity > 0.02) {
        final fy = 36.0 - blowOut * 14.0 + flicker * 1.8;
        final flame = Path()
          ..moveTo(canX, fy - 14)
          ..quadraticBezierTo(canX + 7, fy - 2, canX, fy + 4)
          ..quadraticBezierTo(canX - 7, fy - 2, canX, fy - 14);
        canvas.drawCircle(
          Offset(canX, fy - 4),
          12,
          Paint()
            ..color = const Color(0xFFFBBF24).withOpacity(0.4 * flameOpacity),
        );
        canvas.drawPath(
          flame,
          Paint()
            ..color = const Color(0xFFFEF08A).withOpacity(flameOpacity),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArtisanCakePainter old) =>
      old.ambient != ambient || old.blowOut != blowOut;
}

class _RoseBouquetPainter extends CustomPainter {
  final double bloom;
  final double ambient;

  _RoseBouquetPainter({required this.bloom, required this.ambient});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 6;

    // Emerald Satin Leaves Behind
    for (int i = 0; i < 6; i++) {
      final a = -math.pi * 0.8 + i * 0.32 + (i.isEven ? bloom * 0.2 : -bloom * 0.2);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(a);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -56), width: 28, height: 52),
        Paint()..color = const Color(0xFF059669).withOpacity(0.88),
      );
      canvas.restore();
    }

    // Wrap Cone Collar
    final cone = Path()
      ..moveTo(cx - 48, cy - 4)
      ..lineTo(cx + 48, cy - 4)
      ..lineTo(cx, cy + 78)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFDF2F8), Color(0xFFFBCFE8)],
        ).createShader(cone.getBounds()),
    );

    // 3 Sculpted Spiral Rose Blooms Fanning Outward
    final positions = [
      Offset(cx - 28 - bloom * 26, cy - 18 - bloom * 18),
      Offset(cx + 28 + bloom * 26, cy - 18 - bloom * 18),
      Offset(cx, cy - 32 - bloom * 24),
    ];
    for (final pos in positions) {
      canvas.drawCircle(pos, 26, Paint()..color = const Color(0xFFE11D48));
      canvas.drawCircle(pos, 18, Paint()..color = const Color(0xFFF43F5E));
      canvas.drawCircle(pos, 10, Paint()..color = const Color(0xFFFFB6D2));
    }
  }

  @override
  bool shouldRepaint(covariant _RoseBouquetPainter old) =>
      old.bloom != bloom || old.ambient != ambient;
}

class _HeliumBalloonsPainter extends CustomPainter {
  final double ambient;
  final double lift;

  _HeliumBalloonsPainter({required this.ambient, required this.lift});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 8;
    final breath = ambient * 2 * math.pi;

    const specs = [
      (-54.0, -14.0, 26.0, Color(0xFFEC4899), Color(0xFFFCE7F3)),
      (54.0, -10.0, 25.0, Color(0xFF3B82F6), Color(0xFFDBEAFE)),
      (0.0, -34.0, 30.0, Color(0xFFF59E0B), Color(0xFFFEF3C7)),
    ];

    for (final s in specs) {
      final swayX = math.sin(breath + s.$1 * 0.04) * 5.0;
      final floatY = math.cos(breath + s.$2 * 0.05) * 6.0;
      final bCenter = Offset(
        cx + s.$1 + swayX + (s.$1 < 0 ? -lift * 30 : lift * 30),
        cy + s.$2 + floatY - lift * 120,
      );

      // Ribbon Thread
      final ribbon = Path()
        ..moveTo(bCenter.dx, bCenter.dy + s.$3 * 1.15)
        ..quadraticBezierTo(bCenter.dx + swayX, bCenter.dy + s.$3 * 2.1,
            cx, cy + 72 - lift * 60);
      canvas.drawPath(
        ribbon,
        Paint()
          ..color = Colors.white.withOpacity(0.55)
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
      );

      // Translucent Glossy Metallic Balloon Body
      final rect = Rect.fromCenter(
        center: bCenter,
        width: s.$3 * 2,
        height: s.$3 * 2.35,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [Colors.white, s.$5, s.$4],
          ).createShader(rect),
      );
      // Gloss Sheen Crescent
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(bCenter.dx - s.$3 * 0.34, bCenter.dy - s.$3 * 0.42),
          width: s.$3 * 0.42,
          height: s.$3 * 0.72,
        ),
        Paint()..color = Colors.white.withOpacity(0.45),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeliumBalloonsPainter old) =>
      old.ambient != ambient || old.lift != lift;
}

Path _heartPath(Offset center, double radius) {
  final w = radius * 2.0;
  final h = radius * 1.9;
  final topY = center.dy - h * 0.42;
  return Path()
    ..moveTo(center.dx, center.dy + h * 0.5)
    ..cubicTo(
      center.dx - w * 0.58,
      center.dy + h * 0.14,
      center.dx - w * 0.52,
      topY,
      center.dx,
      center.dy - h * 0.12,
    )
    ..cubicTo(
      center.dx + w * 0.52,
      topY,
      center.dx + w * 0.58,
      center.dy + h * 0.14,
      center.dx,
      center.dy + h * 0.5,
    )
    ..close();
}
