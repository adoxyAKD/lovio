import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/animated_pressable.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/page_editor_view_model.dart';

enum _BrandGlyphKind { whatsapp, instagram, telegram }

/// Modern Luxury Sharing Bottom Sheet
/// Features:
///   - Compact Card Link box with animated Copy Link confirmation
///   - Clean, compact editable message field (pre-filled with warm default)
///   - Quick direct share tiles (WhatsApp, Instagram, Telegram)
///   - Prominent bottom primary Share button opening the Android native share sheet
class PageShareSheet extends ConsumerStatefulWidget {
  static const String defaultShareMessage =
      "Hey! I've created a little surprise just for you ❤️ Open this and make a special moment with me!";

  const PageShareSheet({super.key});

  static bool _isSheetOpen = false;

  static Future<void> show(BuildContext context) {
    if (_isSheetOpen) return Future<void>.value();
    _isSheetOpen = true;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (_) => const PageShareSheet(),
    ).whenComplete(() {
      _isSheetOpen = false;
    });
  }

  @override
  ConsumerState<PageShareSheet> createState() => _PageShareSheetState();
}

class _PageShareSheetState extends ConsumerState<PageShareSheet>
    with SingleTickerProviderStateMixin {
  static const _channel = MethodChannel('app.lovio/native_share');

  late final AnimationController _entryController;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;
  late final Animation<Offset> _slideUp;
  late final TextEditingController _messageController;

  bool _isCopied = false;
  bool _isSyncingLink = true;
  bool _linkSynced = false;
  String? _activeShareTarget;
  Timer? _copiedResetTimer;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
    _fadeIn = CurvedAnimation(parent: _entryController, curve: Curves.easeOut);
    _scaleIn = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
    );
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
    );

    final doc = ref.read(pageEditorProvider).document;
    final initialMsg = doc.shareConfig.customMessage.trim().isNotEmpty
        ? doc.shareConfig.customMessage
        : PageShareSheet.defaultShareMessage;
    _messageController = TextEditingController(text: initialMsg);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        final ok =
            await ref.read(pageEditorProvider.notifier).uploadForSharing();
        if (mounted) {
          setState(() {
            _isSyncingLink = false;
            _linkSynced = ok;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isSyncingLink = false);
      }
    });
  }

  @override
  void dispose() {
    _copiedResetTimer?.cancel();
    _entryController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String _shareUrlFor(PageDocument doc) =>
      'https://lovio-e5990.web.app/p/${doc.shareToken}';

  String _resolvedMessage(PageDocument doc) {
    final typed = _messageController.text.trim();
    if (typed.isNotEmpty) return typed;
    final saved = doc.shareConfig.customMessage.trim();
    if (saved.isNotEmpty) return saved;
    return PageShareSheet.defaultShareMessage;
  }

  String _buildShareMessage(PageDocument doc) {
    final token = doc.shareToken;
    final msg = _resolvedMessage(doc);
    final headline = doc.title.trim().isNotEmpty
        ? doc.title.trim()
        : 'A Special Surprise For You';
    final webUrl = _shareUrlFor(doc);
    final appDeepLink = 'lovio://p/$token';

    return '''
✨ *$headline*

$msg

👉 Open Your Surprise:
$webUrl

📱 In Lovio App:
$appDeepLink''';
  }

  void _showStatusBanner(String text, {Color? accent}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: accent ?? const Color(0xFF0F172A),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Colors.white, size: 18),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _ensureUploadedQuickly() async {
    if (_linkSynced) return;
    try {
      final ok = await ref
          .read(pageEditorProvider.notifier)
          .uploadForSharing()
          .timeout(const Duration(milliseconds: 1200), onTimeout: () => false);
      if (mounted && ok) {
        setState(() {
          _linkSynced = true;
          _isSyncingLink = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _copyLink() async {
    HapticFeedback.lightImpact();
    final doc = ref.read(pageEditorProvider).document;
    final url = _shareUrlFor(doc);
    unawaited(Clipboard.setData(ClipboardData(text: url)).catchError((_) {}));
    if (!mounted) return;
    setState(() => _isCopied = true);
    _showStatusBanner('Link copied to clipboard',
        accent: const Color(0xFF059669));
    _copiedResetTimer?.cancel();
    _copiedResetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _isCopied = false);
    });
    if (!_linkSynced) {
      unawaited(_ensureUploadedQuickly());
    }
  }

  Future<void> _shareViaWhatsApp() async {
    if (_activeShareTarget != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _activeShareTarget = 'whatsapp');
    try {
      await _ensureUploadedQuickly();
      final doc = ref.read(pageEditorProvider).document;
      final message = _buildShareMessage(doc);
      unawaited(
          Clipboard.setData(ClipboardData(text: message)).catchError((_) {}));
      await _channel.invokeMethod('shareWhatsApp', {'text': message});
    } catch (_) {
      _showStatusBanner(
        'WhatsApp unavailable — message & link copied',
        accent: const Color(0xFF128C7E),
      );
    } finally {
      if (mounted) setState(() => _activeShareTarget = null);
    }
  }

  Future<void> _shareToTargetApp({
    required String targetKey,
    required List<String> packages,
    required String appLabel,
    required Color accentColor,
  }) async {
    if (_activeShareTarget != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _activeShareTarget = targetKey);
    try {
      await _ensureUploadedQuickly();
      final doc = ref.read(pageEditorProvider).document;
      final message = _buildShareMessage(doc);
      unawaited(
          Clipboard.setData(ClipboardData(text: message)).catchError((_) {}));

      final launched = await _channel.invokeMethod<bool>('shareToApp', {
        'packages': packages,
        'text': message,
        'title': 'Share via $appLabel',
      });
      if (launched != true) {
        _showStatusBanner(
          '$appLabel unavailable — opening share options',
          accent: accentColor,
        );
      }
    } catch (_) {
      _showStatusBanner(
        '$appLabel unavailable — message & link copied',
        accent: accentColor,
      );
    } finally {
      if (mounted) setState(() => _activeShareTarget = null);
    }
  }

  Future<void> _openNativeShareSheet() async {
    if (_activeShareTarget != null) return;
    HapticFeedback.mediumImpact();
    setState(() => _activeShareTarget = 'native');
    try {
      await _ensureUploadedQuickly();
      final doc = ref.read(pageEditorProvider).document;
      final message = _buildShareMessage(doc);
      unawaited(
          Clipboard.setData(ClipboardData(text: message)).catchError((_) {}));

      try {
        await _channel.invokeMethod('shareText', {
          'text': message,
          'title': 'Share Lovio Card',
        });
      } catch (_) {
        _showStatusBanner('Message & link copied to share');
      }
    } finally {
      if (mounted) setState(() => _activeShareTarget = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final doc = ref.watch(pageEditorProvider.select((s) => s.document));
    final notifier = ref.read(pageEditorProvider.notifier);
    final shareUrl = _shareUrlFor(doc);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;
    final screenH = MediaQuery.of(context).size.height;
    final currentText = _messageController.text;
    final showReset = currentText.trim() != PageShareSheet.defaultShareMessage;

    return SlideTransition(
      position: _slideUp,
      child: ScaleTransition(
        scale: _scaleIn,
        alignment: Alignment.bottomCenter,
        child: FadeTransition(
          opacity: _fadeIn,
          child: Container(
            constraints: BoxConstraints(maxHeight: screenH * 0.88),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lovio.surface,
                  Color.lerp(lovio.surface, lovio.background, 0.45) ??
                      lovio.surface,
                ],
              ),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border.all(
                color: Colors.white.withOpacity(0.55),
                width: 1.2,
              ),
              boxShadow: AppShadows.floating,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: lovio.border.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Clean Header
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                gradient: lovio.primaryGradient,
                                shape: BoxShape.circle,
                                boxShadow: lovio.glow,
                              ),
                              child: const Icon(
                                Icons.ios_share_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'Share Card',
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: lovio.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            _LinkSyncPill(
                              isSyncing: _isSyncingLink,
                              isSynced: _linkSynced,
                              accent: lovio.accent,
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // 2. Compact Luminous Card Link + Copy Link
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                          decoration: BoxDecoration(
                            color: _isCopied
                                ? const Color(0xFF10B981).withOpacity(0.08)
                                : lovio.background,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _isCopied
                                  ? const Color(0xFF10B981).withOpacity(0.55)
                                  : lovio.accent.withOpacity(0.22),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: (_isCopied
                                          ? const Color(0xFF10B981)
                                          : lovio.accent)
                                      .withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  _isCopied
                                      ? Icons.check_rounded
                                      : Icons.link_rounded,
                                  size: 17,
                                  color: _isCopied
                                      ? const Color(0xFF10B981)
                                      : lovio.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Card Link',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: lovio.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    SelectableText(
                                      shareUrl,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: lovio.textPrimary,
                                      ),
                                      maxLines: 1,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              AnimatedPressable(
                                onPressed: _copyLink,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 9),
                                  decoration: BoxDecoration(
                                    gradient: _isCopied
                                        ? const LinearGradient(
                                            colors: [
                                              Color(0xFF10B981),
                                              Color(0xFF059669),
                                            ],
                                          )
                                        : lovio.primaryGradient,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    child: Row(
                                      key: ValueKey<bool>(_isCopied),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _isCopied
                                              ? Icons.check_rounded
                                              : Icons.copy_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          _isCopied ? 'Copied' : 'Copy Link',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 14),

                        // 3. Compact Editable Sharing Message
                        Row(
                          children: [
                            Text(
                              'Message',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: lovio.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            if (showReset)
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  _messageController.text =
                                      PageShareSheet.defaultShareMessage;
                                  notifier.updateShareConfig(
                                    doc.shareConfig.copyWith(
                                      customMessage:
                                          PageShareSheet.defaultShareMessage,
                                    ),
                                  );
                                  setState(() {});
                                },
                                child: Text(
                                  'Reset',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: lovio.accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _messageController,
                          maxLength: 200,
                          minLines: 1,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: lovio.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Add a personal note with your link...',
                            counterText: '',
                            filled: true,
                            fillColor: lovio.background,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: lovio.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: lovio.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide:
                                  BorderSide(color: lovio.accent, width: 1.4),
                            ),
                          ),
                          onChanged: (val) {
                            notifier.updateShareConfig(
                              doc.shareConfig.copyWith(customMessage: val),
                            );
                            setState(() {});
                          },
                        ),

                        const SizedBox(height: 14),

                        // 4. Supported Quick Share Apps (WhatsApp, Instagram, Telegram)
                        Text(
                          'Quick Send',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: lovio.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _NextGenAppTile(
                                label: 'WhatsApp',
                                glyph: _BrandGlyphKind.whatsapp,
                                gradient: const [
                                  Color(0xFF25D366),
                                  Color(0xFF128C7E),
                                ],
                                isLoading: _activeShareTarget == 'whatsapp',
                                onTap: _shareViaWhatsApp,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _NextGenAppTile(
                                label: 'Instagram',
                                glyph: _BrandGlyphKind.instagram,
                                gradient: const [
                                  Color(0xFFF58529),
                                  Color(0xFFDD2A7B),
                                  Color(0xFF8134AF),
                                ],
                                isLoading: _activeShareTarget == 'instagram',
                                onTap: () => _shareToTargetApp(
                                  targetKey: 'instagram',
                                  packages: const ['com.instagram.android'],
                                  appLabel: 'Instagram',
                                  accentColor: const Color(0xFFDD2A7B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _NextGenAppTile(
                                label: 'Telegram',
                                glyph: _BrandGlyphKind.telegram,
                                gradient: const [
                                  Color(0xFF38BDF8),
                                  Color(0xFF229ED9),
                                ],
                                isLoading: _activeShareTarget == 'telegram',
                                onTap: () => _shareToTargetApp(
                                  targetKey: 'telegram',
                                  packages: const [
                                    'org.telegram.messenger',
                                    'org.telegram.messenger.web',
                                    'org.thunderdog.challegram',
                                  ],
                                  appLabel: 'Telegram',
                                  accentColor: const Color(0xFF229ED9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // 5. Normal Prominent Share Button (Opens Android Native Share Sheet)
                Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    bottomInset + safeBottom + 16,
                  ),
                  decoration: BoxDecoration(
                    color: lovio.surface,
                    border: Border(
                      top: BorderSide(color: lovio.border.withOpacity(0.55)),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: AnimatedPressable(
                      onPressed: _activeShareTarget == 'native'
                          ? null
                          : _openNativeShareSheet,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: lovio.primaryGradient,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: lovio.glow,
                        ),
                        child: Center(
                          child: _activeShareTarget == 'native'
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.ios_share_rounded,
                                        color: Colors.white, size: 19),
                                    SizedBox(width: 8),
                                    Text(
                                      'Share',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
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

class _LinkSyncPill extends StatelessWidget {
  final bool isSyncing;
  final bool isSynced;
  final Color accent;

  const _LinkSyncPill({
    required this.isSyncing,
    required this.isSynced,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isSynced ? const Color(0xFF10B981) : accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: activeColor.withOpacity(0.11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: activeColor.withOpacity(0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSyncing)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: accent,
              ),
            )
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: activeColor,
                shape: BoxShape.circle,
              ),
            ),
          const SizedBox(width: 5),
          Text(
            isSyncing
                ? 'Syncing'
                : isSynced
                    ? 'Live'
                    : 'Ready',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: activeColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _NextGenAppTile extends StatelessWidget {
  final String label;
  final _BrandGlyphKind glyph;
  final List<Color> gradient;
  final VoidCallback onTap;
  final bool isLoading;

  const _NextGenAppTile({
    required this.label,
    required this.glyph,
    required this.gradient,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    final glowColor = gradient.first;

    return AnimatedPressable(
      onPressed: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        decoration: BoxDecoration(
          color: lovio.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: lovio.border.withOpacity(0.85)),
          boxShadow: [
            BoxShadow(
              color: glowColor.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: glowColor.withOpacity(0.32),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : CustomPaint(
                          size: const Size(20, 20),
                          painter: _BrandAppGlyphPainter(glyph),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: lovio.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandAppGlyphPainter extends CustomPainter {
  final _BrandGlyphKind kind;

  _BrandAppGlyphPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    switch (kind) {
      case _BrandGlyphKind.whatsapp:
        final center = Offset(w * 0.5, h * 0.47);
        final r = w * 0.4;
        final bubble = Path()
          ..addArc(Rect.fromCircle(center: center, radius: r), 2.35, 5.45)
          ..lineTo(w * 0.14, h * 0.88)
          ..close();
        canvas.drawPath(bubble, stroke);
        final handset = Path()
          ..moveTo(w * 0.36, h * 0.35)
          ..quadraticBezierTo(w * 0.38, h * 0.57, w * 0.63, h * 0.58);
        canvas.drawPath(handset, stroke);
        break;

      case _BrandGlyphKind.instagram:
        final box = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.12, h * 0.12, w * 0.76, h * 0.76),
          Radius.circular(w * 0.22),
        );
        canvas.drawRRect(box, stroke);
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.19, stroke);
        canvas.drawCircle(Offset(w * 0.72, h * 0.28), w * 0.05, fill);
        break;

      case _BrandGlyphKind.telegram:
        final plane = Path()
          ..moveTo(w * 0.9, h * 0.18)
          ..lineTo(w * 0.12, h * 0.48)
          ..lineTo(w * 0.42, h * 0.58)
          ..lineTo(w * 0.74, h * 0.34)
          ..lineTo(w * 0.5, h * 0.64)
          ..lineTo(w * 0.74, h * 0.84)
          ..close();
        canvas.drawPath(plane, fill);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _BrandAppGlyphPainter old) =>
      old.kind != kind;
}
