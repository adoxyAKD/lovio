enum PageElementType {
  text,
  photo,
  sticker,
  decorative;

  String get name => toString().split('.').last;
}

enum PhotoShape {
  rectangle,
  circle,
  roundedRectangle,
  oval,
  heart,
  star,
  hexagon,
  diamond,
  arch,
  polaroidFrame,
  tornPaperFrame,
  organicBlob,
  stampFrame,
  ornateFrame,
  vintageFrame,
  scallopedFrame,
  cloud;

  String get label {
    switch (this) {
      case PhotoShape.rectangle:
        return 'Square / Rect';
      case PhotoShape.circle:
        return 'Circular';
      case PhotoShape.roundedRectangle:
        return 'Rounded';
      case PhotoShape.oval:
        return 'Oval Frame';
      case PhotoShape.heart:
        return 'Heart';
      case PhotoShape.star:
        return 'Star Frame';
      case PhotoShape.hexagon:
        return 'Hexagon';
      case PhotoShape.diamond:
        return 'Diamond';
      case PhotoShape.arch:
        return 'Romantic Arch';
      case PhotoShape.polaroidFrame:
        return 'Polaroid';
      case PhotoShape.tornPaperFrame:
        return 'Torn Paper Frame';
      case PhotoShape.organicBlob:
        return 'Organic / Blob';
      case PhotoShape.stampFrame:
        return 'Post Stamp';
      case PhotoShape.ornateFrame:
        return 'Ornate Frame';
      case PhotoShape.vintageFrame:
        return 'Vintage Frame';
      case PhotoShape.scallopedFrame:
        return 'Scalloped';
      case PhotoShape.cloud:
        return 'Cloud Frame';
    }
  }

  String get name => toString().split('.').last;
}

enum StickerAnimationEffect {
  none,
  floating,
  bouncing,
  rotating,
  sparkling,
  heartbeat;

  String get label {
    switch (this) {
      case StickerAnimationEffect.none:
        return 'Static';
      case StickerAnimationEffect.floating:
        return 'Floating ☁️';
      case StickerAnimationEffect.bouncing:
        return 'Bouncing 🎈';
      case StickerAnimationEffect.rotating:
        return 'Rotating 💫';
      case StickerAnimationEffect.sparkling:
        return 'Sparkling ✨';
      case StickerAnimationEffect.heartbeat:
        return 'Heartbeat 💓';
    }
  }

  String get name => toString().split('.').last;
}

enum BackgroundAnimationEffect {
  none,
  floatingPetals,
  starryNight,
  pulsatingHearts,
  glowingParticles,
  softGlow,
  auroraWaves,
  floatingBubbles,
  confettiCelebration,
  rosePetalDrift,
  snowfallRomance,
  firefliesMagic,
  bokehShimmer;

  String get label {
    switch (this) {
      case BackgroundAnimationEffect.none:
        return 'Static';
      case BackgroundAnimationEffect.floatingPetals:
        return 'Falling Petals 🌸';
      case BackgroundAnimationEffect.starryNight:
        return 'Starry Night ✨';
      case BackgroundAnimationEffect.pulsatingHearts:
        return 'Floating Hearts 💕';
      case BackgroundAnimationEffect.glowingParticles:
        return 'Golden Sparkles 🌟';
      case BackgroundAnimationEffect.softGlow:
        return 'Soft Warm Glow 💡';
      case BackgroundAnimationEffect.auroraWaves:
        return 'Aurora Waves 🌊';
      case BackgroundAnimationEffect.floatingBubbles:
        return 'Pastel Bubbles 🫧';
      case BackgroundAnimationEffect.confettiCelebration:
        return 'Celebration Confetti 🎉';
      case BackgroundAnimationEffect.rosePetalDrift:
        return 'Red Rose Drift 🌹';
      case BackgroundAnimationEffect.snowfallRomance:
        return 'Soft Snowfall ❄️';
      case BackgroundAnimationEffect.firefliesMagic:
        return 'Magical Fireflies 💫';
      case BackgroundAnimationEffect.bokehShimmer:
        return 'Dreamy Bokeh 🔮';
    }
  }

  String get name => toString().split('.').last;
}

enum PageBackgroundType {
  solid,
  gradient,
  animated;

  String get name => toString().split('.').last;
}

/// Multiple Immersive Opening Styles for Surprise Envelopes, Gift Boxes & Interactive Reveals
enum OpeningRevealStyle {
  classicEnvelope,
  romanticPinkEnvelope,
  luxuryGiftBox,
  floralSurprise,
  elegantLetter,
  minimalCard,
  midnightStarlight,
  confettiCelebration,
  secretHeartLock,
  crystalGemMagic,
  cupidArrow,
  polaroidMemoryString,
  floatingHeartReveal,
  velvetCurtainReveal,
  silkRibbonWrap,
  magicalSparklePortal,
  birthdayCakeReveal,
  flowerBouquetBloom,
  floatingBalloons;

  String get id => name;

  String get label {
    switch (this) {
      case OpeningRevealStyle.classicEnvelope:
        return 'Classic Wax-Seal Envelope';
      case OpeningRevealStyle.romanticPinkEnvelope:
        return 'Romantic Pink Envelope';
      case OpeningRevealStyle.luxuryGiftBox:
        return 'Luxury Golden Gift Box';
      case OpeningRevealStyle.floralSurprise:
        return 'Enchanted Blossom Bloom';
      case OpeningRevealStyle.elegantLetter:
        return 'Antique Royal Scroll';
      case OpeningRevealStyle.minimalCard:
        return 'Modern Origami Unfold';
      case OpeningRevealStyle.midnightStarlight:
        return 'Midnight Constellation';
      case OpeningRevealStyle.confettiCelebration:
        return 'Celebration Confetti Blast';
      case OpeningRevealStyle.secretHeartLock:
        return 'Secret Heart Key & Lock';
      case OpeningRevealStyle.crystalGemMagic:
        return 'Crystal Prism Gemstone';
      case OpeningRevealStyle.cupidArrow:
        return "Cupid's Love Arrow";
      case OpeningRevealStyle.polaroidMemoryString:
        return 'Fairy-Lit Memory Garland';
      case OpeningRevealStyle.floatingHeartReveal:
        return 'Floating Heart Reveal';
      case OpeningRevealStyle.velvetCurtainReveal:
        return 'Cinematic Curtain Reveal';
      case OpeningRevealStyle.silkRibbonWrap:
        return 'Premium Gift Wrapping';
      case OpeningRevealStyle.magicalSparklePortal:
        return 'Magical Sparkle Reveal';
      case OpeningRevealStyle.birthdayCakeReveal:
        return 'Birthday Cake & Candles';
      case OpeningRevealStyle.flowerBouquetBloom:
        return 'Blooming Flower Bouquet';
      case OpeningRevealStyle.floatingBalloons:
        return 'Floating Party Balloons';
    }
  }

  String get emoji {
    switch (this) {
      case OpeningRevealStyle.classicEnvelope:
        return '✉️';
      case OpeningRevealStyle.romanticPinkEnvelope:
        return '💌';
      case OpeningRevealStyle.luxuryGiftBox:
        return '🎁';
      case OpeningRevealStyle.floralSurprise:
        return '🌸';
      case OpeningRevealStyle.elegantLetter:
        return '📜';
      case OpeningRevealStyle.minimalCard:
        return '✨';
      case OpeningRevealStyle.midnightStarlight:
        return '🌌';
      case OpeningRevealStyle.confettiCelebration:
        return '🎉';
      case OpeningRevealStyle.secretHeartLock:
        return '🔐';
      case OpeningRevealStyle.crystalGemMagic:
        return '💎';
      case OpeningRevealStyle.cupidArrow:
        return '🏹';
      case OpeningRevealStyle.polaroidMemoryString:
        return '📷';
      case OpeningRevealStyle.floatingHeartReveal:
        return '💖';
      case OpeningRevealStyle.velvetCurtainReveal:
        return '🎭';
      case OpeningRevealStyle.silkRibbonWrap:
        return '🎀';
      case OpeningRevealStyle.magicalSparklePortal:
        return '🪄';
      case OpeningRevealStyle.birthdayCakeReveal:
        return '🎂';
      case OpeningRevealStyle.flowerBouquetBloom:
        return '💐';
      case OpeningRevealStyle.floatingBalloons:
        return '🎈';
    }
  }

  String get description {
    switch (this) {
      case OpeningRevealStyle.classicEnvelope:
        return 'Timeless vintage envelope with wax seal cracking';
      case OpeningRevealStyle.romanticPinkEnvelope:
        return 'Blushing pink envelope with ribbon & glowing hearts';
      case OpeningRevealStyle.luxuryGiftBox:
        return 'Golden ribboned luxury gift box with lid reveal';
      case OpeningRevealStyle.floralSurprise:
        return 'Blooming floral petals & soft spring aesthetics';
      case OpeningRevealStyle.elegantLetter:
        return 'Parchment scroll unrolling with handwritten charm';
      case OpeningRevealStyle.minimalCard:
        return 'Modern clean folding card with sleek 3D unfold';
      case OpeningRevealStyle.midnightStarlight:
        return 'Constellation connect with shooting stardust explosion';
      case OpeningRevealStyle.confettiCelebration:
        return 'Party popper explosion with ribbons & colorful confetti';
      case OpeningRevealStyle.secretHeartLock:
        return 'Gilded heart lock turning with magical key & glowing doors';
      case OpeningRevealStyle.crystalGemMagic:
        return 'Sparkling diamond prism refracting rainbow light rays';
      case OpeningRevealStyle.cupidArrow:
        return 'Golden arrow flying with spark trail striking heart target';
      case OpeningRevealStyle.polaroidMemoryString:
        return 'Glowing fairy-light string with memories parting open';
      case OpeningRevealStyle.floatingHeartReveal:
        return 'Luminous beating heart bloom parting to reveal your message';
      case OpeningRevealStyle.velvetCurtainReveal:
        return 'Grand crimson theatre curtains opening under golden spotlight';
      case OpeningRevealStyle.silkRibbonWrap:
        return 'Satin gift wrapping untying cleanly to unveil your card';
      case OpeningRevealStyle.magicalSparklePortal:
        return 'Swirling stardust halo expanding into a glowing card portal';
      case OpeningRevealStyle.birthdayCakeReveal:
        return 'Glowing birthday cake with flickering candles & wish confetti';
      case OpeningRevealStyle.flowerBouquetBloom:
        return 'Lush multi-petal rose bouquet opening in warm golden light';
      case OpeningRevealStyle.floatingBalloons:
        return 'Joyful floating balloon cluster rising open with festive confetti';
    }
  }

  String get name => toString().split('.').last;
}

/// Occasion context used to suggest fitting animations, button copy, and starter intro lines
/// without overriding the sender's chosen style.
enum CardOccasion {
  love,
  birthday,
  anniversary,
  special,
  celebration;

  String get id => name;

  String get label {
    switch (this) {
      case CardOccasion.love:
        return 'Love & Romance';
      case CardOccasion.birthday:
        return 'Birthday';
      case CardOccasion.anniversary:
        return 'Anniversary';
      case CardOccasion.special:
        return 'Special Moment';
      case CardOccasion.celebration:
        return 'Celebration';
    }
  }

  String get emoji {
    switch (this) {
      case CardOccasion.love:
        return '❤️';
      case CardOccasion.birthday:
        return '🎂';
      case CardOccasion.anniversary:
        return '💍';
      case CardOccasion.special:
        return '✨';
      case CardOccasion.celebration:
        return '🥳';
    }
  }

  String get defaultIntroText {
    switch (this) {
      case CardOccasion.love:
        return 'Close your eyes for a second… I made this straight from my heart for you.';
      case CardOccasion.birthday:
        return 'Make a wish! A little birthday surprise is waiting inside just for you.';
      case CardOccasion.anniversary:
        return 'For every moment we have shared together — tap below to open our memory.';
      case CardOccasion.special:
        return 'Something thoughtful and unforgettable is waiting inside for you.';
      case CardOccasion.celebration:
        return 'Let’s celebrate together! Tap to unwrap your special surprise.';
    }
  }

  String get defaultRevealButtonText {
    switch (this) {
      case CardOccasion.love:
        return 'Open My Heart Note';
      case CardOccasion.birthday:
        return 'Reveal Birthday Surprise';
      case CardOccasion.anniversary:
        return 'Open Our Memory';
      case CardOccasion.special:
        return 'Open Your Surprise';
      case CardOccasion.celebration:
        return 'Unwrap Celebration';
    }
  }

  List<OpeningRevealStyle> get suggestedStyles {
    switch (this) {
      case CardOccasion.love:
        return const [
          OpeningRevealStyle.romanticPinkEnvelope,
          OpeningRevealStyle.floatingHeartReveal,
          OpeningRevealStyle.cupidArrow,
          OpeningRevealStyle.secretHeartLock,
        ];
      case CardOccasion.birthday:
        return const [
          OpeningRevealStyle.birthdayCakeReveal,
          OpeningRevealStyle.floatingBalloons,
          OpeningRevealStyle.luxuryGiftBox,
          OpeningRevealStyle.confettiCelebration,
        ];
      case CardOccasion.anniversary:
        return const [
          OpeningRevealStyle.luxuryGiftBox,
          OpeningRevealStyle.flowerBouquetBloom,
          OpeningRevealStyle.polaroidMemoryString,
          OpeningRevealStyle.classicEnvelope,
        ];
      case CardOccasion.special:
        return const [
          OpeningRevealStyle.magicalSparklePortal,
          OpeningRevealStyle.velvetCurtainReveal,
          OpeningRevealStyle.crystalGemMagic,
          OpeningRevealStyle.floralSurprise,
        ];
      case CardOccasion.celebration:
        return const [
          OpeningRevealStyle.confettiCelebration,
          OpeningRevealStyle.velvetCurtainReveal,
          OpeningRevealStyle.silkRibbonWrap,
          OpeningRevealStyle.midnightStarlight,
        ];
    }
  }
}

class PageBackgroundConfig {
  final PageBackgroundType type;
  final int solidColor;
  final List<int> gradientColors;
  final BackgroundAnimationEffect animationEffect;

  // Advanced Background Customization (Image, Opacity, Portrait Blur, Crop/Zoom/Pan)
  final String? imagePath;
  final double imageOpacity;
  final double blurSigma;
  final double imageScale;
  final double imageOffsetX; // Normalized [-1.0, 1.0]
  final double imageOffsetY; // Normalized [-1.0, 1.0]
  final String imageFit; // 'cover' or 'contain'

  // Modern Ambient Lighting, Motion & Surface Finish
  final double ambientGlowIntensity; // 0.0..1.0
  final int? ambientGlowColor;
  final String backgroundOverlayStyle; // 'none' | 'softSilk' | 'romanticAura' | 'starlightHalo' | 'goldenRim' | 'frostedVignette'
  final double animationSpeed; // 0.5..2.0

  const PageBackgroundConfig({
    this.type = PageBackgroundType.gradient,
    this.solidColor = 0xFFFFF9F5,
    this.gradientColors = const [0xFFF6B8C8, 0xFFEC8FA8],
    this.animationEffect = BackgroundAnimationEffect.floatingPetals,
    this.imagePath,
    this.imageOpacity = 1.0,
    this.blurSigma = 0.0,
    this.imageScale = 1.0,
    this.imageOffsetX = 0.0,
    this.imageOffsetY = 0.0,
    this.imageFit = 'cover',
    this.ambientGlowIntensity = 0.45,
    this.ambientGlowColor,
    this.backgroundOverlayStyle = 'softSilk',
    this.animationSpeed = 1.0,
  });

  bool get hasBackgroundImage => imagePath != null && imagePath!.isNotEmpty;

  PageBackgroundConfig copyWith({
    PageBackgroundType? type,
    int? solidColor,
    List<int>? gradientColors,
    BackgroundAnimationEffect? animationEffect,
    String? imagePath,
    bool clearImagePath = false,
    double? imageOpacity,
    double? blurSigma,
    double? imageScale,
    double? imageOffsetX,
    double? imageOffsetY,
    String? imageFit,
    double? ambientGlowIntensity,
    int? ambientGlowColor,
    bool clearAmbientGlowColor = false,
    String? backgroundOverlayStyle,
    double? animationSpeed,
  }) {
    return PageBackgroundConfig(
      type: type ?? this.type,
      solidColor: solidColor ?? this.solidColor,
      gradientColors: gradientColors ?? this.gradientColors,
      animationEffect: animationEffect ?? this.animationEffect,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      imageOpacity: imageOpacity ?? this.imageOpacity,
      blurSigma: blurSigma ?? this.blurSigma,
      imageScale: imageScale ?? this.imageScale,
      imageOffsetX: imageOffsetX ?? this.imageOffsetX,
      imageOffsetY: imageOffsetY ?? this.imageOffsetY,
      imageFit: imageFit ?? this.imageFit,
      ambientGlowIntensity: ambientGlowIntensity ?? this.ambientGlowIntensity,
      ambientGlowColor: clearAmbientGlowColor
          ? null
          : (ambientGlowColor ?? this.ambientGlowColor),
      backgroundOverlayStyle:
          backgroundOverlayStyle ?? this.backgroundOverlayStyle,
      animationSpeed: animationSpeed ?? this.animationSpeed,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.toString().split('.').last,
        'solidColor': solidColor,
        'gradientColors': gradientColors,
        'animationEffect': animationEffect.toString().split('.').last,
        if (imagePath != null) 'imagePath': imagePath,
        'imageOpacity': imageOpacity,
        'blurSigma': blurSigma,
        'imageScale': imageScale,
        'imageOffsetX': imageOffsetX,
        'imageOffsetY': imageOffsetY,
        'imageFit': imageFit,
        'ambientGlowIntensity': ambientGlowIntensity,
        if (ambientGlowColor != null) 'ambientGlowColor': ambientGlowColor,
        'backgroundOverlayStyle': backgroundOverlayStyle,
        'animationSpeed': animationSpeed,
      };

  factory PageBackgroundConfig.fromJson(Map<String, dynamic> json) {
    return PageBackgroundConfig(
      type: PageBackgroundType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => PageBackgroundType.gradient,
      ),
      solidColor: json['solidColor'] as int? ?? 0xFFFFF9F5,
      gradientColors: (json['gradientColors'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList() ??
          const [0xFFF6B8C8, 0xFFEC8FA8],
      animationEffect: BackgroundAnimationEffect.values.firstWhere(
        (e) => e.toString().split('.').last == json['animationEffect'],
        orElse: () => BackgroundAnimationEffect.none,
      ),
      imagePath: json['imagePath'] as String?,
      imageOpacity: (json['imageOpacity'] as num?)?.toDouble() ?? 1.0,
      blurSigma: (json['blurSigma'] as num?)?.toDouble() ?? 0.0,
      imageScale: (json['imageScale'] as num?)?.toDouble() ?? 1.0,
      imageOffsetX: (json['imageOffsetX'] as num?)?.toDouble() ?? 0.0,
      imageOffsetY: (json['imageOffsetY'] as num?)?.toDouble() ?? 0.0,
      imageFit: json['imageFit'] as String? ?? 'cover',
      ambientGlowIntensity:
          (json['ambientGlowIntensity'] as num?)?.toDouble() ?? 0.45,
      ambientGlowColor: json['ambientGlowColor'] as int?,
      backgroundOverlayStyle:
          json['backgroundOverlayStyle'] as String? ?? 'softSilk',
      animationSpeed:
          ((json['animationSpeed'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 2.0),
    );
  }
}

class PageElementModel {
  final String id;
  final PageElementType type;
  final double x; // Horizontal offset relative to 360 width canvas
  final double y; // Vertical offset relative to 560 height canvas
  final double scale;
  final double rotation; // Radians
  final int zIndex;

  // Text Properties
  final String? text;
  final String? fontFamily;
  final double? fontSize;
  final int? textColor;
  final String? textAlign;
  final bool isBold;
  final bool isItalic;
  final double letterSpacing;
  final double? lineHeight;
  final int? textBackgroundColor;
  final double textOpacity;

  // Photo Properties
  final String? imagePath;
  final PhotoShape photoShape;
  final double borderWidth;
  final int borderColor;
  final double width;
  final double height;
  final double imageScale; // 1.0..2.5 crop zoom
  final double imageOffsetX; // -1.0..1.0 focal pan X
  final double imageOffsetY; // -1.0..1.0 focal pan Y
  final String imageFit; // 'cover' | 'contain'

  // Sticker Properties
  final String? stickerSymbol;
  final StickerAnimationEffect stickerAnimation;

  // Decorative Elements
  final String? decorativeType;

  // Element Content Entrance, Continuous Motion & Glow Aura
  final String entranceAnimation; // 'none' | 'fadeSlideUp' | 'softZoom' | 'cinematicReveal' | 'floatGentle'
  final String motionEffect; // 'none' | 'float' | 'pulse' | 'shimmerGlow' | 'sway'
  final double glowIntensity; // 0.0..1.0

  const PageElementModel({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.zIndex = 0,
    this.text,
    this.fontFamily = 'Playfair Display',
    this.fontSize = 18.0,
    this.textColor = 0xFF49383B,
    this.textAlign = 'center',
    this.isBold = false,
    this.isItalic = false,
    this.letterSpacing = 0.5,
    this.lineHeight = 1.45,
    this.textBackgroundColor,
    this.textOpacity = 1.0,
    this.imagePath,
    this.photoShape = PhotoShape.roundedRectangle,
    this.borderWidth = 3.0,
    this.borderColor = 0xFFFFFFFF,
    this.width = 160.0,
    this.height = 160.0,
    this.imageScale = 1.0,
    this.imageOffsetX = 0.0,
    this.imageOffsetY = 0.0,
    this.imageFit = 'cover',
    this.stickerSymbol,
    this.stickerAnimation = StickerAnimationEffect.none,
    this.decorativeType,
    this.entranceAnimation = 'fadeSlideUp',
    this.motionEffect = 'none',
    this.glowIntensity = 0.0,
  });

  PageElementModel copyWith({
    String? id,
    PageElementType? type,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    int? zIndex,
    String? text,
    String? fontFamily,
    double? fontSize,
    int? textColor,
    String? textAlign,
    bool? isBold,
    bool? isItalic,
    double? letterSpacing,
    double? lineHeight,
    int? textBackgroundColor,
    double? textOpacity,
    String? imagePath,
    PhotoShape? photoShape,
    double? borderWidth,
    int? borderColor,
    double? width,
    double? height,
    double? imageScale,
    double? imageOffsetX,
    double? imageOffsetY,
    String? imageFit,
    String? stickerSymbol,
    StickerAnimationEffect? stickerAnimation,
    String? decorativeType,
    String? entranceAnimation,
    String? motionEffect,
    double? glowIntensity,
  }) {
    return PageElementModel(
      id: id ?? this.id,
      type: type ?? this.type,
      x: x ?? this.x,
      y: y ?? this.y,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      zIndex: zIndex ?? this.zIndex,
      text: text ?? this.text,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      textColor: textColor ?? this.textColor,
      textAlign: textAlign ?? this.textAlign,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      lineHeight: lineHeight ?? this.lineHeight,
      textBackgroundColor: textBackgroundColor ?? this.textBackgroundColor,
      textOpacity: textOpacity ?? this.textOpacity,
      imagePath: imagePath ?? this.imagePath,
      photoShape: photoShape ?? this.photoShape,
      borderWidth: borderWidth ?? this.borderWidth,
      borderColor: borderColor ?? this.borderColor,
      width: width ?? this.width,
      height: height ?? this.height,
      imageScale: imageScale ?? this.imageScale,
      imageOffsetX: imageOffsetX ?? this.imageOffsetX,
      imageOffsetY: imageOffsetY ?? this.imageOffsetY,
      imageFit: imageFit ?? this.imageFit,
      stickerSymbol: stickerSymbol ?? this.stickerSymbol,
      stickerAnimation: stickerAnimation ?? this.stickerAnimation,
      decorativeType: decorativeType ?? this.decorativeType,
      entranceAnimation: entranceAnimation ?? this.entranceAnimation,
      motionEffect: motionEffect ?? this.motionEffect,
      glowIntensity: glowIntensity ?? this.glowIntensity,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.toString().split('.').last,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'zIndex': zIndex,
        'text': text,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'textColor': textColor,
        'textAlign': textAlign,
        'isBold': isBold,
        'isItalic': isItalic,
        'letterSpacing': letterSpacing,
        'lineHeight': lineHeight,
        'textBackgroundColor': textBackgroundColor,
        'textOpacity': textOpacity,
        'imagePath': imagePath,
        'photoShape': photoShape.toString().split('.').last,
        'borderWidth': borderWidth,
        'borderColor': borderColor,
        'width': width,
        'height': height,
        'imageScale': imageScale,
        'imageOffsetX': imageOffsetX,
        'imageOffsetY': imageOffsetY,
        'imageFit': imageFit,
        'stickerSymbol': stickerSymbol,
        'stickerAnimation': stickerAnimation.toString().split('.').last,
        'decorativeType': decorativeType,
        'entranceAnimation': entranceAnimation,
        'motionEffect': motionEffect,
        'glowIntensity': glowIntensity,
      };

  factory PageElementModel.fromJson(Map<String, dynamic> json) {
    return PageElementModel(
      id: json['id'] as String,
      type: PageElementType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => PageElementType.text,
      ),
      x: (json['x'] as num?)?.toDouble() ?? 50.0,
      y: (json['y'] as num?)?.toDouble() ?? 50.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
      zIndex: (json['zIndex'] as int?) ?? 0,
      text: json['text'] as String?,
      fontFamily: json['fontFamily'] as String? ?? 'Playfair Display',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18.0,
      textColor: json['textColor'] as int? ?? 0xFF0F172A,
      textAlign: json['textAlign'] as String? ?? 'center',
      isBold: (json['isBold'] as bool?) ?? false,
      isItalic: (json['isItalic'] as bool?) ?? false,
      letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.5,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.45,
      textBackgroundColor: json['textBackgroundColor'] as int?,
      textOpacity: (json['textOpacity'] as num?)?.toDouble() ?? 1.0,
      imagePath: json['imagePath'] as String?,
      photoShape: PhotoShape.values.firstWhere(
        (e) => e.toString().split('.').last == json['photoShape'],
        orElse: () => PhotoShape.roundedRectangle,
      ),
      borderWidth: (json['borderWidth'] as num?)?.toDouble() ?? 3.0,
      borderColor: json['borderColor'] as int? ?? 0xFFFFFFFF,
      width: (json['width'] as num?)?.toDouble() ?? 160.0,
      height: (json['height'] as num?)?.toDouble() ?? 160.0,
      imageScale:
          ((json['imageScale'] as num?)?.toDouble() ?? 1.0).clamp(1.0, 3.0),
      imageOffsetX:
          ((json['imageOffsetX'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
      imageOffsetY:
          ((json['imageOffsetY'] as num?)?.toDouble() ?? 0.0).clamp(-1.0, 1.0),
      imageFit: json['imageFit'] as String? ?? 'cover',
      stickerSymbol: json['stickerSymbol'] as String?,
      stickerAnimation: StickerAnimationEffect.values.firstWhere(
        (e) => e.toString().split('.').last == json['stickerAnimation'],
        orElse: () => StickerAnimationEffect.none,
      ),
      decorativeType: json['decorativeType'] as String?,
      entranceAnimation:
          json['entranceAnimation'] as String? ?? 'fadeSlideUp',
      motionEffect: json['motionEffect'] as String? ?? 'none',
      glowIntensity: (json['glowIntensity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Complete sender-customizable settings for the full-screen recipient Surprise Opening screen.
class SurpriseConfig {
  // A. Introductory Text
  final double introFontSize;
  final String introTextPosition; // 'top' | 'center' | 'bottom'
  final String introTextAnimation; // 'none' | 'fadeIn' | 'pulseGlow' | 'float'

  // B. Full-Screen Theme & Background
  final String themePresetId;
  final String backgroundType; // 'gradient' | 'solid'
  final int backgroundColor;
  final List<int> gradientColors;
  final String? backgroundImagePath;
  final double backgroundImageOpacity;
  final double backgroundBlur;
  final double glowIntensity;
  final BackgroundAnimationEffect particleEffect;

  // D. Animation Object Controls
  final String idleAnimation; // 'floatBreath' | 'gentleBounce' | 'pulseGlow' | 'sway' | 'none'
  final double animationSpeed; // 0.6..1.6
  final double objectScale; // 0.75..1.25
  final double objectOffsetY; // -32.0..32.0
  final String revealTransition; // 'slowMotionBloom' | 'cinematicFade' | 'curtainPart' | 'sparkleBurst'

  // E. Reveal Button Customization
  final String buttonText;
  final String buttonStyle; // 'gradient' | 'glass' | 'outline' | 'solid'
  final int buttonColor;
  final String buttonShape; // 'pill' | 'rounded' | 'softSquare'
  final double buttonGlowIntensity; // 0.0..1.0
  final String buttonAnimation; // 'pulse' | 'shimmer' | 'bounce' | 'none'
  final double buttonAnimationIntensity; // 0.0..1.0

  const SurpriseConfig({
    this.introFontSize = 19.0,
    this.introTextPosition = 'top',
    this.introTextAnimation = 'fadeIn',
    this.themePresetId = 'romanticRose',
    this.backgroundType = 'gradient',
    this.backgroundColor = 0xFF120714,
    this.gradientColors = const [0xFF280B24, 0xFF0A0814],
    this.backgroundImagePath,
    this.backgroundImageOpacity = 0.55,
    this.backgroundBlur = 6.0,
    this.glowIntensity = 0.75,
    this.particleEffect = BackgroundAnimationEffect.glowingParticles,
    this.idleAnimation = 'floatBreath',
    this.animationSpeed = 1.0,
    this.objectScale = 1.0,
    this.objectOffsetY = 0.0,
    this.revealTransition = 'slowMotionBloom',
    this.buttonText = '',
    this.buttonStyle = 'gradient',
    this.buttonColor = 0xFFFF4B8B,
    this.buttonShape = 'pill',
    this.buttonGlowIntensity = 0.75,
    this.buttonAnimation = 'pulse',
    this.buttonAnimationIntensity = 0.7,
  });

  bool get hasBackgroundImage =>
      backgroundImagePath != null && backgroundImagePath!.trim().isNotEmpty;

  SurpriseConfig copyWith({
    double? introFontSize,
    String? introTextPosition,
    String? introTextAnimation,
    String? themePresetId,
    String? backgroundType,
    int? backgroundColor,
    List<int>? gradientColors,
    String? backgroundImagePath,
    bool clearBackgroundImage = false,
    double? backgroundImageOpacity,
    double? backgroundBlur,
    double? glowIntensity,
    BackgroundAnimationEffect? particleEffect,
    String? idleAnimation,
    double? animationSpeed,
    double? objectScale,
    double? objectOffsetY,
    String? revealTransition,
    String? buttonText,
    String? buttonStyle,
    int? buttonColor,
    String? buttonShape,
    double? buttonGlowIntensity,
    String? buttonAnimation,
    double? buttonAnimationIntensity,
  }) {
    return SurpriseConfig(
      introFontSize: introFontSize ?? this.introFontSize,
      introTextPosition: introTextPosition ?? this.introTextPosition,
      introTextAnimation: introTextAnimation ?? this.introTextAnimation,
      themePresetId: themePresetId ?? this.themePresetId,
      backgroundType: backgroundType ?? this.backgroundType,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      gradientColors: gradientColors ?? this.gradientColors,
      backgroundImagePath: clearBackgroundImage
          ? null
          : (backgroundImagePath ?? this.backgroundImagePath),
      backgroundImageOpacity:
          backgroundImageOpacity ?? this.backgroundImageOpacity,
      backgroundBlur: backgroundBlur ?? this.backgroundBlur,
      glowIntensity: glowIntensity ?? this.glowIntensity,
      particleEffect: particleEffect ?? this.particleEffect,
      idleAnimation: idleAnimation ?? this.idleAnimation,
      animationSpeed: animationSpeed ?? this.animationSpeed,
      objectScale: objectScale ?? this.objectScale,
      objectOffsetY: objectOffsetY ?? this.objectOffsetY,
      revealTransition: revealTransition ?? this.revealTransition,
      buttonText: buttonText ?? this.buttonText,
      buttonStyle: buttonStyle ?? this.buttonStyle,
      buttonColor: buttonColor ?? this.buttonColor,
      buttonShape: buttonShape ?? this.buttonShape,
      buttonGlowIntensity: buttonGlowIntensity ?? this.buttonGlowIntensity,
      buttonAnimation: buttonAnimation ?? this.buttonAnimation,
      buttonAnimationIntensity:
          buttonAnimationIntensity ?? this.buttonAnimationIntensity,
    );
  }

  Map<String, dynamic> toJson() => {
        'introFontSize': introFontSize,
        'introTextPosition': introTextPosition,
        'introTextAnimation': introTextAnimation,
        'themePresetId': themePresetId,
        'backgroundType': backgroundType,
        'backgroundColor': backgroundColor,
        'gradientColors': gradientColors,
        'backgroundImagePath': backgroundImagePath,
        'backgroundImageOpacity': backgroundImageOpacity,
        'backgroundBlur': backgroundBlur,
        'glowIntensity': glowIntensity,
        'particleEffect': particleEffect.name,
        'idleAnimation': idleAnimation,
        'animationSpeed': animationSpeed,
        'objectScale': objectScale,
        'objectOffsetY': objectOffsetY,
        'revealTransition': revealTransition,
        'buttonText': buttonText,
        'buttonStyle': buttonStyle,
        'buttonColor': buttonColor,
        'buttonShape': buttonShape,
        'buttonGlowIntensity': buttonGlowIntensity,
        'buttonAnimation': buttonAnimation,
        'buttonAnimationIntensity': buttonAnimationIntensity,
      };

  factory SurpriseConfig.fromJson(Map<String, dynamic> json) {
    return SurpriseConfig(
      introFontSize: (json['introFontSize'] as num?)?.toDouble() ?? 19.0,
      introTextPosition: json['introTextPosition'] as String? ?? 'top',
      introTextAnimation: json['introTextAnimation'] as String? ?? 'fadeIn',
      themePresetId: json['themePresetId'] as String? ?? 'romanticRose',
      backgroundType: json['backgroundType'] as String? ?? 'gradient',
      backgroundColor: json['backgroundColor'] as int? ?? 0xFF120714,
      gradientColors: (json['gradientColors'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [0xFF280B24, 0xFF0A0814],
      backgroundImagePath: json['backgroundImagePath'] as String?,
      backgroundImageOpacity:
          (json['backgroundImageOpacity'] as num?)?.toDouble() ?? 0.55,
      backgroundBlur: (json['backgroundBlur'] as num?)?.toDouble() ?? 6.0,
      glowIntensity: (json['glowIntensity'] as num?)?.toDouble() ?? 0.75,
      particleEffect: BackgroundAnimationEffect.values.firstWhere(
        (e) => e.name == json['particleEffect'],
        orElse: () => BackgroundAnimationEffect.glowingParticles,
      ),
      idleAnimation: json['idleAnimation'] as String? ?? 'floatBreath',
      animationSpeed: (json['animationSpeed'] as num?)?.toDouble() ?? 1.0,
      objectScale: (json['objectScale'] as num?)?.toDouble() ?? 1.0,
      objectOffsetY: (json['objectOffsetY'] as num?)?.toDouble() ?? 0.0,
      revealTransition:
          json['revealTransition'] as String? ?? 'slowMotionBloom',
      buttonText: json['buttonText'] as String? ?? '',
      buttonStyle: json['buttonStyle'] as String? ?? 'gradient',
      buttonColor: json['buttonColor'] as int? ?? 0xFFFF4B8B,
      buttonShape: json['buttonShape'] as String? ?? 'pill',
      buttonGlowIntensity:
          (json['buttonGlowIntensity'] as num?)?.toDouble() ?? 0.75,
      buttonAnimation: json['buttonAnimation'] as String? ?? 'pulse',
      buttonAnimationIntensity:
          (json['buttonAnimationIntensity'] as num?)?.toDouble() ?? 0.7,
    );
  }
}

/// Customizable sharing message and social preview banner configuration.
class ShareCustomization {
  final String customMessage;
  final String bannerId; // 'romantic' | 'luxuryGift' | 'birthday' | 'anniversary' | 'hearts' | 'minimal'
  final String bannerHeadline;

  const ShareCustomization({
    this.customMessage = '',
    this.bannerId = 'romantic',
    this.bannerHeadline = '',
  });

  ShareCustomization copyWith({
    String? customMessage,
    String? bannerId,
    String? bannerHeadline,
  }) {
    return ShareCustomization(
      customMessage: customMessage ?? this.customMessage,
      bannerId: bannerId ?? this.bannerId,
      bannerHeadline: bannerHeadline ?? this.bannerHeadline,
    );
  }

  Map<String, dynamic> toJson() => {
        'customMessage': customMessage,
        'bannerId': bannerId,
        'bannerHeadline': bannerHeadline,
      };

  factory ShareCustomization.fromJson(Map<String, dynamic> json) {
    return ShareCustomization(
      customMessage: json['customMessage'] as String? ?? '',
      bannerId: json['bannerId'] as String? ?? 'romantic',
      bannerHeadline: json['bannerHeadline'] as String? ?? '',
    );
  }
}

/// Structured, versioned Page Document for Lovio
class PageDocument {
  final String id;
  final String title;
  final String writtenMessage;
  final PageBackgroundConfig background;
  final List<PageElementModel> elements;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String shareToken;
  final bool isShareable;
  final bool isPostedToFeed;
  final int viewsCount;
  final OpeningRevealStyle openingStyle;
  final CardOccasion occasion;
  final String openingIntroText;
  final String openingFontFamily;
  final int openingTextColor;
  final String openingTextAlign;
  final SurpriseConfig surpriseConfig;
  final ShareCustomization shareConfig;
  final bool hasSurpriseIntro;

  PageDocument({
    required this.id,
    required this.title,
    this.writtenMessage = '',
    this.background = const PageBackgroundConfig(),
    this.elements = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
    required this.shareToken,
    this.isShareable = true,
    this.isPostedToFeed = false,
    this.viewsCount = 1,
    this.openingStyle = OpeningRevealStyle.romanticPinkEnvelope,
    this.occasion = CardOccasion.love,
    this.openingIntroText = '',
    this.openingFontFamily = 'Playfair Display',
    this.openingTextColor = 0xFFFFFFFF,
    this.openingTextAlign = 'center',
    this.surpriseConfig = const SurpriseConfig(),
    this.shareConfig = const ShareCustomization(),
    this.hasSurpriseIntro = true,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String get shareUrl => 'https://lovio-e5990.web.app/p/$shareToken';

  PageDocument copyWith({
    String? id,
    String? title,
    String? writtenMessage,
    PageBackgroundConfig? background,
    List<PageElementModel>? elements,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? shareToken,
    bool? isShareable,
    bool? isPostedToFeed,
    int? viewsCount,
    OpeningRevealStyle? openingStyle,
    CardOccasion? occasion,
    String? openingIntroText,
    String? openingFontFamily,
    int? openingTextColor,
    String? openingTextAlign,
    SurpriseConfig? surpriseConfig,
    ShareCustomization? shareConfig,
    bool? hasSurpriseIntro,
  }) {
    return PageDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      writtenMessage: writtenMessage ?? this.writtenMessage,
      background: background ?? this.background,
      elements: elements ?? this.elements,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      shareToken: shareToken ?? this.shareToken,
      isShareable: isShareable ?? this.isShareable,
      isPostedToFeed: isPostedToFeed ?? this.isPostedToFeed,
      viewsCount: viewsCount ?? this.viewsCount,
      openingStyle: openingStyle ?? this.openingStyle,
      occasion: occasion ?? this.occasion,
      openingIntroText: openingIntroText ?? this.openingIntroText,
      openingFontFamily: openingFontFamily ?? this.openingFontFamily,
      openingTextColor: openingTextColor ?? this.openingTextColor,
      openingTextAlign: openingTextAlign ?? this.openingTextAlign,
      surpriseConfig: surpriseConfig ?? this.surpriseConfig,
      shareConfig: shareConfig ?? this.shareConfig,
      hasSurpriseIntro: hasSurpriseIntro ?? this.hasSurpriseIntro,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'writtenMessage': writtenMessage,
        'background': background.toJson(),
        'elements': elements.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'shareToken': shareToken,
        'isShareable': isShareable,
        'isPostedToFeed': isPostedToFeed,
        'viewsCount': viewsCount,
        'openingStyle': openingStyle.toString().split('.').last,
        'occasion': occasion.id,
        'openingIntroText': openingIntroText,
        'openingFontFamily': openingFontFamily,
        'openingTextColor': openingTextColor,
        'openingTextAlign': openingTextAlign,
        'surpriseConfig': surpriseConfig.toJson(),
        'shareConfig': shareConfig.toJson(),
        'hasSurpriseIntro': hasSurpriseIntro,
      };

  factory PageDocument.fromJson(Map<String, dynamic> json) {
    final docId = (json['id'] as String?) ?? '';
    final rawToken = (json['shareToken'] as String?)?.trim() ?? '';
    final safeToken = (rawToken.isEmpty || rawToken == 'p_token')
        ? (docId.replaceAll('-', '').length >= 10
            ? docId.replaceAll('-', '').substring(0, 10)
            : 'lovio_${DateTime.now().millisecondsSinceEpoch}')
        : rawToken;

    return PageDocument(
      id: docId.isNotEmpty ? docId : safeToken,
      title: json['title'] as String? ?? 'Untitled Page',
      writtenMessage: json['writtenMessage'] as String? ?? '',
      background: json['background'] != null
          ? PageBackgroundConfig.fromJson(
              json['background'] as Map<String, dynamic>)
          : const PageBackgroundConfig(),
      elements: (json['elements'] as List<dynamic>?)
              ?.map(
                  (e) => PageElementModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      shareToken: safeToken,
      isShareable: (json['isShareable'] as bool?) ?? true,
      isPostedToFeed: (json['isPostedToFeed'] as bool?) ?? false,
      viewsCount: (json['viewsCount'] as int?) ?? 1,
      openingStyle: OpeningRevealStyle.values.firstWhere(
        (e) => e.toString().split('.').last == json['openingStyle'],
        orElse: () => OpeningRevealStyle.romanticPinkEnvelope,
      ),
      occasion: CardOccasion.values.firstWhere(
        (e) => e.id == json['occasion'],
        orElse: () => CardOccasion.love,
      ),
      openingIntroText: json['openingIntroText'] as String? ?? '',
      openingFontFamily:
          json['openingFontFamily'] as String? ?? 'Playfair Display',
      openingTextColor: (json['openingTextColor'] as int?) ?? 0xFFFFFFFF,
      openingTextAlign: json['openingTextAlign'] as String? ?? 'center',
      surpriseConfig: json['surpriseConfig'] != null
          ? SurpriseConfig.fromJson(
              json['surpriseConfig'] as Map<String, dynamic>)
          : const SurpriseConfig(),
      shareConfig: json['shareConfig'] != null
          ? ShareCustomization.fromJson(
              json['shareConfig'] as Map<String, dynamic>)
          : const ShareCustomization(),
      hasSurpriseIntro: (json['hasSurpriseIntro'] as bool?) ?? true,
    );
  }
}

