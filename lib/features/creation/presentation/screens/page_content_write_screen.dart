import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../constants/page_editor_assets.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';
import '../widgets/creation_step_indicator.dart';

class PageContentWriteScreen extends ConsumerStatefulWidget {
  const PageContentWriteScreen({super.key});

  @override
  ConsumerState<PageContentWriteScreen> createState() =>
      _PageContentWriteScreenState();
}

class _PageContentWriteScreenState
    extends ConsumerState<PageContentWriteScreen>
    with SingleTickerProviderStateMixin {
  static const int _maxMessageLength = 500;
  static const int _maxTitleLength = 80;

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final FocusNode _titleFocusNode = FocusNode();
  final FocusNode _messageFocusNode = FocusNode();

  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  List<PageDocument> _drafts = [];
  PageDocument? _activeDraftDoc;
  Timer? _draftSaveDebounce;
  bool _isEditorFocused = false;
  bool _didTriggerLimitHaptic = false;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));
    _entranceController.forward();

    _titleFocusNode.addListener(_onFocusChanged);
    _messageFocusNode.addListener(_onFocusChanged);

    final activeDoc = ref.read(pageEditorProvider).document;
    if (activeDoc.writtenMessage.trim().isNotEmpty) {
      _messageController.text = activeDoc.writtenMessage.trim();
    }
    if (activeDoc.title.trim().isNotEmpty &&
        activeDoc.title != 'Cherished Moment' &&
        activeDoc.title != 'My Cherished Page' &&
        activeDoc.title != PageEditorAssets.defaultPageTitle) {
      _titleController.text = activeDoc.title.trim();
    }

    _titleController.addListener(_onTextChanged);
    _messageController.addListener(_onTextChanged);

    _refreshDrafts();
  }

  void _onFocusChanged() {
    final focused = _titleFocusNode.hasFocus || _messageFocusNode.hasFocus;
    if (focused != _isEditorFocused && mounted) {
      setState(() => _isEditorFocused = focused);
    }
  }

  void _onTextChanged() {
    final len = _messageController.text.length;
    if (len >= _maxMessageLength && !_didTriggerLimitHaptic) {
      _didTriggerLimitHaptic = true;
      HapticFeedback.selectionClick();
    } else if (len < _maxMessageLength && _didTriggerLimitHaptic) {
      _didTriggerLimitHaptic = false;
    }

    _draftSaveDebounce?.cancel();
    _draftSaveDebounce = Timer(const Duration(milliseconds: 900), () {
      _persistCurrentWriteDraft();
    });
  }

  Future<void> _persistCurrentWriteDraft() async {
    final title = _titleController.text.trim();
    final message = _messageController.text.trim();
    if (title.isEmpty && message.isEmpty) return;

    final saved = await ref.read(pageEditorProvider.notifier).saveWriteDraft(
          existingDraft: _activeDraftDoc,
          title: title,
          message: message,
        );
    if (saved != null && mounted) {
      _activeDraftDoc = saved;
      await _refreshDrafts();
    }
  }

  Future<void> _refreshDrafts() async {
    final drafts =
        await ref.read(pageEditorProvider.notifier).getAvailableDrafts();
    if (mounted) {
      setState(() => _drafts = drafts);
    }
  }

  @override
  void dispose() {
    _draftSaveDebounce?.cancel();
    _entranceController.dispose();
    _titleFocusNode.removeListener(_onFocusChanged);
    _messageFocusNode.removeListener(_onFocusChanged);
    _titleController.removeListener(_onTextChanged);
    _messageController.removeListener(_onTextChanged);
    _titleFocusNode.dispose();
    _messageFocusNode.dispose();
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _handleBack() async {
    _draftSaveDebounce?.cancel();
    await _persistCurrentWriteDraft();
    if (mounted) {
      context.pop();
    }
  }

  Future<void> _onNext() async {
    _draftSaveDebounce?.cancel();
    final title = _titleController.text.trim();
    final rawMessage = _messageController.text.trim();
    final message = rawMessage.length > _maxMessageLength
        ? rawMessage.substring(0, _maxMessageLength)
        : rawMessage;

    final notifier = ref.read(pageEditorProvider.notifier);
    if (_activeDraftDoc != null) {
      notifier.continueDraftWithContent(
        _activeDraftDoc!,
        title: title.isNotEmpty ? title : _activeDraftDoc!.title,
        message: message,
      );
    } else {
      notifier.applyContentStep(
        title: title.isNotEmpty ? title : PageEditorAssets.defaultPageTitle,
        message: message,
      );
    }

    await context.push(AppRoutes.createPageEditor);
    if (mounted) {
      await _refreshDrafts();
    }
  }

  void _applyInspiration(Map<String, String> prompt) {
    final rawBody = prompt['body'] ?? '';
    final boundedBody = rawBody.length > _maxMessageLength
        ? rawBody.substring(0, _maxMessageLength)
        : rawBody;
    final suggestedTitle = prompt['title'] ?? '';

    HapticFeedback.lightImpact();

    setState(() {
      if (_titleController.text.trim().isEmpty && suggestedTitle.isNotEmpty) {
        _titleController.text = suggestedTitle.length > _maxTitleLength
            ? suggestedTitle.substring(0, _maxTitleLength)
            : suggestedTitle;
      }
      _messageController.value = TextEditingValue(
        text: boundedBody,
        selection: TextSelection.collapsed(offset: boundedBody.length),
      );
    });

    _persistCurrentWriteDraft();
    _messageFocusNode.requestFocus();
  }

  void _loadDraftIntoEditor(PageDocument draft) {
    String messageText = draft.writtenMessage.trim();
    if (messageText.isEmpty) {
      for (final elem in draft.elements) {
        if (elem.type == PageElementType.text &&
            (elem.text?.trim().isNotEmpty ?? false)) {
          messageText = elem.text!.trim();
          break;
        }
      }
    }
    if (messageText.length > _maxMessageLength) {
      messageText = messageText.substring(0, _maxMessageLength);
    }

    final cleanTitle = (draft.title == 'Cherished Moment' ||
            draft.title == 'My Cherished Page' ||
            draft.title == PageEditorAssets.defaultPageTitle)
        ? ''
        : draft.title;

    HapticFeedback.selectionClick();

    setState(() {
      _activeDraftDoc = draft;
      _titleController.text = cleanTitle;
      _messageController.value = TextEditingValue(
        text: messageText,
        selection: TextSelection.collapsed(offset: messageText.length),
      );
    });
    _messageFocusNode.requestFocus();
  }

  Future<void> _openDraftDirectlyInStudio(PageDocument draft) async {
    ref.read(pageEditorProvider.notifier).loadDocument(draft);
    await context.push(AppRoutes.createPageEditor);
    if (mounted) {
      await _refreshDrafts();
    }
  }

  void _showInspirationSheet() {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _InspirationPickerSheet(
          prompts: PageEditorAssets.inspirationPrompts,
          onSelect: (prompt) {
            Navigator.of(sheetContext).pop();
            _applyInspiration(prompt);
          },
        );
      },
    );
  }

  Future<void> _showDraftsSheet() async {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    await _refreshDrafts();
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _UnsavedDraftsSheet(
          initialDrafts: _drafts,
          activeDraftId: _activeDraftDoc?.id,
          onContinueWriting: (draft) {
            Navigator.of(sheetContext).pop();
            _loadDraftIntoEditor(draft);
          },
          onOpenStudio: (draft) {
            Navigator.of(sheetContext).pop();
            _openDraftDirectlyInStudio(draft);
          },
          onDeleteDraft: (draft) async {
            await ref
                .read(pageEditorProvider.notifier)
                .deleteDraftById(draft.id);
            if (_activeDraftDoc?.id == draft.id) {
              _activeDraftDoc = null;
            }
            await _refreshDrafts();
            return _drafts;
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final hasSurpriseIntro = ref.watch(
      pageEditorProvider.select((s) => s.document.hasSurpriseIntro),
    );
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 100;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: lovio.background,
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                children: [
                  // Minimal Top Navigation Bar
                  _buildTopBar(lovio),

                  // Adaptive Step Progress Indicator (Step 1/4 Direct or Step 2/5 Surprise)
                  if (!isKeyboardOpen)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                      child: CreationStepIndicator(
                        currentStep: hasSurpriseIntro ? 2 : 1,
                        hasSurpriseIntro: hasSurpriseIntro,
                        compact: true,
                      ),
                    ),

                  // Spacious Distraction-Free Writing Workspace
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxHeight < 460;
                        final editorMinHeight = math.max(
                          240.0,
                          constraints.maxHeight - (isCompact ? 110.0 : 148.0),
                        );

                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            20,
                            isCompact ? 4 : 10,
                            20,
                            24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Warm, Meaningful Page Heading & Subtitle
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Words from the heart',
                                      style: GoogleFonts.playfairDisplay(
                                        fontSize: isCompact ? 23 : 27,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.4,
                                        height: 1.2,
                                        color: lovio.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Take a quiet moment to share a favorite memory, quiet gratitude, or how much they mean to you.',
                                      style: AppTextStyles.bodyMedium(
                                        color: lovio.textSecondary,
                                      ).copyWith(
                                        fontSize: 13.5,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: isCompact ? 14 : 20),

                              // Unified Distraction-Free Writing Sheet
                              _buildWritingSheet(lovio, editorMinHeight),
                            ],
                          ),
                        );
                      },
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

  Widget _buildTopBar(LovioColors lovio) {
    final hasDrafts = _drafts.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          // Back Button
          AnimatedPressable(
            onPressed: _handleBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: lovio.surface,
                shape: BoxShape.circle,
                border: Border.all(color: lovio.border),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 17,
                color: lovio.textPrimary,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              'Create Content',
              style: AppTextStyles.titleMedium(
                color: lovio.textSecondary,
              ).copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ),

          // Single Minimal Unsaved Drafts Icon
          Tooltip(
            message: 'Saved Drafts',
            child: AnimatedPressable(
              onPressed: _showDraftsSheet,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: lovio.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: hasDrafts
                            ? lovio.accent.withOpacity(0.32)
                            : lovio.border,
                      ),
                    ),
                    child: Icon(
                      Icons.history_edu_rounded,
                      size: 19,
                      color: hasDrafts ? lovio.accent : lovio.textSecondary,
                    ),
                  ),
                  if (hasDrafts)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: lovio.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: lovio.background,
                            width: 1.8,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Primary Next Action
          AnimatedPressable(
            onPressed: _onNext,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                gradient: lovio.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: lovio.glow,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Next Step',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWritingSheet(LovioColors lovio, double minHeight) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.softCard,
        border: Border.all(
          color: _isEditorFocused
              ? lovio.accent.withOpacity(0.45)
              : lovio.border,
          width: _isEditorFocused ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clean Integrated Card Title Input
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                child: TextField(
                  controller: _titleController,
                  focusNode: _titleFocusNode,
                  maxLines: 2,
                  minLines: 1,
                  maxLength: _maxTitleLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  buildCounter: (_,
                          {required currentLength,
                          required isFocused,
                          maxLength}) =>
                      null,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _messageFocusNode.requestFocus(),
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: lovio.textPrimary,
                    height: 1.3,
                  ),
                  decoration: InputDecoration(
                    hintText: PageEditorAssets.defaultWriteTitleHint,
                    hintStyle: GoogleFonts.playfairDisplay(
                      fontSize: 20,
                      fontWeight: FontWeight.w400,
                      color: lovio.textSecondary.withOpacity(0.42),
                      height: 1.3,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Divider(
                  height: 16,
                  thickness: 1,
                  color: lovio.border.withOpacity(0.75),
                ),
              ),

              // Main Heartfelt Message Editor (Strict 500-character limit)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
                child: TextField(
                  controller: _messageController,
                  focusNode: _messageFocusNode,
                  maxLines: null,
                  minLines: 8,
                  maxLength: _maxMessageLength,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  buildCounter: (_,
                          {required currentLength,
                          required isFocused,
                          maxLength}) =>
                      null,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(_maxMessageLength),
                  ],
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 17.5,
                    height: 1.7,
                    color: lovio.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: PageEditorAssets.defaultWriteMessageHint,
                    hintStyle: GoogleFonts.playfairDisplay(
                      fontSize: 16.5,
                      height: 1.65,
                      color: lovio.textSecondary.withOpacity(0.44),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),

          // Minimal Bottom Bar: Single Inspiration Icon + Subtle 0/500 Counter
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 18, 14),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: lovio.border.withOpacity(0.55),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Single Clean Inspiration Icon inside the Writing Area
                Tooltip(
                  message: 'Inspiration messages',
                  child: Semantics(
                    button: true,
                    label: 'Inspiration messages',
                    child: AnimatedPressable(
                      onPressed: _showInspirationSheet,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: lovio.accent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.auto_awesome_outlined,
                          size: 19,
                          color: lovio.accent,
                        ),
                      ),
                    ),
                  ),
                ),

                // Subtle Dynamic 0/500 Character Counter
                ListenableBuilder(
                  listenable: _messageController,
                  builder: (context, _) {
                    final length = _messageController.text.length;
                    final progress =
                        (length / _maxMessageLength).clamp(0.0, 1.0);
                    final isAtLimit = length >= _maxMessageLength;
                    final isApproaching = length >= 430;

                    final counterColor = isAtLimit
                        ? const Color(0xFFE11D48)
                        : isApproaching
                            ? const Color(0xFFD97706)
                            : lovio.textMuted;

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 2.0,
                            backgroundColor: lovio.border,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(counterColor),
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 160),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: counterColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          child: Text('$length/$_maxMessageLength'),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Organized Bottom Sheet displaying all pre-written inspirational messages
class _InspirationPickerSheet extends StatefulWidget {
  final List<Map<String, String>> prompts;
  final ValueChanged<Map<String, String>> onSelect;

  const _InspirationPickerSheet({
    required this.prompts,
    required this.onSelect,
  });

  @override
  State<_InspirationPickerSheet> createState() =>
      _InspirationPickerSheetState();
}

class _InspirationPickerSheetState extends State<_InspirationPickerSheet> {
  String _selectedCategory = 'All';

  List<String> get _categories {
    final seen = <String>{'All'};
    for (final item in widget.prompts) {
      final cat = item['category'];
      if (cat != null && cat.isNotEmpty) {
        seen.add(cat);
      }
    }
    return seen.toList();
  }

  List<Map<String, String>> get _filteredPrompts {
    if (_selectedCategory == 'All') return widget.prompts;
    return widget.prompts
        .where((p) => p['category'] == _selectedCategory)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final filtered = _filteredPrompts;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: AppShadows.floating,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: lovio.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: lovio.accent.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: lovio.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Words to spark yours',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: lovio.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap any note to insert it, then make it uniquely yours.',
                        style: AppTextStyles.bodySmall(
                          color: lovio.textSecondary,
                        ).copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Category Tabs
          if (_categories.length > 1)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 22),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final selected = cat == _selectedCategory;
                  return AnimatedPressable(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = cat);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? lovio.accent
                            : lovio.background,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? lovio.accent : lovio.border,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          cat,
                          style: AppTextStyles.labelMedium(
                            color:
                                selected ? Colors.white : lovio.textSecondary,
                          ).copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 12),

          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final prompt = filtered[index];
                final body = prompt['body'] ?? '';
                final label = prompt['label'] ?? '';
                final title = prompt['title'] ?? '';

                return AnimatedPressable(
                  onPressed: () => widget.onSelect(prompt),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: lovio.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: lovio.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: lovio.accent.withOpacity(0.09),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                label,
                                style: AppTextStyles.labelSmall(
                                  color: lovio.accent,
                                ).copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${body.length} chars',
                                  style: AppTextStyles.labelSmall(
                                    color: lovio.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 12,
                                  color: lovio.accent,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          title,
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: lovio.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          body,
                          style: AppTextStyles.bodyMedium(
                            color: lovio.textSecondary,
                          ).copyWith(
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom Sheet displaying available unsaved drafts cleanly
class _UnsavedDraftsSheet extends StatefulWidget {
  final List<PageDocument> initialDrafts;
  final String? activeDraftId;
  final ValueChanged<PageDocument> onContinueWriting;
  final ValueChanged<PageDocument> onOpenStudio;
  final Future<List<PageDocument>> Function(PageDocument draft) onDeleteDraft;

  const _UnsavedDraftsSheet({
    required this.initialDrafts,
    required this.activeDraftId,
    required this.onContinueWriting,
    required this.onOpenStudio,
    required this.onDeleteDraft,
  });

  @override
  State<_UnsavedDraftsSheet> createState() => _UnsavedDraftsSheetState();
}

class _UnsavedDraftsSheetState extends State<_UnsavedDraftsSheet> {
  late List<PageDocument> _drafts;

  @override
  void initState() {
    super.initState();
    _drafts = List<PageDocument>.from(widget.initialDrafts);
  }

  String _formatRelativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  String _extractPreview(PageDocument draft) {
    if (draft.writtenMessage.trim().isNotEmpty) {
      return draft.writtenMessage.trim();
    }
    for (final elem in draft.elements) {
      if (elem.type == PageElementType.text &&
          (elem.text?.trim().isNotEmpty ?? false)) {
        return elem.text!.trim();
      }
    }
    return 'Canvas elements ready to customize';
  }

  bool _hasCanvasExtras(PageDocument draft) {
    return draft.elements.any(
      (e) => e.type == PageElementType.photo || e.type == PageElementType.sticker,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: AppShadows.floating,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: lovio.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: lovio.accent.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.history_edu_rounded,
                    color: lovio.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saved Drafts',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: lovio.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pick up right where you left off.',
                        style: AppTextStyles.bodySmall(
                          color: lovio.textSecondary,
                        ).copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_drafts.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 42),
              child: Column(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    size: 44,
                    color: lovio.textMuted.withOpacity(0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No unsaved drafts yet',
                    style: AppTextStyles.titleMedium(color: lovio.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your unfinished notes are tucked away here automatically while you write.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall(
                      color: lovio.textSecondary,
                    ).copyWith(fontSize: 12.5, height: 1.5),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 28),
                itemCount: _drafts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final draft = _drafts[index];
                  final isCurrent = draft.id == widget.activeDraftId;
                  final hasExtras = _hasCanvasExtras(draft);
                  final titleText = draft.title.trim().isNotEmpty
                      ? draft.title.trim()
                      : PageEditorAssets.defaultPageTitle;

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: lovio.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isCurrent
                            ? lovio.accent.withOpacity(0.45)
                            : lovio.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                titleText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: lovio.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatRelativeTime(draft.updatedAt),
                              style: AppTextStyles.labelSmall(
                                color: lovio.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _extractPreview(draft),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall(
                            color: lovio.textSecondary,
                          ).copyWith(fontSize: 13, height: 1.45),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: AnimatedPressable(
                                onPressed: () =>
                                    widget.onContinueWriting(draft),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: lovio.accent.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.edit_rounded,
                                        size: 15,
                                        color: lovio.accent,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Continue Writing',
                                        style: AppTextStyles.labelMedium(
                                          color: lovio.accent,
                                        ).copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (hasExtras) ...[
                              const SizedBox(width: 8),
                              AnimatedPressable(
                                onPressed: () => widget.onOpenStudio(draft),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: lovio.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: lovio.border),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.brush_rounded,
                                        size: 15,
                                        color: lovio.textPrimary,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Canvas',
                                        style: AppTextStyles.labelMedium(
                                          color: lovio.textPrimary,
                                        ).copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Delete draft',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: lovio.textMuted,
                              ),
                              onPressed: () async {
                                HapticFeedback.selectionClick();
                                final updated = await widget.onDeleteDraft(draft);
                                if (mounted) {
                                  setState(() => _drafts = updated);
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
