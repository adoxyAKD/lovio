import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';
import '../widgets/creation_step_indicator.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/lovio_modern_sheet.dart';
import '../widgets/surprise_opening_view.dart';
import '../widgets/surprise_style_selector.dart';

enum _SurpriseTab { text, theme, object, motion, effects, button }

class _SurpriseThemePreset {
  final String id;
  final String label;
  final List<int> gradient;
  final int buttonColor;

  const _SurpriseThemePreset({
    required this.id,
    required this.label,
    required this.gradient,
    required this.buttonColor,
  });
}

/// STEP 2: 50/50 Surprise Studio
/// Top 50%: Live interactive surprise preview with optional full-screen expand.
/// Bottom 50%: Categorized, touch-friendly customization controls.
class SurpriseCustomizationScreen extends ConsumerStatefulWidget {
  final bool initialStepOne;

  const SurpriseCustomizationScreen({
    super.key,
    this.initialStepOne = false,
  });

  @override
  ConsumerState<SurpriseCustomizationScreen> createState() =>
      _SurpriseCustomizationScreenState();
}

class _SurpriseCustomizationScreenState
    extends ConsumerState<SurpriseCustomizationScreen> {
  static const List<_SurpriseThemePreset> _themePresets = [
    _SurpriseThemePreset(
      id: 'romanticGlow',
      label: 'Romantic Rose',
      gradient: [0xFF2D0A22, 0xFF4C0D38],
      buttonColor: 0xFFFF4B8B,
    ),
    _SurpriseThemePreset(
      id: 'midnightDream',
      label: 'Midnight Sky',
      gradient: [0xFF0A0F2C, 0xFF1E1B4B],
      buttonColor: 0xFF38BDF8,
    ),
    _SurpriseThemePreset(
      id: 'royalVelvet',
      label: 'Royal Velvet',
      gradient: [0xFF1F0933, 0xFF3B0764],
      buttonColor: 0xFFF59E0B,
    ),
    _SurpriseThemePreset(
      id: 'birthdayPop',
      label: 'Celebration',
      gradient: [0xFF3F1336, 0xFF6D1D5A],
      buttonColor: 0xFFEC4899,
    ),
    _SurpriseThemePreset(
      id: 'goldenLuxury',
      label: 'Warm Gold',
      gradient: [0xFF1E150B, 0xFF422006],
      buttonColor: 0xFFFBBF24,
    ),
    _SurpriseThemePreset(
      id: 'pastelMist',
      label: 'Soft Iris',
      gradient: [0xFF361F3E, 0xFF1D3557],
      buttonColor: 0xFFA855F7,
    ),
  ];

  static const List<int> _solidColors = [
    0xFF120B1C,
    0xFF0C142B,
    0xFF2D091D,
    0xFF09241D,
    0xFF1F160A,
    0xFF18181B,
  ];

  static const List<int> _textColors = [
    0xFFFFFFFF,
    0xFFFFD6E0,
    0xFFFDE68A,
    0xFFBAE6FD,
    0xFFFBCFE8,
    0xFFFED7AA,
  ];

  static const List<int> _buttonColors = [
    0xFFFF4B8B,
    0xFF8B5CF6,
    0xFFF59E0B,
    0xFF38BDF8,
    0xFFE11D48,
    0xFF10B981,
  ];

  static const List<String> _fonts = [
    'Playfair Display',
    'Plus Jakarta Sans',
    'Dancing Script',
    'Lora',
    'Poppins',
  ];

  static const List<(String label, String text)> _introSuggestions = [
    ('Romantic Note', 'A little surprise made with love just for you ❤️'),
    ('Mystery Reveal', 'Close your eyes — a special moment awaits ✨'),
    ('Birthday Wish', 'Happy Birthday! Make a wish & unwrap 🎂'),
  ];

  static const List<String> _buttonSuggestions = [
    'Open Surprise',
    'Reveal Gift',
    'Tap to Open',
    'Unlock Note',
  ];

  _SurpriseTab _activeTab = _SurpriseTab.text;
  bool _isPreviewExpanded = false;
  int _previewSeed = 0;

  late final TextEditingController _introController;
  late final TextEditingController _buttonController;

  @override
  void initState() {
    super.initState();
    final doc = ref.read(pageEditorProvider).document;
    _introController = TextEditingController(text: doc.openingIntroText);
    _buttonController =
        TextEditingController(text: doc.surpriseConfig.buttonText);
  }

  @override
  void dispose() {
    _introController.dispose();
    _buttonController.dispose();
    super.dispose();
  }

  Future<void> _pickSurpriseBackgroundPhoto(PageDocument doc) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1400,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        HapticFeedback.lightImpact();
        ref.read(pageEditorProvider.notifier).updateSurpriseConfig(
              doc.surpriseConfig.copyWith(backgroundImagePath: picked.path),
            );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  void _syncControllersFromDoc(PageDocument doc) {
    if (_introController.text != doc.openingIntroText) {
      _introController.text = doc.openingIntroText;
    }
    if (_buttonController.text != doc.surpriseConfig.buttonText) {
      _buttonController.text = doc.surpriseConfig.buttonText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final editorState = ref.watch(pageEditorProvider);
    final doc = editorState.document;
    final notifier = ref.read(pageEditorProvider.notifier);

    if (_isPreviewExpanded) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: SurpriseOpeningView(
                key: ValueKey<int>(_previewSeed),
                document: doc,
                isEmbeddedPreview: true,
                onRevealed: () => setState(() => _previewSeed++),
                onBack: () => setState(() => _isPreviewExpanded = false),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              right: 16,
              child: AnimatedPressable(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isPreviewExpanded = false);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.35)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fullscreen_exit_rounded,
                          color: Colors.white, size: 17),
                      SizedBox(width: 5),
                      Text(
                        'Collapse',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: lovio.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isKeyboardOpen =
                MediaQuery.of(context).viewInsets.bottom > 100;
            final isSmallScreen = constraints.maxHeight < 620;
            final previewFlex = isKeyboardOpen ? 3 : 5;
            final controlsFlex = isKeyboardOpen ? 7 : 5;

            return Column(
              children: [
                // 1. Clean Top Header
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    isSmallScreen ? 4 : 6,
                    12,
                    isSmallScreen ? 4 : 6,
                  ),
                  child: Row(
                    children: [
                      _CircleHeaderBtn(
                        icon: Icons.arrow_back_ios_new_rounded,
                        tooltip: 'Back',
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.push(AppRoutes.create);
                          }
                        },
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Customize Surprise',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: isSmallScreen ? 15.5 : 17.5,
                            fontWeight: FontWeight.w700,
                            color: lovio.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      _CircleHeaderBtn(
                        icon: Icons.undo_rounded,
                        tooltip: 'Undo',
                        onPressed: editorState.canUndo
                            ? () {
                                notifier.undo();
                                _syncControllersFromDoc(
                                    ref.read(pageEditorProvider).document);
                              }
                            : null,
                      ),
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Reset Surprise Settings',
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            notifier.resetSurpriseConfig();
                            _syncControllersFromDoc(
                                ref.read(pageEditorProvider).document);
                          },
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: lovio.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: lovio.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.restart_alt_rounded,
                                    size: 16, color: lovio.textSecondary),
                                const SizedBox(width: 4),
                                Text(
                                  'Reset',
                                  style: TextStyle(
                                    color: lovio.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedPressable(
                        onPressed: () {
                          if (widget.initialStepOne) {
                            context.push(AppRoutes.createPageWrite);
                          } else {
                            context.push(AppRoutes.createPageCompletePreview);
                          }
                        },
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            gradient: lovio.primaryGradient,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: lovio.glow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!widget.initialStepOne) ...[
                                const Icon(Icons.play_arrow_rounded,
                                    color: Colors.white, size: 17),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                widget.initialStepOne ? 'Next Step' : 'Preview',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (widget.initialStepOne) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.arrow_forward_rounded,
                                    color: Colors.white, size: 15),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (!isKeyboardOpen)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        12, 0, 12, isSmallScreen ? 4 : 6),
                    child: CreationStepIndicator(
                      currentStep: widget.initialStepOne ? 1 : 2,
                      hasSurpriseIntro: true,
                      compact: true,
                    ),
                  ),

                // 2. TOP 50% — Live Interactive Surprise Preview
                Expanded(
                  flex: previewFlex,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 0.85,
                        colors: [
                          lovio.accent.withOpacity(0.11),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      isSmallScreen ? 2 : 4,
                      16,
                      isSmallScreen ? 4 : 8,
                    ),
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 360 / 560,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              ...AppShadows.floating,
                              BoxShadow(
                                color: lovio.accent.withOpacity(0.18),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                            border: Border.all(
                              color: Colors.white.withOpacity(0.55),
                              width: 1.6,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              RepaintBoundary(
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: 360,
                                    height: 560,
                                    child: SurpriseOpeningView(
                                      key: ValueKey<int>(_previewSeed),
                                      document: doc,
                                      isEmbeddedPreview: true,
                                      onRevealed: () =>
                                          setState(() => _previewSeed++),
                                      onBack: () {},
                                    ),
                                  ),
                                ),
                              ),
                              // Quick Replay & Expand overlay controls (distinct labeled pills)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _PreviewOverlayPillBtn(
                                      icon: Icons.replay_rounded,
                                      label: 'Replay',
                                      tooltip: 'Replay Surprise',
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() => _previewSeed++);
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    _PreviewOverlayIconBtn(
                                      icon: Icons.fullscreen_rounded,
                                      tooltip: 'Full Screen',
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(
                                            () => _isPreviewExpanded = true);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. BOTTOM 50% — Organized Customization Controls
                Expanded(
                  flex: controlsFlex,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          lovio.surface,
                          Color.lerp(lovio.surface, lovio.background, 0.35) ??
                              lovio.surface,
                        ],
                      ),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(30)),
                      boxShadow: [
                        ...AppShadows.floating,
                        BoxShadow(
                          color: lovio.accent.withOpacity(0.07),
                          blurRadius: 24,
                          offset: const Offset(0, -4),
                        ),
                      ],
                      border: Border(
                        top: BorderSide(
                          color: Colors.white.withOpacity(0.75),
                          width: 1.2,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        Container(
                          width: 36,
                          height: 3.5,
                          decoration: BoxDecoration(
                            color: lovio.border.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        // Category Selector Strip
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _tabPill(_SurpriseTab.text,
                                    Icons.text_fields_rounded, 'Text', lovio),
                                _tabPill(_SurpriseTab.theme,
                                    Icons.palette_rounded, 'Theme', lovio),
                                _tabPill(_SurpriseTab.object,
                                    Icons.view_in_ar_rounded, 'Object', lovio),
                                _tabPill(
                                    _SurpriseTab.motion,
                                    Icons.motion_photos_on_rounded,
                                    'Motion',
                                    lovio),
                                _tabPill(_SurpriseTab.effects,
                                    Icons.auto_awesome_rounded, 'Effects', lovio),
                                _tabPill(_SurpriseTab.button,
                                    Icons.touch_app_rounded, 'Button', lovio),
                              ],
                            ),
                          ),
                        ),
                        Divider(
                            height: 1, color: lovio.border.withOpacity(0.65)),

                        // Scrollable Active Settings Area
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: _buildActivePanel(doc, notifier, lovio),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _tabPill(
      _SurpriseTab tab, IconData icon, String label, LovioColors lovio) {
    final selected = _activeTab == tab;
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: AnimatedPressable(
        onPressed: () {
          HapticFeedback.selectionClick();
          setState(() => _activeTab = tab);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 7),
          decoration: BoxDecoration(
            gradient: selected ? lovio.primaryGradient : null,
            color: selected ? null : lovio.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Colors.transparent : lovio.border,
            ),
            boxShadow: selected ? lovio.glow : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14,
                  color: selected ? Colors.white : lovio.textSecondary),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : lovio.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivePanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    switch (_activeTab) {
      case _SurpriseTab.text:
        return _buildTextPanel(doc, notifier, lovio);
      case _SurpriseTab.theme:
        return _buildThemePanel(doc, notifier, lovio);
      case _SurpriseTab.object:
        return _buildObjectPanel(doc, notifier, lovio);
      case _SurpriseTab.motion:
        return _buildMotionPanel(doc, notifier, lovio);
      case _SurpriseTab.effects:
        return _buildEffectsPanel(doc, notifier, lovio);
      case _SurpriseTab.button:
        return _buildButtonPanel(doc, notifier, lovio);
    }
  }

  // 1. Intro Text & Styling
  Widget _buildTextPanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    final sc = doc.surpriseConfig;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Occasion', lovio),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: CardOccasion.values.map((occ) {
              final sel = occ == doc.occasion;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: LovioStudioPill(
                  label: '${occ.emoji} ${occ.label}',
                  selected: sel,
                  onTap: () => notifier.setOccasion(occ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _introController,
          maxLength: 180,
          maxLines: 2,
          style: TextStyle(fontSize: 13, color: lovio.textPrimary),
          decoration: InputDecoration(
            labelText: 'Opening Message',
            hintText: 'Write a short intro before the reveal...',
            filled: true,
            fillColor: lovio.background,
            counterText: '',
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: lovio.border),
            ),
            suffixIcon: _introController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 17),
                    onPressed: () {
                      _introController.clear();
                      notifier.setOpeningScreenConfig(introText: '');
                    },
                  )
                : null,
          ),
          onChanged: (val) => notifier.setOpeningScreenConfig(
            introText: val,
            pushHistory: false,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _introSuggestions.map((item) {
              final isSelected = _introController.text.trim() == item.$2;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _introController.text = item.$2;
                    notifier.setOpeningScreenConfig(introText: item.$2);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                      gradient: isSelected ? lovio.primaryGradient : null,
                      color: isSelected ? null : lovio.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? Colors.transparent : lovio.border,
                      ),
                    ),
                    child: Text(
                      item.$1,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : lovio.textPrimary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        _sectionLabel('Typography & Color', lovio),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _fonts.map((font) {
              final sel = doc.openingFontFamily == font;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: LovioStudioPill(
                  label: font,
                  textStyle: CardCanvasSpec.resolveGoogleFontStyle(font)
                      .copyWith(fontSize: 12.5),
                  selected: sel,
                  onTap: () => notifier.setOpeningScreenConfig(fontFamily: font),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),
        _sliderRow(
          label: 'Size',
          valueText: '${sc.introFontSize.round()}',
          value: sc.introFontSize.clamp(14.0, 30.0),
          min: 14.0,
          max: 30.0,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(introFontSize: v),
            pushHistory: false,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ..._textColors.map((c) {
              final sel = doc.openingTextColor == c;
              return GestureDetector(
                onTap: () => notifier.setOpeningScreenConfig(textColor: c),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: sel ? lovio.accent : lovio.border,
                      width: sel ? 2.4 : 1,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(width: 6),
            for (final a in const ['left', 'center', 'right'])
              LovioStudioPill(
                label: a[0].toUpperCase() + a.substring(1),
                selected: doc.openingTextAlign == a,
                onTap: () => notifier.setOpeningScreenConfig(textAlign: a),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _sectionLabel('Position & Text Motion', lovio),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final pos in const [
              ('top', 'Top'),
              ('center', 'Middle'),
              ('bottom', 'Bottom'),
            ])
              LovioStudioPill(
                label: pos.$2,
                selected: sc.introTextPosition == pos.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(introTextPosition: pos.$1),
                ),
              ),
            for (final anim in const [
              ('fadeIn', 'Fade'),
              ('pulseGlow', 'Pulse'),
              ('float', 'Float'),
              ('none', 'Still'),
            ])
              LovioStudioPill(
                label: anim.$2,
                selected: sc.introTextAnimation == anim.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(introTextAnimation: anim.$1),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // 2. Background & Theme
  Widget _buildThemePanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    final sc = doc.surpriseConfig;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Backdrop Presets', lovio),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _themePresets.map((preset) {
              final sel = sc.themePresetId == preset.id &&
                  sc.backgroundType == 'gradient';
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: AnimatedPressable(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    notifier.updateSurpriseConfig(
                      sc.copyWith(
                        themePresetId: preset.id,
                        backgroundType: 'gradient',
                        gradientColors: preset.gradient,
                        buttonColor: preset.buttonColor,
                      ),
                    );
                  },
                  child: Container(
                    width: 88,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: preset.gradient.map((c) => Color(c)).toList(),
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: sel ? Colors.white : lovio.border,
                        width: sel ? 2.2 : 1,
                      ),
                    ),
                    child: Text(
                      preset.label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        _sectionLabel('Solid Color & Photo', lovio),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _solidColors.map((c) {
                    final sel = sc.backgroundType == 'solid' &&
                        sc.backgroundColor == c;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => notifier.updateSurpriseConfig(
                          sc.copyWith(
                            themePresetId: 'custom',
                            backgroundType: 'solid',
                            backgroundColor: c,
                          ),
                        ),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? lovio.accent : Colors.white54,
                              width: sel ? 2.4 : 1,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _pickSurpriseBackgroundPhoto(doc),
              icon: const Icon(Icons.photo_library_rounded, size: 15),
              label: Text(sc.hasBackgroundImage ? 'Replace' : 'Photo',
                  style: const TextStyle(fontSize: 11.5)),
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
            ),
            if (sc.hasBackgroundImage) ...[
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                tooltip: 'Remove Photo',
                visualDensity: VisualDensity.compact,
                onPressed: () => notifier.updateSurpriseConfig(
                  sc.copyWith(clearBackgroundImage: true),
                ),
              ),
            ],
          ],
        ),
        if (sc.hasBackgroundImage) ...[
          const SizedBox(height: 8),
          _sliderRow(
            label: 'Opacity',
            valueText: '${(sc.backgroundImageOpacity * 100).round()}%',
            value: sc.backgroundImageOpacity.clamp(0.1, 1.0),
            min: 0.1,
            max: 1.0,
            lovio: lovio,
            onChanged: (v) => notifier.updateSurpriseConfig(
              sc.copyWith(backgroundImageOpacity: v),
              pushHistory: false,
            ),
          ),
          _sliderRow(
            label: 'Blur',
            valueText: sc.backgroundBlur.toStringAsFixed(0),
            value: sc.backgroundBlur.clamp(0.0, 20.0),
            min: 0.0,
            max: 20.0,
            lovio: lovio,
            onChanged: (v) => notifier.updateSurpriseConfig(
              sc.copyWith(backgroundBlur: v),
              pushHistory: false,
            ),
          ),
        ],
      ],
    );
  }

  // 3. Surprise Object Selection & Sizing
  Widget _buildObjectPanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    final sc = doc.surpriseConfig;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Object (${doc.openingStyle.label})', lovio),
        const SizedBox(height: 8),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: OpeningRevealStyle.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final style = OpeningRevealStyle.values[idx];
              final sel = style == doc.openingStyle;
              final meta = OpeningStyleVisualMeta.of(style);

              return AnimatedPressable(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  notifier.setOpeningStyle(style);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 96,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: sel
                        ? meta.primary.withOpacity(0.14)
                        : lovio.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: sel ? meta.primary : lovio.border,
                      width: sel ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SurpriseStyleMiniPreview(
                        style: style,
                        size: 42,
                        isSelected: sel,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        style.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                          color: sel ? meta.primary : lovio.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        _sliderRow(
          label: 'Scale',
          valueText: '${(sc.objectScale * 100).round()}%',
          value: sc.objectScale.clamp(0.75, 1.25),
          min: 0.75,
          max: 1.25,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(objectScale: v),
            pushHistory: false,
          ),
        ),
        _sliderRow(
          label: 'Position Y',
          valueText: sc.objectOffsetY.round().toString(),
          value: sc.objectOffsetY.clamp(-32.0, 32.0),
          min: -32.0,
          max: 32.0,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(objectOffsetY: v),
            pushHistory: false,
          ),
        ),
      ],
    );
  }

  // 4. Object Animation & Reveal Transition
  Widget _buildMotionPanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    final sc = doc.surpriseConfig;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Idle Motion', lovio),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in const [
              ('floatBreath', 'Levitate'),
              ('gentleBounce', 'Bounce'),
              ('pulseGlow', 'Pulse'),
              ('sway', 'Sway'),
              ('none', 'Still'),
            ])
              LovioStudioPill(
                label: item.$2,
                selected: sc.idleAnimation == item.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(idleAnimation: item.$1),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _sliderRow(
          label: 'Speed',
          valueText: '${sc.animationSpeed.toStringAsFixed(1)}x',
          value: sc.animationSpeed.clamp(0.6, 1.6),
          min: 0.6,
          max: 1.6,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(animationSpeed: v),
            pushHistory: false,
          ),
        ),
        const SizedBox(height: 8),
        _sectionLabel('Open Transition', lovio),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final tr in const [
              ('slowMotionBloom', 'Slow Bloom'),
              ('cinematicFade', 'Fade'),
              ('curtainPart', 'Unveil'),
              ('sparkleBurst', 'Burst'),
            ])
              LovioStudioPill(
                label: tr.$2,
                selected: sc.revealTransition == tr.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(revealTransition: tr.$1),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // 5. Visual Effects (Glow & Ambient Particles)
  Widget _buildEffectsPanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    final sc = doc.surpriseConfig;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sliderRow(
          label: 'Glow Aura',
          valueText: '${(sc.glowIntensity * 100).round()}%',
          value: sc.glowIntensity.clamp(0.0, 1.0),
          min: 0.0,
          max: 1.0,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(glowIntensity: v),
            pushHistory: false,
          ),
        ),
        const SizedBox(height: 8),
        _sectionLabel('Particles', lovio),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: BackgroundAnimationEffect.values.map((fx) {
            final sel = sc.particleEffect == fx;
            return LovioStudioPill(
              label: fx.label,
              selected: sel,
              onTap: () => notifier.updateSurpriseConfig(
                sc.copyWith(particleEffect: fx),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // 6. Reveal Button Customization
  Widget _buildButtonPanel(
      PageDocument doc, PageEditorNotifier notifier, LovioColors lovio) {
    final sc = doc.surpriseConfig;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _buttonController,
          maxLength: 36,
          style: TextStyle(fontSize: 13, color: lovio.textPrimary),
          decoration: InputDecoration(
            labelText: 'Button Label',
            hintText: doc.occasion.defaultRevealButtonText,
            filled: true,
            fillColor: lovio.background,
            counterText: '',
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: lovio.border),
            ),
          ),
          onChanged: (val) => notifier.updateSurpriseConfig(
            sc.copyWith(buttonText: val),
            pushHistory: false,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _buttonSuggestions.map((label) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: LovioStudioPill(
                  label: label,
                  selected: _buttonController.text.trim() == label,
                  onTap: () {
                    _buttonController.text = label;
                    notifier.updateSurpriseConfig(
                        sc.copyWith(buttonText: label));
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        _sectionLabel('Style & Shape', lovio),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in const [
              ('gradient', 'Gradient'),
              ('glass', 'Frosted'),
              ('solid', 'Solid'),
              ('outline', 'Outline'),
            ])
              LovioStudioPill(
                label: s.$2,
                selected: sc.buttonStyle == s.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(buttonStyle: s.$1),
                ),
              ),
            for (final sh in const [
              ('pill', 'Pill'),
              ('rounded', 'Rounded'),
              ('softSquare', 'Box'),
            ])
              LovioStudioPill(
                label: sh.$2,
                selected: sc.buttonShape == sh.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(buttonShape: sh.$1),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _buttonColors.map((c) {
            final sel = sc.buttonColor == c;
            return GestureDetector(
              onTap: () =>
                  notifier.updateSurpriseConfig(sc.copyWith(buttonColor: c)),
              child: Container(
                width: 25,
                height: 25,
                decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: sel ? Colors.white : lovio.border,
                    width: sel ? 2.4 : 1,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        _sliderRow(
          label: 'Glow',
          valueText: '${(sc.buttonGlowIntensity * 100).round()}%',
          value: sc.buttonGlowIntensity.clamp(0.0, 1.0),
          min: 0.0,
          max: 1.0,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(buttonGlowIntensity: v),
            pushHistory: false,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final a in const [
              ('pulse', 'Pulse'),
              ('shimmer', 'Shimmer'),
              ('bounce', 'Bounce'),
              ('none', 'Steady'),
            ])
              LovioStudioPill(
                label: a.$2,
                selected: sc.buttonAnimation == a.$1,
                onTap: () => notifier.updateSurpriseConfig(
                  sc.copyWith(buttonAnimation: a.$1),
                ),
              ),
          ],
        ),
        _sliderRow(
          label: 'Motion',
          valueText: '${(sc.buttonAnimationIntensity * 100).round()}%',
          value: sc.buttonAnimationIntensity.clamp(0.0, 1.0),
          min: 0.0,
          max: 1.0,
          lovio: lovio,
          onChanged: (v) => notifier.updateSurpriseConfig(
            sc.copyWith(buttonAnimationIntensity: v),
            pushHistory: false,
          ),
        ),
      ],
    );
  }

  Widget _sectionLabel(String text, LovioColors lovio) {
    return Text(
      text,
      style: AppTextStyles.labelSmall(color: lovio.textSecondary)
          .copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2),
    );
  }

  Widget _sliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required LovioColors lovio,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(
            label,
            style: AppTextStyles.labelSmall(color: lovio.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: lovioModernSliderTheme(context, lovio),
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
        Container(
          width: 44,
          padding: const EdgeInsets.symmetric(vertical: 2.5, horizontal: 4),
          decoration: BoxDecoration(
            color: lovio.accent.withOpacity(0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            valueText,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelSmall(color: lovio.accent)
                .copyWith(fontWeight: FontWeight.w700, fontSize: 10.5),
          ),
        ),
      ],
    );
  }
}

class _PreviewOverlayPillBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  const _PreviewOverlayPillBtn({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.24)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13.5, color: Colors.white),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewOverlayIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _PreviewOverlayIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withOpacity(0.45),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _CircleHeaderBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _CircleHeaderBtn({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: lovio.surface,
        shape: BoxShape.circle,
        border: Border.all(color: lovio.border),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 16),
        color: onPressed != null
            ? lovio.textPrimary
            : lovio.textSecondary.withOpacity(0.35),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}
