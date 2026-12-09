import 'package:flutter/material.dart';

/// Lovio Page Editor Assets & Customization Configuration
///
/// Easily add, remove, or modify items in this file:
/// - [stickerCategories]: Emojis and stickers organized by occasion
/// - [inspirationPrompts]: Romantic prompt chips & templates
/// - [gradientPresets]: Two-color gradient presets for backgrounds (16 options)
/// - [solidColorPalette]: Solid color background options (16 options)
/// - [textColorPalette]: Text color choices (16 options)
/// - [availableFonts]: Supported Google font families (15 options)
/// - [editorDefaults]: Default titles, placeholders, and texts
class PageEditorAssets {
  PageEditorAssets._();

  // ===========================================================================
  // 1. STICKERS & EMOJIS (10 Occasion-Based Categories, 18-20 per category)
  // ===========================================================================
  static const Map<String, List<String>> stickerCategories = {
    'Hearts & Love': [
      '❤️', '💖', '💕', '💓', '💘', '💝', '💗', '💞', '💌', '🤍',
      '🥰', '😍', '😘', '👩‍❤️‍👨', '💑', '👩‍❤️‍💋‍👨', '🫂', '💋', '❣️', '🫀',
    ],
    'Anniversary & Wedding': [
      '💍', '🥂', '🍾', '👰‍♀️', '🤵‍♂️', '💒', '💐', '🔔', '🕯️', '🕊️',
      '💎', '🎉', '🎊', '🍰', '🧁', '👑', '🌹', '✨', '🤍', '📜',
    ],
    'Birthday & Party': [
      '🎂', '🎉', '🎁', '🎈', '🎊', '🥳', '🧁', '🍰', '🎇', '🎆',
      '🍭', '🍬', '🍫', '🪅', '🪩', '🎵', '🎶', '🪄', '⭐', '✨',
    ],
    'Roses & Flowers': [
      '🌹', '🌸', '🌺', '🌷', '🌻', '💐', '🌼', '🥀', '🌿', '🌱',
      '🍀', '🌾', '🪻', '💮', '🏵️', '🪴', '🍃', '🍂', '🍁', '🍄',
    ],
    'Teddies & Hugs': [
      '🧸', '🐻', '🐼', '🐨', '🐱', '🐶', '🐰', '🦊', '🐣', '🐥',
      '🦢', '🕊️', '🦦', '🦥', '🦭', '🐿️', '🐇', '🐾', '🫂', '🤗',
    ],
    'Cute Pets & Chibi': [
      '😻', '😽', '🐶', '🐱', '🐹', '🐰', '🐭', '🐨', '🦄', '🐝',
      '🐞', '🦋', '🐳', '🐬', '🦩', '🐧', '🦉', '✨', '🌟', '💖',
    ],
    'Butterflies & Stars': [
      '🦋', '✨', '⭐', '🌟', '💫', '🌙', '🪄', '🎆', '☀️', '🌈',
      '☁️', '🪐', '☄️', '🌌', '⚡', '🔮', '🫧', '💎', '❄️', '🔥',
    ],
    'Dates, Food & Drinks': [
      '☕', '🍵', '🥂', '🍷', '🍸', '🍹', '🍕', '🍝', '🍣', '🍓',
      '🍫', '🍰', '🍦', '🍩', '🥐', '🥞', '🥨', '🍪', '🍿', '🧁',
    ],
    'Travel & Adventures': [
      '✈️', '🏖️', '🏝️', '🌅', '🌄', '🏔️', '⛺', '🚗', '🗺️', '🗼',
      '🎡', '🎢', '⛵', '🛶', '🚂', '📸', '🎞️', '🌌', '🧭', '🧳',
    ],
    'Bows, Rings & Keepsakes': [
      '🎀', '🎁', '💍', '👑', '🕊️', '💌', '📮', '🗝️', '🔐', '🔒',
      '🪞', '🪡', '🧵', '📿', '💎', '🕯️', '🧸', '📜', '🎨', '✒️',
    ],
  };

  // ===========================================================================
  // 2. ROMANTIC INSPIRATION PROMPTS (Write Screen Templates - Strictly <= 500 chars)
  // ===========================================================================
  static const List<Map<String, String>> inspirationPrompts = [
    {
      'category': 'Love & Vows',
      'label': '💌 Vows & Promises',
      'title': 'My Promise to You',
      'body':
          'In your eyes, I found my home, and in your heart, I found my peace. Through quiet mornings and loud, imperfect days, I promise to keep choosing you, listening to you, and loving you gently.',
    },
    {
      'category': 'Milestones',
      'label': '🌹 Happy Anniversary',
      'title': 'Another Year With You',
      'body':
          'Another year of inside jokes, quiet midnight talks, and memories I never want to forget. Thank you for turning ordinary days into my favorite moments just by being beside me.',
    },
    {
      'category': 'Love & Vows',
      'label': '✨ Why I Adore You',
      'title': 'Little Things I Love',
      'body':
          'I love the way your eyes light up when you talk about things you care about, the warmth of your hand in mine, and the calm that settles over me the moment you walk into the room.',
    },
    {
      'category': 'Milestones',
      'label': '🌅 The Day We Met',
      'title': 'Where It All Began',
      'body':
          'I still remember the exact moment our paths crossed. Everything noisy around us seemed to soften, and without knowing how, I just knew you were going to matter deeply to me.',
    },
    {
      'category': 'Everyday Warmth',
      'label': '💫 Just Because',
      'title': 'On My Mind Today',
      'body':
          'No special occasion—just a gentle reminder that you are my favorite thought, my quietest comfort, and the brightest part of every single day I get to share with you.',
    },
    {
      'category': 'Gratitude',
      'label': '🤍 Thank You',
      'title': 'Grateful for Your Heart',
      'body':
          'Thank you for your patience, your kindness, and the way you show up for me even on the hardest days. Having you in my corner makes life feel softer, braver, and endlessly warmer.',
    },
    {
      'category': 'Missing You',
      'label': '🌙 Across the Distance',
      'title': 'Until I See You',
      'body':
          'Even when miles keep us apart tonight, you stay right here in everything I do. Counting down the moments until I get to hear your laugh up close again.',
    },
    {
      'category': 'Everyday Warmth',
      'label': '🕊️ Forever & Always',
      'title': 'Beside You Always',
      'body':
          'Wherever life carries us next, I am deeply grateful that my hand is in yours. You make every chapter warmer, kinder, and more meaningful than I ever imagined.',
    },
  ];

  // ===========================================================================
  // 3. BACKGROUND GRADIENT PRESETS (16 Gorgeous Gradients)
  // ===========================================================================
  static const List<PageGradientPreset> gradientPresets = [
    PageGradientPreset(
      name: 'Sunset Love',
      colors: [0xFFF6B8C8, 0xFFEC8FA8],
    ),
    PageGradientPreset(
      name: 'Indigo Dream',
      colors: [0xFF4361EE, 0xFF3F37C9],
    ),
    PageGradientPreset(
      name: 'Ocean Breeze',
      colors: [0xFFA1C4FD, 0xFFC2E9FB],
    ),
    PageGradientPreset(
      name: 'Lavender Mist',
      colors: [0xFFFDE8E9, 0xFFE9D8FD],
    ),
    PageGradientPreset(
      name: 'Romance Rose',
      colors: [0xFFFF9A9E, 0xFFFAD0C4],
    ),
    PageGradientPreset(
      name: 'Pastel Dawn',
      colors: [0xFFFFD1FF, 0xFFFAD0C4],
    ),
    PageGradientPreset(
      name: 'Mint Garden',
      colors: [0xFFD4FC79, 0xFF96E6A1],
    ),
    PageGradientPreset(
      name: 'Midnight Starlight',
      colors: [0xFF1F1C2C, 0xFF928DAB],
    ),
    PageGradientPreset(
      name: 'Velvet Night',
      colors: [0xFF2C3E50, 0xFF000000],
    ),
    PageGradientPreset(
      name: 'Mystic Teal',
      colors: [0xFF2C3E50, 0xFF4CA1AF],
    ),
    PageGradientPreset(
      name: 'Golden Radiance',
      colors: [0xFFFFE259, 0xFFFFA751],
    ),
    PageGradientPreset(
      name: 'Cosmic Aurora',
      colors: [0xFF00C6FF, 0xFF0072FF],
    ),
    PageGradientPreset(
      name: 'Peach Sorbet',
      colors: [0xFFFFECD2, 0xFFFCB69F],
    ),
    PageGradientPreset(
      name: 'Neon Love',
      colors: [0xFFFF0844, 0xFFFFB199],
    ),
    PageGradientPreset(
      name: 'Royal Amethyst',
      colors: [0xFF654EA3, 0xFFEAAFC8],
    ),
    PageGradientPreset(
      name: 'Emerald Luxury',
      colors: [0xFF134E5E, 0xFF71B280],
    ),
    PageGradientPreset(
      name: 'Rose Quartz Silk',
      colors: [0xFF5D1336, 0xFFD9468F],
    ),
    PageGradientPreset(
      name: 'Velvet Bordeaux',
      colors: [0xFF2B0718, 0xFF831843],
    ),
    PageGradientPreset(
      name: 'Celestial Twilight',
      colors: [0xFF0F172A, 0xFF4F46E5],
    ),
    PageGradientPreset(
      name: 'Champagne Silk',
      colors: [0xFFFDE68A, 0xFFF472B6],
    ),
    PageGradientPreset(
      name: 'Moonlit Iris',
      colors: [0xFF1E1B4B, 0xFF9333EA],
    ),
    PageGradientPreset(
      name: 'Soft Aurora Glow',
      colors: [0xFFFCE7F3, 0xFFE0E7FF],
    ),
    PageGradientPreset(
      name: 'Cosmic Velvet',
      colors: [0xFF0A0F2C, 0xFF1E1B4B],
    ),
    PageGradientPreset(
      name: 'Midnight Noir Rose',
      colors: [0xFF2D0A22, 0xFF4C0D38],
    ),
    PageGradientPreset(
      name: 'Royal Plum Aura',
      colors: [0xFF1F0933, 0xFF4C1D95],
    ),
    PageGradientPreset(
      name: 'Golden Obsidian',
      colors: [0xFF1E150B, 0xFF522D0D],
    ),
    PageGradientPreset(
      name: 'Aurora Deep Sea',
      colors: [0xFF061524, 0xFF154360],
    ),
  ];

  // ===========================================================================
  // 4. SOLID BACKGROUND COLOR PALETTE (16 Curated Hex Tints)
  // ===========================================================================
  static const List<int> solidColorPalette = [
    0xFFFFF9F5, // Warm Cream
    0xFFFDE8E9, // Blush Tint
    0xFFEFF6FF, // Soft Ice Blue
    0xFFEEF2FF, // Indigo Tint
    0xFFF3E8FF, // Soft Lilac
    0xFFE6FFFA, // Soft Mint
    0xFFF0FDF4, // Sage Green
    0xFFFFFBEB, // Warm Vanilla
    0xFFFFEDD5, // Peach Puff
    0xFFFCE7F3, // Cotton Candy Pink
    0xFFE0E7FF, // Periwinkle Blue
    0xFF2D252E, // Velvet Dark
    0xFF1E293B, // Slate Charcoal
    0xFF1E1B4B, // Midnight Indigo
    0xFF0F172A, // Deep Midnight
    0xFFFFFFFF, // Pure Snow White
  ];

  // ===========================================================================
  // 5. TEXT COLOR PALETTE (16 High-Contrast Colors)
  // ===========================================================================
  static const List<int> textColorPalette = [
    0xFF0F172A, // Midnight Navy (Sharp & Modern)
    0xFFFFFFFF, // Pure White (Perfect for dark / blue cards)
    0xFF4361EE, // Indigo Accent Blue
    0xFF1E3A8A, // Deep Royal Blue
    0xFF49383B, // Warm Charcoal Brown
    0xFF8E2A49, // Romantic Burgundy
    0xFFDC2626, // Crimson Red
    0xFFE57373, // Rose Coral
    0xFFDB2777, // Vibrant Blush Pink
    0xFF7C3AED, // Royal Violet
    0xFF059669, // Forest Emerald
    0xFFD97706, // Amber Gold
    0xFFD4AF37, // Vintage Champagne Gold
    0xFF0284C7, // Sky Cyan
    0xFFFFFBEB, // Soft Cream
    0xFF475569, // Neutral Slate
  ];

  // ===========================================================================
  // 6. AVAILABLE FONT FAMILIES (15 Romantic & Modern Google Fonts)
  // ===========================================================================
  static const List<String> availableFonts = [
    'Playfair Display',
    'Great Vibes',
    'Dancing Script',
    'Caveat',
    'Poppins',
    'Montserrat',
    'Cormorant Garamond',
    'Parisienne',
    'Cinzel',
    'Sacramento',
    'Pacifico',
    'Satisfy',
    'Alex Brush',
    'Marck Script',
    'Lora',
    'Inter',
  ];

  // ===========================================================================
  // 7. DEFAULT TEXTS, TITLES & PLACEHOLDERS
  // ===========================================================================
  static const String defaultPageTitle = 'A Note For You';
  static const String defaultWriteTitleHint = 'Give this note a title...';
  static const String defaultWriteMessageHint =
      'Write honestly from the heart—a memory that still makes you smile, what you cherish most about them, or a wish for tomorrow...';
  static const String defaultNewTextElement = 'Tap to edit message ✨';
  static const String emptyCanvasHint =
      'Canvas is clear\nTap tools below to add elements ✨';
  static const String emptyLayersHint =
      'No elements on canvas yet.\nAdd text, photos, or stickers from the tabs below! ✨';
}

/// Helper model for named gradient presets
class PageGradientPreset {
  final String name;
  final List<int> colors;

  const PageGradientPreset({
    required this.name,
    required this.colors,
  });

  LinearGradient get gradient => LinearGradient(
        colors: colors.map((c) => Color(c)).toList(),
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
}
