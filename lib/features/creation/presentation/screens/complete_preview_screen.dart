import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/routes.dart';
import '../view_models/page_editor_view_model.dart';
import '../widgets/creation_step_indicator.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/page_animated_background.dart';
import '../widgets/page_save_success_dialog.dart';
import '../widgets/page_share_sheet.dart';
import '../widgets/slide_to_share_bar.dart';
import '../widgets/surprise_opening_view.dart';

/// STEP 3: Complete Preview
/// Lets the sender test the authentic end-to-end recipient experience,
/// expand/collapse Full Screen, Save to Library, Share directly, or continue.
class CompletePreviewScreen extends ConsumerStatefulWidget {
  const CompletePreviewScreen({super.key});

  @override
  ConsumerState<CompletePreviewScreen> createState() =>
      _CompletePreviewScreenState();
}

class _CompletePreviewScreenState extends ConsumerState<CompletePreviewScreen>
    with SingleTickerProviderStateMixin {
  bool _isRevealed = false;
  bool _isSavingToLibrary = false;
  bool _hasSavedToLibrary = false;
  bool _isFullScreen = false;
  bool _isShareSheetOpen = false;
  int _replaySeed = 0;

  late final AnimationController _cardRevealController;
  late final Animation<double> _cardFade;
  late final Animation<double> _cardScale;

  @override
  void initState() {
    super.initState();
    final hasSurpriseIntro =
        ref.read(pageEditorProvider).document.hasSurpriseIntro;
    _isRevealed = !hasSurpriseIntro;

    _cardRevealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
      value: _isRevealed ? 1.0 : 0.0,
    );
    _cardFade = CurvedAnimation(
      parent: _cardRevealController,
      curve: Curves.easeOutCubic,
    );
    _cardScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _cardRevealController,
        curve: Curves.easeOutCubic,
      ),
    );
    _cardRevealController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _cardRevealController.dispose();
    super.dispose();
  }

  void _onSurpriseRevealed() {
    if (!mounted) return;
    setState(() => _isRevealed = true);
    _cardRevealController.forward(from: 0.0);
  }

  void _replayCompletePreview() {
    HapticFeedback.selectionClick();
    _cardRevealController.reset();
    setState(() {
      _isRevealed = false;
      _replaySeed++;
    });
  }

  void _editAgain() {
    HapticFeedback.selectionClick();
    if (context.canPop()) {
      context.pop();
    } else {
      context.push(AppRoutes.createPageEditor);
    }
  }

  void _toggleFullScreen() {
    HapticFeedback.selectionClick();
    setState(() => _isFullScreen = !_isFullScreen);
  }

  Future<void> _openShareSheet() async {
    HapticFeedback.mediumImpact();
    if (mounted) {
      setState(() => _isShareSheetOpen = true);
    }
    await PageShareSheet.show(context);
    if (mounted) {
      setState(() => _isShareSheetOpen = false);
    }
  }

  Future<void> _saveToLibrary() async {
    if (_isSavingToLibrary) return;
    HapticFeedback.lightImpact();
    setState(() => _isSavingToLibrary = true);
    try {
      final ok =
          await ref.read(pageEditorProvider.notifier).saveToLibrary(ref);
      if (!mounted) return;
      setState(() {
        _isSavingToLibrary = false;
        if (ok) _hasSavedToLibrary = true;
      });
      if (ok) {
        PageSaveSuccessSheet.show(
          context,
          ref,
          showShareButton: false,
          onContinue: () => PageShareSheet.show(context),
          continueLabel: 'Share Card',
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save card to Library. Please try again.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSavingToLibrary = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save card to Library. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = ref.watch(pageEditorProvider.select((s) => s.document));
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Revealed Card Stage (Hidden until recipient triggers reveal)
          if (_isRevealed)
            Positioned.fill(
              child: FadeTransition(
                opacity: _cardFade,
                child: ScaleTransition(
                  scale: _cardScale,
                  child: PageAnimatedBackground(
                    config: doc.background,
                    child: AnimatedPadding(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      padding: _isFullScreen
                          ? EdgeInsets.zero
                          : EdgeInsets.only(
                              top: topPad + 114,
                              bottom: bottomPad + 86,
                            ),
                      child: InteractiveViewer(
                        minScale: 0.9,
                        maxScale: 2.5,
                        clipBehavior: Clip.none,
                        child: Center(
                          child: LovioLogicalCardLayer(
                            document: doc,
                            includeBackground: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 2. Starting Surprise Opening Experience (Only when hasSurpriseIntro is true)
          if (doc.hasSurpriseIntro &&
              (!_isRevealed || _cardRevealController.isAnimating))
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _isRevealed,
                child: AnimatedOpacity(
                  opacity: _isRevealed ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  child: SurpriseOpeningView(
                    key: ValueKey<int>(_replaySeed),
                    document: doc,
                    showBackButton: false,
                    onRevealed: _onSurpriseRevealed,
                    onBack: _editAgain,
                  ),
                ),
              ),
            ),

          // 3. Top Control Bar + Step Progress Indicator (or Collapse Button in Full-Screen)
          Positioned(
            top: topPad + 10,
            left: 16,
            right: 16,
            child: _isFullScreen
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _glassPillButton(
                        icon: Icons.fullscreen_exit_rounded,
                        label: 'Collapse',
                        onTap: _toggleFullScreen,
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          _glassPillButton(
                            icon: Icons.edit_rounded,
                            label: 'Edit Again',
                            onTap: _editAgain,
                          ),
                          if (!_isRevealed && doc.hasSurpriseIntro) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.28)),
                              ),
                              child: const Text(
                                'Step 4 / 5',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_isRevealed && doc.hasSurpriseIntro) ...[
                                      _glassPillButton(
                                        icon: Icons.replay_rounded,
                                        label: 'Replay',
                                        onTap: _replayCompletePreview,
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Tooltip(
                                      message: 'Save to Library',
                                      child: _glassPillButton(
                                        icon: _isSavingToLibrary
                                            ? Icons.hourglass_top_rounded
                                            : (_hasSavedToLibrary
                                                ? Icons.bookmark_added_rounded
                                                : Icons.bookmark_add_rounded),
                                        label: _isSavingToLibrary
                                            ? 'Saving...'
                                            : (_hasSavedToLibrary
                                                ? 'Saved'
                                                : 'Save'),
                                        onTap: _saveToLibrary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _glassIconPill(
                                      icon: Icons.fullscreen_rounded,
                                      tooltip: 'Full Screen',
                                      onTap: _toggleFullScreen,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_isRevealed || !doc.hasSurpriseIntro) ...[
                        const SizedBox(height: 8),
                        CreationStepIndicator(
                          currentStep: doc.hasSurpriseIntro
                              ? (_isShareSheetOpen ? 5 : 4)
                              : (_isShareSheetOpen ? 4 : 3),
                          hasSurpriseIntro: doc.hasSurpriseIntro,
                          darkSurface: true,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
          ),

          // 4. Subtle Bottom Vignette & Single Primary Action Once Revealed: Slide to Share
          if (_isRevealed && !_isFullScreen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(16, 20, 16, bottomPad + 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.0),
                      Colors.black.withOpacity(0.32),
                    ],
                  ),
                ),
                child: SlideToShareBar(
                  height: 54,
                  label: 'Slide to Share',
                  releaseLabel: 'Release to Share',
                  thumbIcon: Icons.ios_share_rounded,
                  onSlideComplete: _openShareSheet,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _glassPillButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Material(
          color: Colors.black.withOpacity(0.52),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.30)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: Colors.white, size: 16),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: const TextStyle(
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
      ),
    );
  }

  Widget _glassIconPill({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: Colors.black.withOpacity(0.52),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.30)),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
