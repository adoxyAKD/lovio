import '../domain/entities/page_document.dart';

class SampleGalleryItem {
  final String id;
  final String subtitle;
  final String tag;
  final PageDocument document;

  const SampleGalleryItem({
    required this.id,
    required this.subtitle,
    required this.tag,
    required this.document,
  });
}

class SampleGalleryPresets {
  SampleGalleryPresets._();

  static final DateTime _epoch = DateTime(2026, 1, 1);

  static PageDocument _makePageDoc({
    required String id,
    required String title,
    required String message,
    required List<int> gradient,
    required BackgroundAnimationEffect fx,
    required OpeningRevealStyle openingStyle,
    required CardOccasion occasion,
    required String fontFamily,
    int textColor = 0xFFFFFFFF,
    bool hasSurpriseIntro = true,
    String stickerSymbol = '✨',
    String badgeText = 'From My Heart',
  }) {
    return PageDocument(
      id: id,
      title: title,
      writtenMessage: message,
      shareToken: id,
      occasion: occasion,
      hasSurpriseIntro: hasSurpriseIntro,
      openingStyle: openingStyle,
      openingIntroText: occasion.defaultIntroText,
      createdAt: _epoch,
      updatedAt: _epoch,
      background: PageBackgroundConfig(
        type: PageBackgroundType.gradient,
        gradientColors: gradient,
        animationEffect: fx,
        animationSpeed: 1.0,
      ),
      surpriseConfig: SurpriseConfig(
        themePresetId: 'custom',
        gradientColors: gradient,
        particleEffect: fx,
        buttonText: occasion.defaultRevealButtonText,
      ),
      elements: [
        PageElementModel(
          id: '${id}_sticker',
          type: PageElementType.sticker,
          x: 152,
          y: 44,
          scale: 1.15,
          stickerSymbol: stickerSymbol,
          stickerAnimation: StickerAnimationEffect.floating,
          zIndex: 2,
        ),
        PageElementModel(
          id: '${id}_badge',
          type: PageElementType.text,
          x: 36,
          y: 120,
          text: badgeText.toUpperCase(),
          fontFamily: 'Poppins',
          fontSize: 11.5,
          textColor: textColor,
          textAlign: 'center',
          isBold: true,
          zIndex: 1,
        ),
        PageElementModel(
          id: '${id}_msg',
          type: PageElementType.text,
          x: 24,
          y: 168,
          text: message,
          fontFamily: fontFamily,
          fontSize: 20,
          textColor: textColor,
          textAlign: 'center',
          isItalic: true,
          zIndex: 3,
        ),
      ],
    );
  }

  /// 10 curated samples for "Create a Page"
  static List<SampleGalleryItem> get pageSamples => [
        SampleGalleryItem(
          id: 'sp_rose_promise',
          subtitle: 'Interactive Blossom • Falling Petals',
          tag: 'Romance',
          document: _makePageDoc(
            id: 'sp_rose_promise',
            title: 'My Promise to You',
            message:
                'In your eyes, I found my home, and in your heart, I found my peace. I promise to keep choosing you gently every day.',
            gradient: const [0xFFF472B6, 0xFFDB2777],
            fx: BackgroundAnimationEffect.floatingPetals,
            openingStyle: OpeningRevealStyle.romanticPinkEnvelope,
            occasion: CardOccasion.love,
            fontFamily: 'Playfair Display',
            stickerSymbol: '🌹',
            badgeText: 'Forever Keepsake',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_starlight',
          subtitle: 'Velvet Night • Starry Sparkles',
          tag: 'Evening',
          document: _makePageDoc(
            id: 'sp_starlight',
            title: 'Under One Sky',
            message:
                'No matter how busy the world gets tonight, remember someone is looking at the same stars and smiling because of you.',
            gradient: const [0xFF1E1B4B, 0xFF4338CA],
            fx: BackgroundAnimationEffect.starryNight,
            openingStyle: OpeningRevealStyle.midnightStarlight,
            occasion: CardOccasion.special,
            fontFamily: 'Cormorant Garamond',
            stickerSymbol: '✨',
            badgeText: 'Starlight Note',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_birthday_bloom',
          subtitle: 'Birthday Cake • Golden Sparkles',
          tag: 'Birthday',
          document: _makePageDoc(
            id: 'sp_birthday_bloom',
            title: 'Cheers to Your Year',
            message:
                'Make a wish! May this year bring bold joy, peaceful mornings, and moments that make your heart dance.',
            gradient: const [0xFF7C3AED, 0xFFEC4899],
            fx: BackgroundAnimationEffect.glowingParticles,
            openingStyle: OpeningRevealStyle.birthdayCakeReveal,
            occasion: CardOccasion.birthday,
            fontFamily: 'Poppins',
            stickerSymbol: '🎂',
            badgeText: 'Happy Birthday',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_sunrise_warmth',
          subtitle: 'Direct Card • Peach Dawn',
          tag: 'Gratitude',
          document: _makePageDoc(
            id: 'sp_sunrise_warmth',
            title: 'Grateful For You',
            message:
                'Thank you for turning ordinary days into my favorite memories simply by standing right beside me.',
            gradient: const [0xFFFB7185, 0xFFF59E0B],
            fx: BackgroundAnimationEffect.floatingBubbles,
            openingStyle: OpeningRevealStyle.minimalCard,
            occasion: CardOccasion.special,
            fontFamily: 'Lora',
            hasSurpriseIntro: false,
            stickerSymbol: '☀️',
            badgeText: 'Warm Gratitude',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_aurora_dream',
          subtitle: 'Teal Aurora • Floating Hearts',
          tag: 'Milestone',
          document: _makePageDoc(
            id: 'sp_aurora_dream',
            title: 'Our Favorite Season',
            message:
                'Every laugh we have shared lives inside me like sunlight caught in glass.',
            gradient: const [0xFF0F766E, 0xFF0EA5E9],
            fx: BackgroundAnimationEffect.pulsatingHearts,
            openingStyle: OpeningRevealStyle.crystalGemMagic,
            occasion: CardOccasion.anniversary,
            fontFamily: 'Playfair Display',
            stickerSymbol: '💎',
            badgeText: 'Anniversary',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_cherry_blossom',
          subtitle: 'Pastel Blush • Soft Petals',
          tag: 'Sweet',
          document: _makePageDoc(
            id: 'sp_cherry_blossom',
            title: 'Softly Thinking of You',
            message:
                'Just a tiny note across the miles to remind you how deeply appreciated and loved you are.',
            gradient: const [0xFFFCE7F3, 0xFFFBCFE8],
            fx: BackgroundAnimationEffect.floatingPetals,
            openingStyle: OpeningRevealStyle.flowerBouquetBloom,
            occasion: CardOccasion.love,
            fontFamily: 'Dancing Script',
            textColor: 0xFF831843,
            stickerSymbol: '🌸',
            badgeText: 'Thinking of You',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_ruby_locket',
          subtitle: 'Royal Crimson • Velvet Gold',
          tag: 'Romantic',
          document: _makePageDoc(
            id: 'sp_ruby_locket',
            title: 'My Whole Heart',
            message:
                'Out of everyone I could have crossed paths with, my soul found its calmest home in you.',
            gradient: const [0xFF881337, 0xFFBE123C],
            fx: BackgroundAnimationEffect.bokehShimmer,
            openingStyle: OpeningRevealStyle.secretHeartLock,
            occasion: CardOccasion.love,
            fontFamily: 'Playfair Display',
            stickerSymbol: '❤️',
            badgeText: 'Only You',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_ocean_breeze',
          subtitle: 'Direct Card • Sky Mist',
          tag: 'Friendship',
          document: _makePageDoc(
            id: 'sp_ocean_breeze',
            title: 'Proud of You Always',
            message:
                'Keep going gently at your own pace. Look how far you have already come—I am rooting for you.',
            gradient: const [0xFF0284C7, 0xFF38BDF8],
            fx: BackgroundAnimationEffect.floatingBubbles,
            openingStyle: OpeningRevealStyle.floatingBalloons,
            occasion: CardOccasion.celebration,
            fontFamily: 'Poppins',
            hasSurpriseIntro: false,
            stickerSymbol: '🦋',
            badgeText: 'Cheering For You',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_lavender_twilight',
          subtitle: 'Lavender Glow • Heart Sparks',
          tag: 'Proposal',
          document: _makePageDoc(
            id: 'sp_lavender_twilight',
            title: 'Always Choose You',
            message:
                'Through quiet mornings and loud, imperfect days, you are my favorite adventure.',
            gradient: const [0xFF6D28D9, 0xFFA855F7],
            fx: BackgroundAnimationEffect.pulsatingHearts,
            openingStyle: OpeningRevealStyle.floatingHeartReveal,
            occasion: CardOccasion.love,
            fontFamily: 'Cormorant Garamond',
            stickerSymbol: '💜',
            badgeText: 'Soulmate',
          ),
        ),
        SampleGalleryItem(
          id: 'sp_midnight_gold',
          subtitle: 'Obsidian Silk • Golden Dust',
          tag: 'Celebration',
          document: _makePageDoc(
            id: 'sp_midnight_gold',
            title: 'Congratulations!',
            message:
                'Every quiet late night you poured into this moment paid off—celebrate boldly tonight!',
            gradient: const [0xFF111827, 0xFF374151],
            fx: BackgroundAnimationEffect.confettiCelebration,
            openingStyle: OpeningRevealStyle.luxuryGiftBox,
            occasion: CardOccasion.celebration,
            fontFamily: 'Playfair Display',
            stickerSymbol: '🥂',
            badgeText: 'Big Milestone',
          ),
        ),
      ];

  /// 10 curated samples for "Create Card"
  static List<SampleGalleryItem> get cardSamples => pageSamples
      .asMap()
      .entries
      .map((entry) {
        final item = entry.value;
        return SampleGalleryItem(
          id: 'sc_${item.id}',
          subtitle: 'Greeting Card • ${item.tag}',
          tag: item.tag,
          document: item.document.copyWith(
            id: 'sc_${item.id}',
            shareToken: 'sc_${item.id}',
            hasSurpriseIntro: entry.key % 2 == 0,
          ),
        );
      })
      .toList();

  /// 10 curated samples for "Write Love Letter"
  static List<SampleGalleryItem> get letterSamples => [
        _letterItem(
          id: 'sl_midnight_vow',
          title: 'To My Beloved',
          tag: 'Vintage Ink',
          message:
              'My dearest,\nWhenever the room grows quiet, my thoughts still wander straight back to the warmth of your hand in mine.',
          gradient: const [0xFFFFFBF5, 0xFFFDE68A],
          textColor: 0xFF431407,
          sticker: '🕯️',
        ),
        _letterItem(
          id: 'sl_first_spark',
          title: 'Since Day One',
          tag: 'Wax Seal',
          message:
              'I still smile remembering the very first day we talked for hours and lost track of time completely.',
          gradient: const [0xFFFFF1F2, 0xFFFECDD3],
          textColor: 0xFF4C0519,
          sticker: '💌',
        ),
        _letterItem(
          id: 'sl_quiet_home',
          title: 'You Are Home',
          tag: 'Romantic',
          message:
              'Home turned out not to be an address at all—it was the sound of your laugh waiting at the end of a long day.',
          gradient: const [0xFF831843, 0xFFBE185D],
          textColor: 0xFFFFFFFF,
          sticker: '❤️',
        ),
        _letterItem(
          id: 'sl_across_miles',
          title: 'Across the Miles',
          tag: 'Long Distance',
          message:
              'Count down the days softly with me. Every mile between us only proves how steady our hearts remain.',
          gradient: const [0xFF1E1B4B, 0xFF3730A3],
          textColor: 0xFFFFFFFF,
          sticker: '🌙',
        ),
        _letterItem(
          id: 'sl_soft_apology',
          title: 'A Gentle Note',
          tag: 'Reconcile',
          message:
              'You mean far more to me than pride ever could. I value your peace, your smile, and us above everything else.',
          gradient: const [0xFFF5F3FF, 0xFFDDD6FE],
          textColor: 0xFF2E1065,
          sticker: '🕊️',
        ),
        _letterItem(
          id: 'sl_morning_coffee',
          title: 'Good Morning, Love',
          tag: 'Morning',
          message:
              'Before today begins rushing by, pause for five seconds and feel how deeply loved you are this morning.',
          gradient: const [0xFFFFFBEB, 0xFFFED7AA],
          textColor: 0xFF7C2D12,
          sticker: '☕',
        ),
        _letterItem(
          id: 'sl_thank_staying',
          title: 'Thank You For Staying',
          tag: 'Gratitude',
          message:
              'Through calm weather and sudden rain, thank you for holding steady beside me with so much grace.',
          gradient: const [0xFFECFDF5, 0xFFA7F3D0],
          textColor: 0xFF064E3B,
          sticker: '🌿',
        ),
        _letterItem(
          id: 'sl_little_things',
          title: 'All The Little Things',
          tag: 'Admiration',
          message:
              'I adore the way you check in gently, remember small details, and bring light wherever you walk.',
          gradient: const [0xFFFDF2F8, 0xFFFBCFE8],
          textColor: 0xFF831843,
          sticker: '🌸',
        ),
        _letterItem(
          id: 'sl_anniversary_letter',
          title: 'Another Year With You',
          tag: 'Anniversary',
          message:
              'Looking back on our year fills my heart with gratitude. Every season with you keeps getting sweeter.',
          gradient: const [0xFF581C87, 0xFF9333EA],
          textColor: 0xFFFFFFFF,
          sticker: '🥂',
        ),
        _letterItem(
          id: 'sl_always_yours',
          title: 'Sealed Forever',
          tag: 'Keepsake',
          message:
              'Read this letter whenever you miss me, and know my heart is right there beside yours—always.',
          gradient: const [0xFF881337, 0xFFE11D48],
          textColor: 0xFFFFFFFF,
          sticker: '🌹',
        ),
      ];

  static SampleGalleryItem _letterItem({
    required String id,
    required String title,
    required String tag,
    required String message,
    required List<int> gradient,
    required int textColor,
    required String sticker,
  }) {
    return SampleGalleryItem(
      id: id,
      subtitle: 'Love Letter • $tag',
      tag: tag,
      document: _makePageDoc(
        id: id,
        title: title,
        message: message,
        gradient: gradient,
        fx: BackgroundAnimationEffect.floatingPetals,
        openingStyle: OpeningRevealStyle.classicEnvelope,
        occasion: CardOccasion.love,
        fontFamily: 'Cormorant Garamond',
        textColor: textColor,
        stickerSymbol: sticker,
        badgeText: 'Love Letter',
      ),
    );
  }
}
