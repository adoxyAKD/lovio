import 'page_document.dart';

enum MiniBookCategory {
  loveStory,
  personalMemories,
  photoBook,
  birthdayBook,
  miniStory,
  journal,
  giftBook;

  String get label {
    switch (this) {
      case MiniBookCategory.loveStory:
        return 'Love Stories';
      case MiniBookCategory.personalMemories:
        return 'Personal Memories';
      case MiniBookCategory.photoBook:
        return 'Photo Books';
      case MiniBookCategory.birthdayBook:
        return 'Birthday Books';
      case MiniBookCategory.miniStory:
        return 'Mini Stories';
      case MiniBookCategory.journal:
        return 'Journals';
      case MiniBookCategory.giftBook:
        return 'Gift Books';
    }
  }

  String get emoji {
    switch (this) {
      case MiniBookCategory.loveStory:
        return '❤️';
      case MiniBookCategory.personalMemories:
        return '📸';
      case MiniBookCategory.photoBook:
        return '🖼️';
      case MiniBookCategory.birthdayBook:
        return '🎂';
      case MiniBookCategory.miniStory:
        return '✨';
      case MiniBookCategory.journal:
        return '📔';
      case MiniBookCategory.giftBook:
        return '🎁';
    }
  }
}

enum MiniBookCoverStyle {
  leatherFoil,
  linenPastel,
  velvetNoir,
  floralWatercolor,
  modernEditorial;

  String get label {
    switch (this) {
      case MiniBookCoverStyle.leatherFoil:
        return 'Leather & Foil';
      case MiniBookCoverStyle.linenPastel:
        return 'Soft Linen';
      case MiniBookCoverStyle.velvetNoir:
        return 'Midnight Velvet';
      case MiniBookCoverStyle.floralWatercolor:
        return 'Bloom Edition';
      case MiniBookCoverStyle.modernEditorial:
        return 'Editorial';
    }
  }
}

enum MiniBookPageLayout {
  editorialQuote,
  photoTopStory,
  splitMemory,
  fullPhotoCaption,
  letterNote,
  chapterSpotlight;

  String get label {
    switch (this) {
      case MiniBookPageLayout.editorialQuote:
        return 'Story Quote';
      case MiniBookPageLayout.photoTopStory:
        return 'Photo + Story';
      case MiniBookPageLayout.splitMemory:
        return 'Split Frame';
      case MiniBookPageLayout.fullPhotoCaption:
        return 'Photo Feature';
      case MiniBookPageLayout.letterNote:
        return 'Diary Note';
      case MiniBookPageLayout.chapterSpotlight:
        return 'Chapter';
    }
  }
}

enum MiniBookPageBorderStyle {
  none,
  thin,
  doubleGold,
  dashedJournal,
  ornateCorners;

  String get label {
    switch (this) {
      case MiniBookPageBorderStyle.none:
        return 'Clean';
      case MiniBookPageBorderStyle.thin:
        return 'Fine Line';
      case MiniBookPageBorderStyle.doubleGold:
        return 'Double Frame';
      case MiniBookPageBorderStyle.dashedJournal:
        return 'Stitched';
      case MiniBookPageBorderStyle.ornateCorners:
        return 'Corner Foil';
    }
  }
}

class MiniBookCoverConfig {
  final String title;
  final String subtitle;
  final String dedication;
  final String badgeEmoji;
  final MiniBookCoverStyle coverStyle;
  final List<int> themeColors;
  final int textColor;
  final int accentColor;
  final String fontFamily;
  final String? imagePath;

  const MiniBookCoverConfig({
    this.title = 'Our Little Book',
    this.subtitle = 'Moments stitched together with love',
    this.dedication = 'Made with love on Lovio',
    this.badgeEmoji = '📖',
    this.coverStyle = MiniBookCoverStyle.leatherFoil,
    this.themeColors = const [0xFF831843, 0xFFDB2777],
    this.textColor = 0xFFFFFFFF,
    this.accentColor = 0xFFFDE68A,
    this.fontFamily = 'Playfair Display',
    this.imagePath,
  });

  MiniBookCoverConfig copyWith({
    String? title,
    String? subtitle,
    String? dedication,
    String? badgeEmoji,
    MiniBookCoverStyle? coverStyle,
    List<int>? themeColors,
    int? textColor,
    int? accentColor,
    String? fontFamily,
    String? imagePath,
    bool clearImagePath = false,
  }) {
    return MiniBookCoverConfig(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      dedication: dedication ?? this.dedication,
      badgeEmoji: badgeEmoji ?? this.badgeEmoji,
      coverStyle: coverStyle ?? this.coverStyle,
      themeColors: themeColors ?? this.themeColors,
      textColor: textColor ?? this.textColor,
      accentColor: accentColor ?? this.accentColor,
      fontFamily: fontFamily ?? this.fontFamily,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'subtitle': subtitle,
      'dedication': dedication,
      'badgeEmoji': badgeEmoji,
      'coverStyle': coverStyle.name,
      'themeColors': themeColors,
      'textColor': textColor,
      'accentColor': accentColor,
      'fontFamily': fontFamily,
      'imagePath': imagePath,
    };
  }

  factory MiniBookCoverConfig.fromJson(Map<String, dynamic> json) {
    return MiniBookCoverConfig(
      title: (json['title'] as String?) ?? 'Our Little Book',
      subtitle: (json['subtitle'] as String?) ?? '',
      dedication: (json['dedication'] as String?) ?? '',
      badgeEmoji: (json['badgeEmoji'] as String?) ?? '📖',
      coverStyle: MiniBookCoverStyle.values.firstWhere(
        (e) => e.name == json['coverStyle'],
        orElse: () => MiniBookCoverStyle.leatherFoil,
      ),
      themeColors: (json['themeColors'] as List?)
              ?.whereType<num>()
              .map((n) => n.toInt())
              .toList() ??
          const [0xFF831843, 0xFFDB2777],
      textColor: (json['textColor'] as num?)?.toInt() ?? 0xFFFFFFFF,
      accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xFFFDE68A,
      fontFamily: (json['fontFamily'] as String?) ?? 'Playfair Display',
      imagePath: json['imagePath'] as String?,
    );
  }
}

class MiniBookBackCoverConfig {
  final String headline;
  final String blurb;
  final String signature;
  final String badgeEmoji;
  final MiniBookCoverStyle coverStyle;
  final List<int> themeColors;
  final int textColor;
  final int accentColor;
  final String fontFamily;

  const MiniBookBackCoverConfig({
    this.headline = 'Always Yours',
    this.blurb =
        'Thank you for turning every ordinary page of life into a chapter worth keeping forever.',
    this.signature = 'With all my heart ❤️',
    this.badgeEmoji = '📖',
    this.coverStyle = MiniBookCoverStyle.leatherFoil,
    this.themeColors = const [0xFF831843, 0xFFDB2777],
    this.textColor = 0xFFFFFFFF,
    this.accentColor = 0xFFFDE68A,
    this.fontFamily = 'Playfair Display',
  });

  MiniBookBackCoverConfig copyWith({
    String? headline,
    String? blurb,
    String? signature,
    String? badgeEmoji,
    MiniBookCoverStyle? coverStyle,
    List<int>? themeColors,
    int? textColor,
    int? accentColor,
    String? fontFamily,
  }) {
    return MiniBookBackCoverConfig(
      headline: headline ?? this.headline,
      blurb: blurb ?? this.blurb,
      signature: signature ?? this.signature,
      badgeEmoji: badgeEmoji ?? this.badgeEmoji,
      coverStyle: coverStyle ?? this.coverStyle,
      themeColors: themeColors ?? this.themeColors,
      textColor: textColor ?? this.textColor,
      accentColor: accentColor ?? this.accentColor,
      fontFamily: fontFamily ?? this.fontFamily,
    );
  }

  /// Synchronizes visual identity from [front] while preserving back cover copy.
  MiniBookBackCoverConfig syncedWithFrontCover(MiniBookCoverConfig front) {
    return copyWith(
      themeColors: List<int>.from(front.themeColors),
      coverStyle: front.coverStyle,
      textColor: front.textColor,
      accentColor: front.accentColor,
      fontFamily: front.fontFamily,
      badgeEmoji: front.badgeEmoji,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'headline': headline,
      'blurb': blurb,
      'signature': signature,
      'badgeEmoji': badgeEmoji,
      'coverStyle': coverStyle.name,
      'themeColors': themeColors,
      'textColor': textColor,
      'accentColor': accentColor,
      'fontFamily': fontFamily,
    };
  }

  factory MiniBookBackCoverConfig.fromJson(Map<String, dynamic> json) {
    return MiniBookBackCoverConfig(
      headline: (json['headline'] as String?) ?? 'Always Yours',
      blurb: (json['blurb'] as String?) ?? '',
      signature: (json['signature'] as String?) ?? '',
      badgeEmoji: (json['badgeEmoji'] as String?) ?? '📖',
      coverStyle: MiniBookCoverStyle.values.firstWhere(
        (e) => e.name == json['coverStyle'],
        orElse: () => MiniBookCoverStyle.leatherFoil,
      ),
      themeColors: (json['themeColors'] as List?)
              ?.whereType<num>()
              .map((n) => n.toInt())
              .toList() ??
          const [0xFF831843, 0xFFDB2777],
      textColor: (json['textColor'] as num?)?.toInt() ?? 0xFFFFFFFF,
      accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xFFFDE68A,
      fontFamily: (json['fontFamily'] as String?) ?? 'Playfair Display',
    );
  }
}

class MiniBookPage {
  final String id;
  final String heading;
  final String body;
  final String caption;
  final MiniBookPageLayout layout;
  final String? imagePath;
  final List<int> backgroundColors;
  final int textColor;
  final int accentColor;
  final String fontFamily;
  final double fontSize;
  final String textAlign;
  final double letterSpacing;
  final double lineHeight;
  final bool isBold;
  final bool isItalic;
  final MiniBookPageBorderStyle borderStyle;
  final int borderColor;
  final double borderWidth;
  final PageBackgroundConfig? backgroundConfig;
  final List<PageElementModel> elements;

  const MiniBookPage({
    required this.id,
    this.heading = 'Chapter One',
    this.body = 'Write a cherished memory or story for this page...',
    this.caption = 'Page note',
    this.layout = MiniBookPageLayout.editorialQuote,
    this.imagePath,
    this.backgroundColors = const [0xFFFFFBF7, 0xFFFDF2F8],
    this.textColor = 0xFF1E1B2E,
    this.accentColor = 0xFFBE185D,
    this.fontFamily = 'Playfair Display',
    this.fontSize = 15.5,
    this.textAlign = 'center',
    this.letterSpacing = 0.2,
    this.lineHeight = 1.48,
    this.isBold = false,
    this.isItalic = false,
    this.borderStyle = MiniBookPageBorderStyle.none,
    this.borderColor = 0xFFBE185D,
    this.borderWidth = 1.5,
    this.backgroundConfig,
    this.elements = const [],
  });

  MiniBookPage copyWith({
    String? id,
    String? heading,
    String? body,
    String? caption,
    MiniBookPageLayout? layout,
    String? imagePath,
    bool clearImagePath = false,
    List<int>? backgroundColors,
    int? textColor,
    int? accentColor,
    String? fontFamily,
    double? fontSize,
    String? textAlign,
    double? letterSpacing,
    double? lineHeight,
    bool? isBold,
    bool? isItalic,
    MiniBookPageBorderStyle? borderStyle,
    int? borderColor,
    double? borderWidth,
    PageBackgroundConfig? backgroundConfig,
    bool clearBackgroundConfig = false,
    List<PageElementModel>? elements,
  }) {
    return MiniBookPage(
      id: id ?? this.id,
      heading: heading ?? this.heading,
      body: body ?? this.body,
      caption: caption ?? this.caption,
      layout: layout ?? this.layout,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      backgroundColors: backgroundColors ?? this.backgroundColors,
      textColor: textColor ?? this.textColor,
      accentColor: accentColor ?? this.accentColor,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      textAlign: textAlign ?? this.textAlign,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      lineHeight: lineHeight ?? this.lineHeight,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      borderStyle: borderStyle ?? this.borderStyle,
      borderColor: borderColor ?? this.borderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      backgroundConfig: clearBackgroundConfig
          ? null
          : (backgroundConfig ?? this.backgroundConfig),
      elements: elements ?? this.elements,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'heading': heading,
      'body': body,
      'caption': caption,
      'layout': layout.name,
      'imagePath': imagePath,
      'backgroundColors': backgroundColors,
      'textColor': textColor,
      'accentColor': accentColor,
      'fontFamily': fontFamily,
      'fontSize': fontSize,
      'textAlign': textAlign,
      'letterSpacing': letterSpacing,
      'lineHeight': lineHeight,
      'isBold': isBold,
      'isItalic': isItalic,
      'borderStyle': borderStyle.name,
      'borderColor': borderColor,
      'borderWidth': borderWidth,
      'backgroundConfig': backgroundConfig?.toJson(),
      'elements': elements.map((e) => e.toJson()).toList(),
    };
  }

  factory MiniBookPage.fromJson(Map<String, dynamic> json) {
    final rawElements = (json['elements'] as List?) ?? const [];
    return MiniBookPage(
      id: (json['id'] as String?) ?? 'pg_1',
      heading: (json['heading'] as String?) ?? 'Chapter',
      body: (json['body'] as String?) ?? '',
      caption: (json['caption'] as String?) ?? '',
      layout: MiniBookPageLayout.values.firstWhere(
        (e) => e.name == json['layout'],
        orElse: () => MiniBookPageLayout.editorialQuote,
      ),
      imagePath: json['imagePath'] as String?,
      backgroundColors: (json['backgroundColors'] as List?)
              ?.whereType<num>()
              .map((n) => n.toInt())
              .toList() ??
          const [0xFFFFFBF7, 0xFFFDF2F8],
      textColor: (json['textColor'] as num?)?.toInt() ?? 0xFF1E1B2E,
      accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xFFBE185D,
      fontFamily: (json['fontFamily'] as String?) ?? 'Playfair Display',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 15.5,
      textAlign: (json['textAlign'] as String?) ?? 'center',
      letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.2,
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.48,
      isBold: (json['isBold'] as bool?) ?? false,
      isItalic: (json['isItalic'] as bool?) ?? false,
      borderStyle: MiniBookPageBorderStyle.values.firstWhere(
        (e) => e.name == json['borderStyle'],
        orElse: () => MiniBookPageBorderStyle.none,
      ),
      borderColor: (json['borderColor'] as num?)?.toInt() ?? 0xFFBE185D,
      borderWidth: (json['borderWidth'] as num?)?.toDouble() ?? 1.5,
      backgroundConfig: json['backgroundConfig'] is Map<String, dynamic>
          ? PageBackgroundConfig.fromJson(
              json['backgroundConfig'] as Map<String, dynamic>,
            )
          : null,
      elements: rawElements
          .whereType<Map<String, dynamic>>()
          .map(PageElementModel.fromJson)
          .toList(),
    );
  }
}

class MiniBookDocument {
  final String id;
  final String title;
  final MiniBookCategory category;
  final String templateId;
  final String shareToken;
  final MiniBookCoverConfig frontCover;
  final List<MiniBookPage> pages;
  final MiniBookBackCoverConfig backCover;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MiniBookDocument({
    required this.id,
    required this.title,
    this.category = MiniBookCategory.loveStory,
    this.templateId = 'love_story',
    required this.shareToken,
    required this.frontCover,
    required this.pages,
    required this.backCover,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Total interactive spreads: Front Cover (0), Inner Pages (1..pages.length), Back Cover (pages.length + 1)
  int get totalSpreads => pages.length + 2;

  MiniBookDocument copyWith({
    String? id,
    String? title,
    MiniBookCategory? category,
    String? templateId,
    String? shareToken,
    MiniBookCoverConfig? frontCover,
    List<MiniBookPage>? pages,
    MiniBookBackCoverConfig? backCover,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MiniBookDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      templateId: templateId ?? this.templateId,
      shareToken: shareToken ?? this.shareToken,
      frontCover: frontCover ?? this.frontCover,
      pages: pages ?? this.pages,
      backCover: backCover ?? this.backCover,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'kind': 'miniBook',
      'id': id,
      'title': title,
      'category': category.name,
      'templateId': templateId,
      'shareToken': shareToken,
      'isShareable': true,
      'frontCover': frontCover.toJson(),
      'pages': pages.map((p) => p.toJson()).toList(),
      'backCover': backCover.toJson(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory MiniBookDocument.fromJson(Map<String, dynamic> json) {
    final rawPages = (json['pages'] as List?) ?? const [];
    final front = json['frontCover'] is Map<String, dynamic>
        ? MiniBookCoverConfig.fromJson(
            json['frontCover'] as Map<String, dynamic>,
          )
        : const MiniBookCoverConfig();
    final rawBack = json['backCover'] is Map<String, dynamic>
        ? MiniBookBackCoverConfig.fromJson(
            json['backCover'] as Map<String, dynamic>,
          )
        : const MiniBookBackCoverConfig();
    return MiniBookDocument(
      id: (json['id'] as String?) ?? 'book_1',
      title: (json['title'] as String?) ?? 'My Mini Book',
      category: MiniBookCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => MiniBookCategory.loveStory,
      ),
      templateId: (json['templateId'] as String?) ?? 'love_story',
      shareToken: (json['shareToken'] as String?) ?? 'book_token',
      frontCover: front,
      pages: rawPages
          .whereType<Map<String, dynamic>>()
          .map(MiniBookPage.fromJson)
          .toList(),
      backCover: rawBack,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }
}
