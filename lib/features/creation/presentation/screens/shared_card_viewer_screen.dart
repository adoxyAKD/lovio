import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../../../../app/router/routes.dart';
import '../../../../app/theme/app_shadows.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../data/data_sources/remote/firebase_creations_remote_data_source.dart';
import '../../domain/entities/creation_document.dart';
import '../../domain/entities/creation_item.dart';
import '../../domain/entities/mini_book_document.dart';
import '../../domain/entities/page_document.dart';
import '../view_models/creations_view_model.dart';
import '../widgets/interactive_mini_book_view.dart';
import '../widgets/lovio_card_canvas.dart';
import '../widgets/page_animated_background.dart';
import '../widgets/slide_to_share_bar.dart';
import '../widgets/surprise_opening_view.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  SharedCardViewerScreen
// ═══════════════════════════════════════════════════════════════════════════
class SharedCardViewerScreen extends ConsumerStatefulWidget {
  final String token;
  const SharedCardViewerScreen({super.key, required this.token});

  @override
  ConsumerState<SharedCardViewerScreen> createState() =>
      _SharedCardViewerScreenState();
}

class _SharedCardViewerScreenState extends ConsumerState<SharedCardViewerScreen>
    with TickerProviderStateMixin {
  // ── data state ────────────────────────────────────────────────────────────
  bool _isLoading = true;
  String? _errorMessage;
  PageDocument? _pageDocument;
  MiniBookDocument? _bookDocument;
  int _bookSpreadIndex = 0;
  bool _isSavedToLibrary = false;
  bool _isSurpriseRevealed = false;

  // ── reveal animation (card) ───────────────────────────────────────────────
  late final AnimationController _revealCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  // ── book UI state ─────────────────────────────────────────────────────────
  bool _controlsVisible = false;
  Timer? _autoHideTimer;

  // ── pinch-zoom state ──────────────────────────────────────────────────────
  double _zoomScale = 1.0;
  Offset _zoomOffset = Offset.zero;
  double _zoomScaleStart = 1.0;
  Offset _zoomOffsetStart = Offset.zero;

  // ─────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _revealCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650));
    _fadeAnim =
        CurvedAnimation(parent: _revealCtrl, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
        CurvedAnimation(parent: _revealCtrl, curve: Curves.easeOutCubic));
    _revealCtrl.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() {});
    });
    _fetchSharedCard();
  }

  @override
  void didUpdateWidget(covariant SharedCardViewerScreen old) {
    super.didUpdateWidget(old);
    if (old.token.trim() != widget.token.trim()) {
      _resetState();
      _fetchSharedCard();
    }
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    _revealCtrl.dispose();
    super.dispose();
  }

  void _resetState() {
    _pageDocument = null;
    _bookDocument = null;
    _bookSpreadIndex = 0;
    _isSavedToLibrary = false;
    _isSurpriseRevealed = false;
    _controlsVisible = false;
    _zoomScale = 1.0;
    _zoomOffset = Offset.zero;
    _revealCtrl.reset();
  }

  // ── controls visibility ───────────────────────────────────────────────────
  void _toggleControls() {
    HapticFeedback.selectionClick();
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) {
      _scheduleAutoHide();
    } else {
      _autoHideTimer?.cancel();
    }
  }

  void _showControlsBriefly() {
    setState(() => _controlsVisible = true);
    _scheduleAutoHide();
  }

  void _scheduleAutoHide() {
    _autoHideTimer?.cancel();
    _autoHideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _resetZoom() {
    setState(() {
      _zoomScale = 1.0;
      _zoomOffset = Offset.zero;
    });
  }

  // ── data fetch ────────────────────────────────────────────────────────────
  void _setLoadedDocument(PageDocument doc) {
    final direct = !doc.hasSurpriseIntro;
    setState(() {
      _pageDocument = doc;
      _bookDocument = null;
      _isLoading = false;
      _isSurpriseRevealed = direct;
    });
    if (direct) _revealCtrl.value = 1.0;
  }

  void _setLoadedBook(MiniBookDocument book) {
    setState(() {
      _bookDocument = book;
      _pageDocument = null;
      _bookSpreadIndex = 0;
      _isLoading = false;
      _isSurpriseRevealed = true;
    });
    _revealCtrl.value = 1.0;
  }

  void _loadFromMap(Map<String, dynamic> map) {
    if (map['kind'] == 'miniBook') {
      _setLoadedBook(MiniBookDocument.fromJson(map));
    } else {
      _setLoadedDocument(PageDocument.fromJson(map));
    }
  }

  Future<void> _fetchSharedCard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final token = widget.token.trim();

      // 1. RTDB — always authoritative, cache-busted
      try {
        final url = Uri.parse(
            '${FirebaseCreationsRemoteDataSource.rtdbBaseUrl}/shared_pages/$token.json'
            '?t=${DateTime.now().millisecondsSinceEpoch}');
        final res = await http
            .get(url, headers: {'Cache-Control': 'no-cache, no-store'})
            .timeout(const Duration(seconds: 10));
        if (res.statusCode >= 200 &&
            res.statusCode < 300 &&
            res.body.isNotEmpty &&
            res.body != 'null') {
          if (mounted) {
            _loadFromMap(jsonDecode(res.body) as Map<String, dynamic>);
          }
          return;
        }
      } catch (e) {
        debugPrint('RTDB fetch notice: $e');
      }

      // 2. Firestore — server source
      try {
        final fs = FirebaseFirestore.instance;
        final snap = await fs
            .collection('shared_pages')
            .doc(token)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 10));
        if (snap.exists && snap.data() != null) {
          if (mounted) _loadFromMap(snap.data()!);
          return;
        }
        final q = await fs
            .collection('creations')
            .where('shareToken', isEqualTo: token)
            .limit(1)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 10));
        if (q.docs.isNotEmpty) {
          final d = q.docs.first.data();
          if (mounted) {
            _loadFromMap((d['content'] as Map<String, dynamic>?) ?? d);
          }
          return;
        }
      } catch (e) {
        debugPrint('Firestore fetch notice: $e');
      }

      // 3. Local library — offline fallback, token-exact only
      for (final item in ref.read(creationsProvider).items) {
        if (item.content.isNotEmpty) {
          try {
            if (item.content['kind'] == 'miniBook') {
              final b = MiniBookDocument.fromJson(item.content);
              if (b.shareToken == token) {
                if (mounted) _setLoadedBook(b);
                return;
              }
            } else {
              final d = PageDocument.fromJson(item.content);
              if (d.shareToken == token) {
                if (mounted) _setLoadedDocument(d);
                return;
              }
            }
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              'This book could not be found or the link may have expired.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to load: $e';
        });
      }
    }
  }

  // ── navigation ────────────────────────────────────────────────────────────
  void _onBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  // ── save to library ───────────────────────────────────────────────────────
  Future<void> _saveBookToLibrary() async {
    final book = _bookDocument;
    if (book == null) return;
    if (_isSavedToLibrary) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Already saved to your library 📚'),
        backgroundColor: const Color(0xFF059669),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ));
      return;
    }
    try {
      final doc = CreationDocument(
        id: book.id,
        title: book.frontCover.title.isNotEmpty
            ? book.frontCover.title
            : 'Received Book',
        type: CreationType.shortBook,
        content: book.toJson(),
        createdAt: book.createdAt,
        updatedAt: DateTime.now(),
        pageCount: book.totalSpreads,
        coverGradientKey: 'primary',
        syncStatus: SyncStatus.localOnly,
      );
      await ref.read(creationsRepositoryProvider).saveCreationLocally(doc);
      await ref.read(creationsProvider.notifier).loadCreations();
      if (mounted) {
        setState(() => _isSavedToLibrary = true);
        HapticFeedback.lightImpact();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Row(children: [
            Icon(Icons.bookmark_added_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('Book saved to your Library! 📚✨'),
          ]),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not save: $e'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  Future<void> _savePageToLibrary() async {
    final doc = _pageDocument;
    if (doc == null || _isSavedToLibrary) return;
    try {
      final creation = CreationDocument(
        id: doc.id,
        title: doc.title.isNotEmpty ? doc.title : 'Received Card',
        type: CreationType.page,
        content: doc.toJson(),
        createdAt: doc.createdAt,
        updatedAt: DateTime.now(),
        pageCount: 1,
        coverGradientKey: 'primary',
        syncStatus: SyncStatus.localOnly,
      );
      await ref
          .read(creationsRepositoryProvider)
          .saveCreationLocally(creation);
      await ref.read(creationsProvider.notifier).loadCreations();
      if (mounted) {
        setState(() => _isSavedToLibrary = true);
        HapticFeedback.lightImpact();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Saved to your Lovio Library! 📚✨'),
          backgroundColor: context.lovioColors.accent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
      }
    } catch (e) {
      debugPrint('savePageToLibrary error: $e');
    }
  }

  // ── share sheet ───────────────────────────────────────────────────────────
  void _openShareSheet() {
    final book = _bookDocument;
    final page = _pageDocument;
    final token = book?.shareToken ?? page?.shareToken ?? '';
    final title =
        book?.frontCover.title ?? page?.title ?? 'A beautiful creation';
    final shareUrl = 'https://lovio-e5990.web.app/p/$token';
    final message =
        '✨ $title\n\nI made this for you on Lovio!\n\n'
        '👉 Open it here:\n$shareUrl\n\n📱 lovio://p/$token';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ShareBottomSheet(
        shareUrl: shareUrl,
        message: message,
        title: title,
        isSaved: _isSavedToLibrary,
        onSave: book != null ? _saveBookToLibrary : _savePageToLibrary,
      ),
    );
  }

  // ── frosted circle button helper ──────────────────────────────────────────
  Widget _frostedBtn({
    required IconData icon,
    required VoidCallback onTap,
    bool accent = false,
  }) {
    final lovio = context.lovioColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accent
                ? lovio.accent.withOpacity(0.85)
                : Colors.white.withOpacity(0.22),
            shape: BoxShape.circle,
            border: Border.all(
                color:
                    Colors.white.withOpacity(accent ? 0.3 : 0.5),
                width: 1.5),
            boxShadow: accent ? lovio.glow : AppShadows.softCard,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(22),
              child: Center(
                child: Icon(icon,
                    color: accent
                        ? Colors.white
                        : const Color(0xFFF0F0F0),
                    size: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;

    // Loading
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0D16),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  gradient: lovio.primaryGradient,
                  shape: BoxShape.circle,
                  boxShadow: lovio.glow),
              child: const Icon(Icons.menu_book_rounded,
                  color: Colors.white, size: 40)),
            const SizedBox(height: 24),
            Text('Opening your book…',
                style: GoogleFonts.playfairDisplay(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 8),
            Text('Connecting to Lovio Cloud ✨',
                style: GoogleFonts.inter(
                    fontSize: 13, color: Colors.white54)),
          ]),
        ),
      );
    }

    // Error
    if (_errorMessage != null ||
        (_bookDocument == null && _pageDocument == null)) {
      return Scaffold(
        backgroundColor: lovio.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: lovio.textPrimary,
            onPressed: _onBack,
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.menu_book_outlined,
                  size: 72,
                  color: lovio.textSecondary.withOpacity(0.4)),
              const SizedBox(height: 20),
              Text('Book Not Available',
                  style: AppTextStyles.headlineSmall(
                      color: lovio.textPrimary)),
              const SizedBox(height: 10),
              Text(
                _errorMessage ??
                    'This link could not be found or has expired.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium(
                    color: lovio.textSecondary),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: () => context.go(AppRoutes.home),
                icon: const Icon(Icons.home_rounded),
                label: const Text('Go Home'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: lovio.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ]),
          ),
        ),
      );
    }

    if (_bookDocument != null) return _buildBookReader();
    return _buildCardReader();
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  BOOK READER  —  full-screen, edge-to-edge, reference-image style
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildBookReader() {
    final book = _bookDocument!;
    final total = book.totalSpreads;

    return PopScope(
      canPop: false,
      onPopInvoked: (d) { if (!d) _onBack(); },
      child: Scaffold(
        backgroundColor: const Color(0xFF07090F),
        body: LayoutBuilder(builder: (context, screen) {
          final mq = MediaQuery.of(context);
          final double screenW = screen.maxWidth;
          final double screenH = screen.maxHeight;

          // ── Bottom nav bar height (always visible) ─────────────────────
          // 56 px pill  +  safe area
          final double navBarH = 56.0 + mq.padding.bottom;

          // ── Book sizing ────────────────────────────────────────────────
          // Book fills full width. Height is constrained by screen minus
          // status-bar and bottom nav bar, keeping the 280×390 aspect ratio.
          const double nW = 280.0, nH = 390.0;
          final double bookAspect = nH / nW;

          // Available vertical space for the book
          final double availH = screenH - mq.padding.top - navBarH;

          // Scale by width first (book fills full screen width)
          double bookW = screenW;
          double bookH = bookW * bookAspect;

          // If height overflows available space, scale down to fit height
          if (bookH > availH) {
            bookH = availH;
            bookW = bookH / bookAspect;
          }

          // Top offset so book starts right below the status bar
          final double bookTop = mq.padding.top;
          final double bookLeft = (screenW - bookW) / 2.0;

          return Stack(children: [
            // ── 1. Animated ambient background ──────────────────────────
            Positioned.fill(
              child: _AnimatedBookBackground(
                document: book,
                spreadIndex: _bookSpreadIndex,
              ),
            ),

            // ── 2. Full-screen book — edge-to-edge ──────────────────────
            Positioned(
              top: bookTop,
              left: bookLeft,
              width: bookW,
              height: bookH,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (_zoomScale > 1.01) {
                    _resetZoom();
                  } else {
                    _toggleControls();
                  }
                },
                onScaleStart: (d) {
                  _zoomScaleStart = _zoomScale;
                  _zoomOffsetStart = _zoomOffset;
                },
                onScaleUpdate: (d) {
                  if (d.pointerCount < 2) return;
                  setState(() {
                    _zoomScale =
                        (_zoomScaleStart * d.scale).clamp(1.0, 3.0);
                    if (_zoomScale > 1.01) {
                      _zoomOffset =
                          _zoomOffsetStart + d.focalPointDelta;
                    }
                  });
                },
                onScaleEnd: (_) {
                  if (_zoomScale < 1.05) _resetZoom();
                },
                child: Transform.translate(
                  offset:
                      _zoomScale > 1.01 ? _zoomOffset : Offset.zero,
                  child: Transform.scale(
                    scale: _zoomScale,
                    child: _FullScreenBookFrame(
                      document: book,
                      spreadIndex: _bookSpreadIndex,
                      onSpreadChanged: (next) {
                        setState(() {
                          _bookSpreadIndex = next;
                          _zoomScale = 1.0;
                          _zoomOffset = Offset.zero;
                        });
                        _showControlsBriefly();
                      },
                      bookW: bookW,
                      bookH: bookH,
                    ),
                  ),
                ),
              ),
            ),

            // ── 3. Bottom navigation bar — always visible ────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildBottomNavBar(total, navBarH, mq.padding.bottom),
            ),

            // ── 4. Floating top-corner controls ─────────────────────────
            // Back button — top left
            Positioned(
              top: mq.padding.top + 8,
              left: 12,
              child: _frostedBtn(
                  icon: Icons.arrow_back_ios_new_rounded, onTap: _onBack),
            ),

            // Menu / options — top right
            Positioned(
              top: mq.padding.top + 8,
              right: 12,
              child: _frostedBtn(
                icon: Icons.more_vert_rounded,
                onTap: _toggleControls,
              ),
            ),

            // ── 5. Share panel — slides up over bottom nav ───────────────
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              bottom: _controlsVisible ? 0 : -(navBarH + 130),
              left: 0,
              right: 0,
              child: _buildSharePanel(navBarH, mq.padding.bottom),
            ),

            // ── 6. Zoom indicator ─────────────────────────────────────────
            if (_zoomScale > 1.1)
              Positioned(
                bottom: navBarH + 12,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.18)),
                    ),
                    child: Text(
                      '${(_zoomScale * 100).round()}%  •  Tap to reset',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      ),
    );
  }

  // ── Bottom navigation pill  < 1/12 > ─────────────────────────────────────
  Widget _buildBottomNavBar(int total, double navBarH, double safePad) {
    final book = _bookDocument!;
    final canPrev = _bookSpreadIndex > 0;
    final canNext = _bookSpreadIndex < total - 1;
    final label = _bookSpreadIndex == 0
        ? 'Cover'
        : _bookSpreadIndex >= total - 1
            ? 'Back'
            : '${_bookSpreadIndex} / ${book.pages.length}';

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: navBarH,
          padding: EdgeInsets.only(bottom: safePad),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.45),
            border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.1))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Prev button
              GestureDetector(
                onTap: canPrev
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() => _bookSpreadIndex--);
                      }
                    : null,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: canPrev
                        ? Colors.white.withOpacity(0.18)
                        : Colors.white.withOpacity(0.06),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white
                            .withOpacity(canPrev ? 0.35 : 0.1)),
                  ),
                  child: Icon(Icons.chevron_left_rounded,
                      color: canPrev ? Colors.white : Colors.white24,
                      size: 26),
                ),
              ),
              const SizedBox(width: 18),
              // Page label pill
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 22, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.22)),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.3),
                ),
              ),
              const SizedBox(width: 18),
              // Next button
              GestureDetector(
                onTap: canNext
                    ? () {
                        HapticFeedback.selectionClick();
                        setState(() => _bookSpreadIndex++);
                      }
                    : null,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: canNext
                        ? Colors.white.withOpacity(0.18)
                        : Colors.white.withOpacity(0.06),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white
                            .withOpacity(canNext ? 0.35 : 0.1)),
                  ),
                  child: Icon(Icons.chevron_right_rounded,
                      color: canNext ? Colors.white : Colors.white24,
                      size: 26),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Share / save panel (slides up when controls tapped) ───────────────────
  Widget _buildSharePanel(double navBarH, double safePad) {
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.fromLTRB(
              20, 14, 20, navBarH + 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            border: Border(
                top: BorderSide(
                    color: Colors.white.withOpacity(0.12))),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SlideToShareBar(
              label: 'Slide to Share',
              releaseLabel: 'Release to Share ✨',
              thumbIcon: Icons.ios_share_rounded,
              height: 52,
              onSlideComplete: () {
                setState(() => _controlsVisible = false);
                _openShareSheet();
              },
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _saveBookToLibrary,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _isSavedToLibrary
                      ? const Color(0xFF059669).withOpacity(0.2)
                      : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isSavedToLibrary
                        ? const Color(0xFF059669).withOpacity(0.5)
                        : Colors.white.withOpacity(0.2),
                  ),
                ),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isSavedToLibrary
                            ? Icons.bookmark_added_rounded
                            : Icons.bookmark_add_rounded,
                        color: _isSavedToLibrary
                            ? const Color(0xFF34D399)
                            : Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isSavedToLibrary
                            ? 'Saved to Library ✓'
                            : 'Save to My Library',
                        style: TextStyle(
                          color: _isSavedToLibrary
                              ? const Color(0xFF34D399)
                              : Colors.white70,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }


  // ═════════════════════════════════════════════════════════════════════════
  //  CARD / PAGE READER
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildCardReader() {
    final doc = _pageDocument!;
    return PopScope(
      canPop: false,
      onPopInvoked: (d) {
        if (!d) _onBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          // Full-screen card
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                if (_revealCtrl.isAnimating) {
                  _revealCtrl.value = 1.0;
                }
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    book.frontCover.title.isNotEmpty
                        ? book.frontCover.title
                        : 'My Book',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.playfairDisplay(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                  Text(spreadLabel,
                      maxLines: 1,
                      style: GoogleFonts.inter(
                          fontSize: 10.5,
                          color: Colors.white60,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (_zoomScale > 1.1) ...[
              _frostedBtn(
                  icon: Icons.zoom_out_rounded, onTap: _resetZoom),
              const SizedBox(width: 6),
            ],
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: Colors.white.withOpacity(0.2)),
              ),
              child: Text(
                '${_bookSpreadIndex + 1} / $total',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 6),
            _frostedBtn(
                icon: Icons.close_rounded, onTap: _toggleControls),
          ]),
        ),
      ),
    );
  }

  Widget _buildBookBottomBar() {
    final safeBottom = MediaQuery.of(context).padding.bottom;
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding:
              EdgeInsets.fromLTRB(20, 14, 20, safeBottom + 16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.42),
            border: Border(
                top: BorderSide(
                    color: Colors.white.withOpacity(0.1))),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Slide to share
            SlideToShareBar(
              label: 'Slide to Share',
              releaseLabel: 'Release to Share ✨',
              thumbIcon: Icons.ios_share_rounded,
              height: 52,
              onSlideComplete: _openShareSheet,
            ),
            const SizedBox(height: 10),
            // Save to library
            GestureDetector(
              onTap: _saveBookToLibrary,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _isSavedToLibrary
                      ? const Color(0xFF059669).withOpacity(0.18)
                      : Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isSavedToLibrary
                        ? const Color(0xFF059669).withOpacity(0.5)
                        : Colors.white.withOpacity(0.18),
                  ),
                ),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isSavedToLibrary
                            ? Icons.bookmark_added_rounded
                            : Icons.bookmark_add_rounded,
                        color: _isSavedToLibrary
                            ? const Color(0xFF34D399)
                            : Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isSavedToLibrary
                            ? 'Saved to Library'
                            : 'Save to My Library',
                        style: TextStyle(
                          color: _isSavedToLibrary
                              ? const Color(0xFF34D399)
                              : Colors.white70,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  CARD / PAGE READER
  // ═════════════════════════════════════════════════════════════════════════
  Widget _buildCardReader() {
    final doc = _pageDocument!;
    return PopScope(
      canPop: false,
      onPopInvoked: (d) {
        if (!d) _onBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          // Full-screen card
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                if (_revealCtrl.isAnimating) {
                  _revealCtrl.value = 1.0;
                }
              },
              child: FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: PageAnimatedBackground(
                    config: doc.background,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top +
                            68.0,
                        bottom:
                            MediaQuery.of(context).padding.bottom +
                                12.0,
                      ),
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 2.5,
                        clipBehavior: Clip.none,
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
          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: ClipRect(
                child: BackdropFilter(
                  filter:
                      ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                        16,
                        MediaQuery.of(context).padding.top + 6,
                        16,
                        10),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.32),
                      border: Border(
                          bottom: BorderSide(
                              color: Colors.white.withOpacity(0.12),
                              width: 0.8)),
                    ),
                    child: Row(children: [
                      _frostedBtn(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: _onBack),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                doc.title.isNotEmpty
                                    ? doc.title
                                    : 'A Romantic Card',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                              Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                            color: Color(0xFFFF4B8B),
                                            shape: BoxShape.circle)),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Interactive Card • Lovio ✨',
                                      style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white
                                              .withOpacity(0.85)),
                                    ),
                                  ]),
                            ]),
                      ),
                      const SizedBox(width: 12),
                      _frostedBtn(
                          icon: Icons.auto_awesome_rounded,
                          onTap: () =>
                              _showCardActionsSheet(context, doc),
                          accent: true),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          // Surprise overlay
          if (!_isSurpriseRevealed || _revealCtrl.isAnimating)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _isSurpriseRevealed,
                child: AnimatedOpacity(
                  opacity: _isSurpriseRevealed ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  child: SurpriseOpeningView(
                    document: doc,
                    onRevealed: () {
                      setState(() => _isSurpriseRevealed = true);
                      _revealCtrl.forward(from: 0.0);
                    },
                    onBack: _onBack,
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  void _showCardActionsSheet(BuildContext context, PageDocument doc) {
    final lovio = context.lovioColors;
    final shareUrl =
        'https://lovio-e5990.web.app/p/${doc.shareToken}';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(20, 14, 20,
            MediaQuery.of(ctx).viewInsets.bottom + 24),
        decoration: BoxDecoration(
          color: lovio.surface,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: AppShadows.floating,
        ),
        child:
            Column(mainAxisSize: MainAxisSize.min, children: [
          Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: lovio.border,
                      borderRadius: BorderRadius.circular(10)))),
          const SizedBox(height: 14),
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  gradient: lovio.primaryGradient,
                  shape: BoxShape.circle),
              child: const Icon(Icons.favorite_rounded,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title.isNotEmpty
                          ? doc.title
                          : 'Shared Card',
                      style: AppTextStyles.titleMedium(
                          color: lovio.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('Created with Love on Lovio ✨',
                        style: AppTextStyles.labelSmall(
                            color: lovio.accent)),
                  ]),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded),
              color: lovio.textSecondary,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ]),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: lovio.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.link_rounded,
                  color: lovio.accent, size: 20),
            ),
            title: const Text('Copy Link',
                style: TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text(shareUrl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    color: lovio.textSecondary)),
            trailing: const Icon(Icons.copy_rounded, size: 18),
            onTap: () {
              Navigator.of(ctx).pop();
              Clipboard.setData(ClipboardData(text: shareUrl));
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: const Text('Link copied! 📋'),
                backgroundColor: lovio.accent,
                behavior: SnackBarBehavior.floating,
              ));
            },
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color:
                      const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(
                _isSavedToLibrary
                    ? Icons.bookmark_added_rounded
                    : Icons.bookmark_add_rounded,
                color: const Color(0xFF10B981),
                size: 20,
              ),
            ),
            title: Text(
                _isSavedToLibrary
                    ? 'Saved in Library'
                    : 'Save to Library',
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
            onTap: () {
              Navigator.of(ctx).pop();
              _savePageToLibrary();
            },
          ),
          if (doc.hasSurpriseIntro)
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: const Color(0xFFFF4B8B)
                        .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.replay_rounded,
                    color: Color(0xFFFF4B8B), size: 20),
              ),
              title: const Text('Replay Surprise Opening',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
              onTap: () {
                Navigator.of(ctx).pop();
                setState(() => _isSurpriseRevealed = false);
                _revealCtrl.reset();
              },
            ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  _ShareBottomSheet
// ═══════════════════════════════════════════════════════════════════════════
class _ShareBottomSheet extends StatelessWidget {
  final String shareUrl;
  final String message;
  final String title;
  final bool isSaved;
  final VoidCallback onSave;

  const _ShareBottomSheet({
    required this.shareUrl,
    required this.message,
    required this.title,
    required this.isSaved,
    required this.onSave,
  });

  static const _channel = MethodChannel('app.lovio/native_share');

  @override
  Widget build(BuildContext context) {
    final lovio = context.lovioColors;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).padding.bottom + 24),
      decoration: BoxDecoration(
        color: lovio.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: AppShadows.floating,
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Center(
            child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: lovio.border,
                    borderRadius: BorderRadius.circular(10)))),
        const SizedBox(height: 14),
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: lovio.primaryGradient,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: lovio.accent.withOpacity(0.3),
                    blurRadius: 12)
              ],
            ),
            child: const Icon(Icons.ios_share_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Share Book',
                      style: GoogleFonts.playfairDisplay(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: lovio.textPrimary)),
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelSmall(
                          color: lovio.textSecondary)),
                ]),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded),
            color: lovio.textSecondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ]),
        const SizedBox(height: 16),
        // Link box
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: lovio.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: lovio.accent.withOpacity(0.25)),
          ),
          child: Row(children: [
            Icon(Icons.link_rounded,
                color: lovio.accent, size: 18),
            const SizedBox(width: 10),
            Expanded(
                child: Text(shareUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        color: lovio.textPrimary,
                        fontWeight: FontWeight.w500))),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: shareUrl));
                HapticFeedback.lightImpact();
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(
                  content: const Text('Link copied!'),
                  backgroundColor: lovio.accent,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  gradient: lovio.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Copy',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        // Share button
        GestureDetector(
          onTap: () async {
            try {
              await _channel.invokeMethod(
                  'shareText', {'text': message, 'title': 'Share via Lovio'});
            } catch (_) {
              Clipboard.setData(ClipboardData(text: message));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content:
                      const Text('Message copied — paste it anywhere!'),
                  backgroundColor: lovio.accent,
                  behavior: SnackBarBehavior.floating,
                ));
              }
            }
          },
          child: Container(
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              gradient: lovio.primaryGradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: lovio.glow,
            ),
            child: const Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.ios_share_rounded,
                    color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Share Now',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Save button
        GestureDetector(
          onTap: () {
            Navigator.of(context).pop();
            onSave();
          },
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: isSaved
                  ? const Color(0xFF059669).withOpacity(0.12)
                  : lovio.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSaved
                    ? const Color(0xFF059669).withOpacity(0.5)
                    : lovio.border,
              ),
            ),
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  isSaved
                      ? Icons.bookmark_added_rounded
                      : Icons.bookmark_add_rounded,
                  color: isSaved
                      ? const Color(0xFF34D399)
                      : lovio.textSecondary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  isSaved ? 'Already Saved' : 'Save to Library',
                  style: TextStyle(
                    color: isSaved
                        ? const Color(0xFF34D399)
                        : lovio.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  _AnimatedBookBackground
// ═══════════════════════════════════════════════════════════════════════════
class _AnimatedBookBackground extends StatefulWidget {
  final MiniBookDocument document;
  final int spreadIndex;

  const _AnimatedBookBackground({
    required this.document,
    required this.spreadIndex,
  });

  @override
  State<_AnimatedBookBackground> createState() =>
      _AnimatedBookBackgroundState();
}

class _AnimatedBookBackgroundState extends State<_AnimatedBookBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _drift;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 12))
      ..repeat(reverse: true);
    _drift = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.document;
    final total = book.totalSpreads;
    final idx = widget.spreadIndex;
    final bool isCover = idx == 0 || idx >= total - 1;
    final MiniBookPage? page = !isCover &&
            idx - 1 >= 0 &&
            idx - 1 < book.pages.length
        ? book.pages[idx - 1]
        : null;

    final List<Color> colors;
    final String? bgImage;

    if (page != null) {
      final raw = (page.backgroundConfig?.gradientColors.length ?? 0) >= 2
          ? page.backgroundConfig!.gradientColors
          : (page.backgroundColors.length >= 2
              ? page.backgroundColors
              : book.frontCover.themeColors);
      colors = raw.map((c) => Color(c)).toList();
      bgImage =
          (page.backgroundConfig?.imagePath?.isNotEmpty ?? false)
              ? page.backgroundConfig!.imagePath
              : page.imagePath;
    } else {
      colors = book.frontCover.themeColors.length >= 2
          ? book.frontCover.themeColors.map((c) => Color(c)).toList()
          : [const Color(0xFF831843), const Color(0xFFDB2777)];
      bgImage = book.frontCover.imagePath;
    }

    final c0 =
        Color.lerp(colors.first, const Color(0xFF07090F), 0.52) ??
            colors.first;
    final c1 =
        Color.lerp(colors.last, const Color(0xFF07090F), 0.62) ??
            colors.last;

    return AnimatedBuilder(
      animation: _drift,
      builder: (context, _) {
        final t = _drift.value;
        return Stack(fit: StackFit.expand, children: [
          // Animated gradient
          AnimatedContainer(
            duration: const Duration(milliseconds: 480),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-0.6 + t * 0.5, -0.8 + t * 0.3),
                end: Alignment(0.6 - t * 0.5, 0.8 - t * 0.3),
                colors: [c0, c1],
              ),
            ),
          ),
          // Blurred background image
          if (bgImage != null && bgImage.isNotEmpty)
            Positioned.fill(
              child: Opacity(
                opacity: 0.28,
                child: ImageFiltered(
                  imageFilter:
                      ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                  child: Transform.scale(
                    scale: 1.08 + t * 0.06,
                    child: _BgImageWidget(imagePath: bgImage),
                  ),
                ),
              ),
            ),
          // Vignette
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(
                      t * 0.2 - 0.1, (1 - t) * 0.2 - 0.1),
                  radius: 1.0,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.55)
                  ],
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  _BgImageWidget
// ═══════════════════════════════════════════════════════════════════════════
class _BgImageWidget extends StatelessWidget {
  final String imagePath;
  const _BgImageWidget({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    if (imagePath.startsWith('data:image')) {
      try {
        final comma = imagePath.indexOf(',');
        final bytes = base64Decode(imagePath.substring(comma + 1));
        return Image.memory(bytes,
            fit: BoxFit.cover, gaplessPlayback: true);
      } catch (_) {
        return const SizedBox.shrink();
      }
    }
    if (imagePath.startsWith('http://') ||
        imagePath.startsWith('https://')) {
      return Image.network(imagePath,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.shrink());
    }
    try {
      return Image.file(File(imagePath),
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.shrink());
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}
