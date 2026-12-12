import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../constants/mini_book_templates.dart';
import '../../domain/entities/creation_document.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/creations_view_model.dart';
import '../view_models/page_editor_view_model.dart';
import '../view_models/short_book_view_model.dart';
import '../widgets/lovio_modern_sheet.dart';

class CreateHubScreen extends ConsumerWidget {
  const CreateHubScreen({super.key});

  void _showPageModeChooser(BuildContext context, WidgetRef ref) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.48),
      builder: (sheetCtx) {
        return LovioGlassSheetContainer(
          maxHeightFraction: 0.88,
          padding: EdgeInsets.fromLTRB(
            20,
            6,
            20,
            MediaQuery.of(sheetCtx).padding.bottom + 24,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                const LovioGlassSheetHeader(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Choose Card Experience',
                  subtitle: 'Pick how your loved one opens your card',
                ),
                const SizedBox(height: 18),

                // Option 1: Create a Direct Card (4 Steps)
                _CreationModeOptionCard(
                  title: 'Create a Direct Card',
                  badge: '4 Steps • Instant Open',
                  description:
                      'Shared link opens your personalized card right away with zero extra intro screen.',
                  stepsPreview: const ['Content', 'Edit', 'Preview', 'Share'],
                  icon: Icons.bolt_rounded,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(sheetCtx).pop();
                    ref
                        .read(pageEditorProvider.notifier)
                        .startNewPage(hasSurpriseIntro: false);
                    context.push(AppRoutes.createPageWrite);
                  },
                ),

                const SizedBox(height: 14),

                // Option 2: Create a Card with a Surprise Intro (5 Steps)
                _CreationModeOptionCard(
                  title: 'Create a Card with a Surprise Intro',
                  badge: '5 Steps • Interactive Reveal',
                  description:
                      'Opens a customizable surprise reveal first, then unfolds smoothly into your card.',
                  stepsPreview: const [
                    'Surprise',
                    'Content',
                    'Edit',
                    'Preview',
                    'Share',
                  ],
                  icon: Icons.card_giftcard_rounded,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEC4899), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  isRecommended: true,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(sheetCtx).pop();
                    ref
                        .read(pageEditorProvider.notifier)
                        .startNewPage(hasSurpriseIntro: true);
                    context.push(
                      AppRoutes.createPageCustomizeSurprise,
                      extra: {'initialStepOne': true},
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lovio = context.lovioColors;

    return Scaffold(
      backgroundColor: lovio.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          color: lovio.textPrimary,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
        title: Text(
          'Create Studio',
          style: AppTextStyles.titleLarge(color: lovio.textPrimary),
        ),
        centerTitle: false,
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          // Modern Frosted Glass Hero Banner
          Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  lovio.accent.withOpacity(0.16),
                  lovio.primary.withOpacity(0.10),
                  lovio.surface.withOpacity(0.95),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withOpacity(0.65),
                width: 1.2,
              ),
              boxShadow: [
                ...AppShadows.softCard,
                BoxShadow(
                  color: lovio.accent.withOpacity(0.10),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4.5),
                        decoration: BoxDecoration(
                          color: lovio.surface.withOpacity(0.92),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: lovio.accent.withOpacity(0.28)),
                          boxShadow: [
                            BoxShadow(
                              color: lovio.accent.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          'Lovio Studio ✨',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: lovio.accent,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Craft a Heartfelt Keepsake',
                        style: AppTextStyles.headlineMedium(
                          color: lovio.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Create a direct card in seconds or wrap it in an unforgettable surprise reveal.',
                        style: AppTextStyles.bodySmall(
                          color: lovio.textSecondary,
                        ).copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: lovio.primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.35),
                      width: 1.2,
                    ),
                    boxShadow: lovio.glow,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),

          // 1. Create a Page (Sample Preview + Create Own)
          _CreationActionCard(
            title: 'Create a Page',
            subtitle:
                'Choose Direct Card (4 steps) or Card with Surprise Intro (5 steps).',
            gradient: const LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.auto_stories_rounded,
            badge: '2 Card Modes',
            onSamplePreview: () => context.push(
              AppRoutes.createSamples,
              extra: {'category': 'page'},
            ),
            onCreateOwn: () => _showPageModeChooser(context, ref),
          ),
          const SizedBox(height: 16),

          // 2. Create Short Book (Sample Preview + Create Own -> Interactive Mini Book Creator)
          _CreationActionCard(
            title: 'Create Short Book',
            subtitle:
                'Interactive multi-page keepsake book with 3D page turns & custom covers.',
            gradient: const LinearGradient(
              colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.menu_book_rounded,
            badge: 'Mini Book',
            onSamplePreview: () => context.push(
              AppRoutes.createSamples,
              extra: {'category': 'shortBook'},
            ),
            onCreateOwn: () {
              ref.read(shortBookProvider.notifier).startFromTemplate(
                    MiniBookTemplates.allTemplates.first,
                    freshCopy: true,
                  );
              context.push(AppRoutes.createShortBook);
            },
          ),
          const SizedBox(height: 16),

          // 3. Create Card (Sample Preview + Create Own)
          _CreationActionCard(
            title: 'Create Card',
            subtitle:
                'Personalized greeting card with animated surprise gift reveal & stickers.',
            gradient: const LinearGradient(
              colors: [Color(0xFFEC4899), Color(0xFFBE185D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.card_giftcard_rounded,
            badge: 'Instant Share',
            onSamplePreview: () => context.push(
              AppRoutes.createSamples,
              extra: {'category': 'card'},
            ),
            onCreateOwn: () {
              final notifier = ref.read(pageEditorProvider.notifier);
              notifier.startNewPage(
                title: 'Thinking of You',
                hasSurpriseIntro: true,
              );
              notifier.setOpeningStyle(OpeningRevealStyle.luxuryGiftBox);
              context.push(AppRoutes.createPageWrite);
            },
          ),
          const SizedBox(height: 16),

          // 4. Write Love Letter (Sample Preview + Create Own)
          _CreationActionCard(
            title: 'Write Love Letter',
            subtitle:
                'Heartfelt digital letter with timeless stationery & wax-seal opening.',
            gradient: const LinearGradient(
              colors: [Color(0xFFF43F5E), Color(0xFFE11D48)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            icon: Icons.mark_email_unread_rounded,
            badge: 'Heartfelt',
            onSamplePreview: () => context.push(
              AppRoutes.createSamples,
              extra: {'category': 'loveLetter'},
            ),
            onCreateOwn: () {
              final notifier = ref.read(pageEditorProvider.notifier);
              notifier.startNewPage(
                title: 'To My Beloved',
                hasSurpriseIntro: true,
              );
              notifier.setOpeningStyle(OpeningRevealStyle.classicEnvelope);
              context.push(AppRoutes.createPageWrite);
            },
          ),
          const SizedBox(height: 24),

          // Quick Start Strip
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: lovio.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppShadows.softCard,
              border: Border.all(color: lovio.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _QuickActionButton(
                  icon: Icons.bolt_rounded,
                  label: 'Direct Card',
                  onTap: () {
                    ref
                        .read(pageEditorProvider.notifier)
                        .startNewPage(hasSurpriseIntro: false);
                    context.push(AppRoutes.createPageWrite);
                  },
                ),
                _QuickActionButton(
                  icon: Icons.card_giftcard_rounded,
                  label: 'With Surprise',
                  onTap: () {
                    ref
                        .read(pageEditorProvider.notifier)
                        .startNewPage(hasSurpriseIntro: true);
                    context.push(
                      AppRoutes.createPageCustomizeSurprise,
                      extra: {'initialStepOne': true},
                    );
                  },
                ),
                _QuickActionButton(
                  icon: Icons.add_photo_alternate_rounded,
                  label: 'Photo Card',
                  onTap: () {
                    ref
                        .read(pageEditorProvider.notifier)
                        .startNewPage(hasSurpriseIntro: false);
                    context.push(
                      AppRoutes.createPageEditor,
                      extra: {'pickImage': true},
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Saved Content Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Saved Content & Drafts',
                style: AppTextStyles.headlineSmall(color: lovio.textPrimary),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: lovio.primary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${ref.watch(creationsProvider).items.length} items',
                  style: AppTextStyles.labelSmall(color: lovio.accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _SavedCreationsList(
            items: ref.watch(creationsProvider).items,
            onUpload: (doc) {
              ref
                  .read(creationsProvider.notifier)
                  .uploadToCloud(doc.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Syncing "${doc.title}" to Firebase Cloud ☁️'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SavedCreationsList extends StatelessWidget {
  final List<CreationDocument> items;
  final ValueChanged<CreationDocument> onUpload;

  const _SavedCreationsList({
    required this.items,
    required this.onUpload,
  });

  LinearGradient _getGradient(BuildContext context, String key) {
    final lovio = context.lovioColors;
    switch (key) {
      case 'sunset':
      case 'theme_primary':
      case 'primary':
        return lovio.primaryGradient;
      case 'lavender':
      case 'secondary':
        return lovio.secondaryGradient;
      default:
        return lovio.primaryGradient;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: lovio.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: lovio.border),
          boxShadow: AppShadows.softCard,
        ),
        child: Column(
          children: [
            Icon(Icons.auto_stories_outlined, size: 40, color: lovio.textMuted),
            const SizedBox(height: 10),
            Text(
              'No saved creations yet',
              style: AppTextStyles.titleMedium(color: lovio.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Choose an option above to create your first book, card, or letter ✨',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall(color: lovio.textSecondary),
            ),
          ],
        ),
      );
    }

    return Column(
      children: items.map((doc) {
        final isSynced = doc.syncStatus == SyncStatus.synced;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: lovio.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: lovio.border),
            boxShadow: AppShadows.softCard,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient:
                      _getGradient(context, doc.coverGradientKey ?? 'primary'),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Icon(Icons.favorite_rounded,
                      color: Colors.white, size: 22),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title,
                      style:
                          AppTextStyles.titleMedium(color: lovio.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSynced
                                ? const Color(0xFF06D6A0).withOpacity(0.15)
                                : lovio.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isSynced
                                    ? Icons.cloud_done_rounded
                                    : Icons.phone_android_rounded,
                                size: 12,
                                color: isSynced
                                    ? const Color(0xFF06D6A0)
                                    : lovio.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isSynced ? 'Synced' : 'Saved on Device',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isSynced
                                      ? const Color(0xFF06D6A0)
                                      : lovio.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${doc.pageCount} pages',
                          style:
                              AppTextStyles.labelSmall(color: lovio.textMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isSynced)
                IconButton(
                  icon: Icon(Icons.cloud_upload_outlined,
                      color: lovio.accent, size: 22),
                  onPressed: () => onUpload(doc),
                  tooltip: 'Upload to Cloud',
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _CreationActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final IconData icon;
  final String badge;
  final VoidCallback onSamplePreview;
  final VoidCallback onCreateOwn;

  const _CreationActionCard({
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.icon,
    required this.badge,
    required this.onSamplePreview,
    required this.onCreateOwn,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final primaryAccent = gradient.colors.first;

    return GestureDetector(
      onTap: onCreateOwn,
      child: Container(
        constraints: const BoxConstraints(minHeight: 152),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              lovio.surface,
              Color.lerp(lovio.surface, primaryAccent, 0.04) ?? lovio.surface,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            ...AppShadows.softCard,
            BoxShadow(
              color: primaryAccent.withOpacity(0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(
            color: primaryAccent.withOpacity(0.18),
            width: 1.2,
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Graphic with animated interactive icon & dynamic gradient
              Container(
                width: 96,
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(24),
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -14,
                      left: -14,
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.14),
                        ),
                      ),
                    ),
                    Center(
                      child: _DynamicInteractiveIcon(
                        icon: icon,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),
              // Right Description + Two Professional Action Buttons
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: primaryAccent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: primaryAccent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTextStyles.titleLarge(color: lovio.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall(
                            color: lovio.textSecondary),
                      ),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          Expanded(
                            child: AnimatedPressable(
                              onPressed: onSamplePreview,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                                decoration: BoxDecoration(
                                  color: primaryAccent.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: primaryAccent.withOpacity(0.28),
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_outlined,
                                        size: 13.5,
                                        color: primaryAccent,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Sample Preview',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: primaryAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: AnimatedPressable(
                              onPressed: onCreateOwn,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: gradient,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primaryAccent.withOpacity(0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.edit_rounded,
                                        size: 13.5,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Create Own',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DynamicInteractiveIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;

  const _DynamicInteractiveIcon({
    required this.icon,
    this.color = Colors.white,
    this.size = 34,
  });

  @override
  State<_DynamicInteractiveIcon> createState() => _DynamicInteractiveIconState();
}

class _DynamicInteractiveIconState extends State<_DynamicInteractiveIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final val = _anim.value;
        final dy = math.sin(val * math.pi * 2) * 3.5;
        final scale = 1.0 + 0.05 * math.sin(val * math.pi * 2);

        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.25),
                border: Border.all(
                    color: Colors.white.withOpacity(0.45), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                widget.icon,
                size: widget.size,
                color: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;

    return AnimatedPressable(
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  lovio.accent.withOpacity(0.2),
                  lovio.primary.withOpacity(0.3),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: lovio.accent.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: lovio.accent, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: AppTextStyles.labelSmall(color: lovio.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _CreationModeOptionCard extends StatelessWidget {
  final String title;
  final String badge;
  final String description;
  final List<String> stepsPreview;
  final IconData icon;
  final LinearGradient gradient;
  final bool isRecommended;
  final VoidCallback onTap;

  const _CreationModeOptionCard({
    required this.title,
    required this.badge,
    required this.description,
    required this.stepsPreview,
    required this.icon,
    required this.gradient,
    this.isRecommended = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final Color primaryAccent = gradient.colors.first;

    return AnimatedPressable(
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isRecommended
                ? [
                    primaryAccent.withOpacity(0.11),
                    gradient.colors.last.withOpacity(0.06),
                    lovio.background,
                  ]
                : [
                    primaryAccent.withOpacity(0.06),
                    lovio.background,
                  ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isRecommended
                ? primaryAccent.withOpacity(0.45)
                : lovio.border.withOpacity(0.95),
            width: isRecommended ? 1.5 : 1.1,
          ),
          boxShadow: [
            ...AppShadows.softCard,
            BoxShadow(
              color: primaryAccent.withOpacity(isRecommended ? 0.14 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.35),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primaryAccent.withOpacity(0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8.5, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: primaryAccent.withOpacity(0.13),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: primaryAccent,
                              ),
                            ),
                          ),
                          if (isRecommended)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7.5, vertical: 2.5),
                              decoration: BoxDecoration(
                                gradient: gradient,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Popular ✨',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        title,
                        style:
                            AppTextStyles.titleMedium(color: lovio.textPrimary)
                                .copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: isRecommended ? gradient : null,
                    color: isRecommended ? null : lovio.surface,
                    shape: BoxShape.circle,
                    border: isRecommended
                        ? null
                        : Border.all(color: lovio.border),
                    boxShadow: isRecommended
                        ? [
                            BoxShadow(
                              color: primaryAccent.withOpacity(0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: isRecommended ? Colors.white : primaryAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: AppTextStyles.bodySmall(color: lovio.textSecondary)
                  .copyWith(height: 1.45),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: lovio.surface.withOpacity(0.88),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: lovio.border.withOpacity(0.8)),
              ),
              child: Wrap(
                spacing: 4,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (int i = 0; i < stepsPreview.length; i++) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 15,
                          height: 15,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: gradient,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          stepsPreview[i],
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: lovio.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (i < stepsPreview.length - 1)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 13,
                          color: primaryAccent.withOpacity(0.65),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
