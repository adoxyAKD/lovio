import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../constants/mini_book_templates.dart';
import '../../data/data_sources/remote/firebase_creations_remote_data_source.dart';
import '../../domain/entities/creation_document.dart';
import '../../domain/entities/creation_item.dart';
import '../../domain/entities/mini_book_document.dart';
import '../../domain/entities/page_document.dart';
import 'creations_view_model.dart';

class ShortBookState {
  final MiniBookDocument document;
  final int currentSpreadIndex;
  final String? selectedElementId;
  final List<MiniBookDocument> undoStack;
  final List<MiniBookDocument> redoStack;
  final bool isSaving;
  final bool hasUnsavedChanges;
  final String? statusMessage;

  const ShortBookState({
    required this.document,
    this.currentSpreadIndex = 0,
    this.selectedElementId,
    this.undoStack = const [],
    this.redoStack = const [],
    this.isSaving = false,
    this.hasUnsavedChanges = false,
    this.statusMessage,
  });

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  bool get isFrontCover => currentSpreadIndex == 0;
  bool get isBackCover => currentSpreadIndex >= document.pages.length + 1;
  int get activeInnerPageIndex =>
      (currentSpreadIndex - 1).clamp(0, document.pages.length - 1);

  MiniBookPage? get activeInnerPage =>
      (isFrontCover || isBackCover || document.pages.isEmpty)
          ? null
          : document.pages[activeInnerPageIndex];

  PageElementModel? get selectedElement {
    final page = activeInnerPage;
    if (page == null || selectedElementId == null) return null;
    for (final e in page.elements) {
      if (e.id == selectedElementId) return e;
    }
    return null;
  }

  ShortBookState copyWith({
    MiniBookDocument? document,
    int? currentSpreadIndex,
    String? selectedElementId,
    bool clearSelectedElement = false,
    List<MiniBookDocument>? undoStack,
    List<MiniBookDocument>? redoStack,
    bool? isSaving,
    bool? hasUnsavedChanges,
    String? statusMessage,
  }) {
    return ShortBookState(
      document: document ?? this.document,
      currentSpreadIndex: currentSpreadIndex ?? this.currentSpreadIndex,
      selectedElementId: clearSelectedElement
          ? null
          : (selectedElementId ?? this.selectedElementId),
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
      isSaving: isSaving ?? this.isSaving,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      statusMessage: statusMessage,
    );
  }
}

class ShortBookNotifier extends StateNotifier<ShortBookState> {
  final Uuid _uuid = const Uuid();
  static const String _draftKey = 'lovio_mini_book_draft_v1';
  Future<bool>? _inFlightUpload;

  ShortBookNotifier() : super(ShortBookState(document: _createDefaultBook()));

  static MiniBookDocument _createDefaultBook() {
    final tpl = MiniBookTemplates.allTemplates.first;
    final now = DateTime.now();
    const uuid = Uuid();
    final freshId = uuid.v4();
    final freshToken = 'bk_${uuid.v4().replaceAll('-', '').substring(0, 10)}';
    return tpl.copyWith(
      id: freshId,
      shareToken: freshToken,
      backCover: tpl.backCover.syncedWithFrontCover(tpl.frontCover),
      createdAt: now,
      updatedAt: now,
    );
  }

  void _commitChange(MiniBookDocument next, {bool recordHistory = true}) {
    final nextUndo = recordHistory
        ? [...state.undoStack, state.document]
        : state.undoStack;
    state = state.copyWith(
      document: next.copyWith(updatedAt: DateTime.now()),
      undoStack: recordHistory && nextUndo.length > 25
          ? nextUndo.sublist(nextUndo.length - 25)
          : nextUndo.toList(),
      redoStack: recordHistory ? const [] : state.redoStack,
      hasUnsavedChanges: true,
    );
    unawaited(_saveDraftLocally(state.document));
  }

  void pushHistorySnapshot() {
    final nextUndo = [...state.undoStack, state.document];
    state = state.copyWith(
      undoStack: nextUndo.length > 25
          ? nextUndo.sublist(nextUndo.length - 25)
          : nextUndo,
      redoStack: const [],
    );
  }

  void startFromTemplate(
    MiniBookDocument template, {
    bool freshCopy = true,
  }) {
    final now = DateTime.now();
    final id = freshCopy ? _uuid.v4() : template.id;
    final token = freshCopy
        ? 'bk_${_uuid.v4().replaceAll('-', '').substring(0, 9)}'
        : template.shareToken;
    final copiedPages = template.pages
        .map(
          (p) => p.copyWith(
            id: freshCopy ? _uuid.v4() : p.id,
            elements: freshCopy
                ? p.elements.map((e) => e.copyWith(id: _uuid.v4())).toList()
                : p.elements,
          ),
        )
        .toList();

    final book = template.copyWith(
      id: id,
      shareToken: token,
      pages: copiedPages,
      backCover: template.backCover.syncedWithFrontCover(template.frontCover),
      createdAt: freshCopy ? now : template.createdAt,
      updatedAt: now,
    );

    state = ShortBookState(
      document: book,
      currentSpreadIndex: 0,
      selectedElementId: null,
      undoStack: const [],
      redoStack: const [],
      hasUnsavedChanges: false,
    );
    unawaited(_saveDraftLocally(book));
  }

  void loadExistingBook(MiniBookDocument doc) {
    final synced = doc.copyWith(
      backCover: doc.backCover.syncedWithFrontCover(doc.frontCover),
    );
    state = ShortBookState(
      document: synced,
      currentSpreadIndex: 0,
      selectedElementId: null,
      undoStack: const [],
      redoStack: const [],
      hasUnsavedChanges: false,
    );
  }

  void setCurrentSpread(int index) {
    final maxIdx = state.document.totalSpreads - 1;
    final clamped = index.clamp(0, maxIdx);
    if (clamped != state.currentSpreadIndex || state.selectedElementId != null) {
      state = state.copyWith(
        currentSpreadIndex: clamped,
        clearSelectedElement: true,
      );
    }
  }

  void nextSpread() => setCurrentSpread(state.currentSpreadIndex + 1);
  void previousSpread() => setCurrentSpread(state.currentSpreadIndex - 1);

  void selectPageElement(String? elementId) {
    if (elementId == state.selectedElementId) return;
    if (elementId == null) {
      state = state.copyWith(clearSelectedElement: true);
    } else {
      state = state.copyWith(selectedElementId: elementId);
    }
  }

  void updateBookTitle(String title) {
    updateFrontCover((c) => c.copyWith(title: title));
  }

  /// Updates the Front Cover and automatically propagates the visual identity
  /// (themeColors, coverStyle, textColor, accentColor, fontFamily, badgeEmoji)
  /// to the Back Cover so both covers always stay thematically unified.
  void updateFrontCover(
    MiniBookCoverConfig Function(MiniBookCoverConfig current) transform, {
    bool recordHistory = true,
  }) {
    final updatedCover = transform(state.document.frontCover);
    final syncedBack = state.document.backCover.syncedWithFrontCover(updatedCover);
    _commitChange(
      state.document.copyWith(
        title: updatedCover.title,
        frontCover: updatedCover,
        backCover: syncedBack,
      ),
      recordHistory: recordHistory,
    );
  }

  /// Updates Back Cover content while keeping cover theme consistency synced
  /// with Front Cover.
  void updateBackCover(
    MiniBookBackCoverConfig Function(MiniBookBackCoverConfig current) transform, {
    bool recordHistory = true,
  }) {
    final nextBack = transform(state.document.backCover)
        .syncedWithFrontCover(state.document.frontCover);
    _commitChange(
      state.document.copyWith(backCover: nextBack),
      recordHistory: recordHistory,
    );
  }

  void updateInnerPage(
    int pageIndex,
    MiniBookPage Function(MiniBookPage current) transform, {
    bool recordHistory = true,
  }) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final nextPages = List<MiniBookPage>.from(state.document.pages);
    nextPages[pageIndex] = transform(nextPages[pageIndex]);
    _commitChange(
      state.document.copyWith(pages: nextPages),
      recordHistory: recordHistory,
    );
  }

  int _nextZIndex(MiniBookPage page) {
    if (page.elements.isEmpty) return 1;
    var maxZ = 0;
    for (final e in page.elements) {
      if (e.zIndex > maxZ) maxZ = e.zIndex;
    }
    return maxZ + 1;
  }

  void addPageTextElement(
    int pageIndex, {
    String text = 'Special Note ✨',
  }) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    final id = _uuid.v4();
    final newElem = PageElementModel(
      id: id,
      type: PageElementType.text,
      x: 34,
      y: 168 + (page.elements.length * 14.0) % 90.0,
      text: text,
      fontFamily: page.fontFamily,
      fontSize: 16,
      textColor: page.textColor,
      textAlign: 'center',
      zIndex: _nextZIndex(page),
    );
    updateInnerPage(
      pageIndex,
      (p) => p.copyWith(elements: [...p.elements, newElem]),
    );
    selectPageElement(id);
  }

  void addPagePhotoElement(
    int pageIndex,
    String imagePath, {
    PhotoShape shape = PhotoShape.polaroidFrame,
  }) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    final id = _uuid.v4();
    final newElem = PageElementModel(
      id: id,
      type: PageElementType.photo,
      x: 74,
      y: 118 + (page.elements.length * 12.0) % 80.0,
      width: 132,
      height: 132,
      imagePath: imagePath,
      photoShape: shape,
      borderWidth: 3,
      borderColor: 0xFFFFFFFF,
      zIndex: _nextZIndex(page),
    );
    updateInnerPage(
      pageIndex,
      (p) => p.copyWith(elements: [...p.elements, newElem]),
    );
    selectPageElement(id);
  }

  void addPageStickerElement(int pageIndex, String symbol) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    final id = _uuid.v4();
    final newElem = PageElementModel(
      id: id,
      type: PageElementType.sticker,
      x: 112 + (page.elements.length * 16.0) % 72.0,
      y: 130 + (page.elements.length * 18.0) % 96.0,
      stickerSymbol: symbol,
      stickerAnimation: StickerAnimationEffect.floating,
      zIndex: _nextZIndex(page),
    );
    updateInnerPage(
      pageIndex,
      (p) => p.copyWith(elements: [...p.elements, newElem]),
    );
    selectPageElement(id);
  }

  void updatePageElement(
    int pageIndex,
    String elementId,
    PageElementModel Function(PageElementModel current) transform, {
    bool recordHistory = true,
  }) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    final nextElements = page.elements.map((e) {
      return e.id == elementId ? transform(e) : e;
    }).toList();
    updateInnerPage(
      pageIndex,
      (p) => p.copyWith(elements: nextElements),
      recordHistory: recordHistory,
    );
  }

  void movePageElementLive(
    int pageIndex,
    String elementId,
    double dx,
    double dy,
  ) {
    updatePageElement(
      pageIndex,
      elementId,
      (e) => e.copyWith(
        x: (e.x + dx).clamp(-40.0, 260.0),
        y: (e.y + dy).clamp(0.0, 355.0),
      ),
      recordHistory: false,
    );
  }

  void nudgePageElement(
    int pageIndex,
    String elementId,
    double dx,
    double dy,
  ) {
    updatePageElement(
      pageIndex,
      elementId,
      (e) => e.copyWith(
        x: (e.x + dx).clamp(-40.0, 260.0),
        y: (e.y + dy).clamp(0.0, 355.0),
      ),
    );
  }

  /// Aligns an element relative to the 280 x 390 logical Mini Book page stage.
  void alignPageElement(
    int pageIndex,
    String elementId,
    String alignment,
  ) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    const double bookW = 280.0;
    const double bookH = 390.0;
    updatePageElement(pageIndex, elementId, (e) {
      final double estW = e.type == PageElementType.photo
          ? (e.width * e.scale)
          : (e.type == PageElementType.sticker ? 44.0 * e.scale : 180.0);
      final double estH = e.type == PageElementType.photo
          ? (e.height * e.scale)
          : (e.type == PageElementType.sticker ? 44.0 * e.scale : 42.0);
      switch (alignment) {
        case 'centerH':
          return e.copyWith(x: ((bookW - estW) / 2).clamp(8.0, bookW - 40));
        case 'centerV':
          return e.copyWith(y: ((bookH - estH) / 2).clamp(16.0, bookH - 44));
        case 'left':
          return e.copyWith(x: 20.0);
        case 'right':
          return e.copyWith(x: (bookW - estW - 14.0).clamp(16.0, bookW - 44));
        case 'top':
          return e.copyWith(y: 44.0);
        case 'bottom':
          return e.copyWith(y: (bookH - estH - 28.0).clamp(40.0, bookH - 44));
        default:
          return e;
      }
    });
  }

  void bringPageElementFront(int pageIndex, String elementId) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    final nextZ = _nextZIndex(page);
    updatePageElement(pageIndex, elementId, (e) => e.copyWith(zIndex: nextZ));
  }

  void sendPageElementBack(int pageIndex, String elementId) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    var minZ = 1;
    for (final e in page.elements) {
      if (e.zIndex < minZ) minZ = e.zIndex;
    }
    updatePageElement(
      pageIndex,
      elementId,
      (e) => e.copyWith(zIndex: minZ - 1),
    );
  }

  void duplicatePageElement(int pageIndex, String elementId) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final page = state.document.pages[pageIndex];
    final idx = page.elements.indexWhere((e) => e.id == elementId);
    if (idx < 0) return;
    final src = page.elements[idx];
    final newId = _uuid.v4();
    final copy = src.copyWith(
      id: newId,
      x: (src.x + 16).clamp(0.0, 240.0),
      y: (src.y + 18).clamp(0.0, 340.0),
      zIndex: _nextZIndex(page),
    );
    updateInnerPage(
      pageIndex,
      (p) => p.copyWith(elements: [...p.elements, copy]),
    );
    selectPageElement(newId);
  }

  void deletePageElement(int pageIndex, String elementId) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    updateInnerPage(
      pageIndex,
      (p) => p.copyWith(
        elements: p.elements.where((e) => e.id != elementId).toList(),
      ),
    );
    if (state.selectedElementId == elementId) {
      selectPageElement(null);
    }
  }

  void addInnerPage({MiniBookPageLayout layout = MiniBookPageLayout.photoTopStory}) {
    final pages = List<MiniBookPage>.from(state.document.pages);
    final refPage = pages.isNotEmpty ? pages.last : const MiniBookPage(id: 'p');
    final nextNumber = pages.length + 1;
    final newPage = MiniBookPage(
      id: _uuid.v4(),
      heading: 'Chapter $nextNumber',
      body: 'Write a special memory, reflection, or message for this page...',
      caption: 'Page $nextNumber',
      layout: layout,
      backgroundColors: refPage.backgroundColors,
      textColor: refPage.textColor,
      accentColor: refPage.accentColor,
      fontFamily: refPage.fontFamily,
      fontSize: refPage.fontSize,
      textAlign: refPage.textAlign,
      borderStyle: refPage.borderStyle,
      borderColor: refPage.borderColor,
      borderWidth: refPage.borderWidth,
    );
    pages.add(newPage);
    _commitChange(state.document.copyWith(pages: pages));
    setCurrentSpread(pages.length); // Focus the newly added inner page
  }

  void duplicateInnerPage(int pageIndex) {
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final pages = List<MiniBookPage>.from(state.document.pages);
    final src = pages[pageIndex];
    final copy = src.copyWith(
      id: _uuid.v4(),
      heading: '${src.heading} (Copy)',
      elements: src.elements.map((e) => e.copyWith(id: _uuid.v4())).toList(),
    );
    pages.insert(pageIndex + 1, copy);
    _commitChange(state.document.copyWith(pages: pages));
    setCurrentSpread(pageIndex + 2);
  }

  void deleteInnerPage(int pageIndex) {
    if (state.document.pages.length <= 1) return;
    if (pageIndex < 0 || pageIndex >= state.document.pages.length) return;
    final pages = List<MiniBookPage>.from(state.document.pages)
      ..removeAt(pageIndex);
    _commitChange(state.document.copyWith(pages: pages));
    final nextSpread = state.currentSpreadIndex.clamp(0, pages.length + 1);
    state = state.copyWith(
      currentSpreadIndex: nextSpread,
      clearSelectedElement: true,
    );
  }

  void reorderInnerPages(int oldIndex, int newIndex) {
    final pages = List<MiniBookPage>.from(state.document.pages);
    if (oldIndex < 0 || oldIndex >= pages.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= pages.length) return;
    final moved = pages.removeAt(oldIndex);
    pages.insert(newIndex, moved);
    _commitChange(state.document.copyWith(pages: pages));
  }

  void undo() {
    if (!state.canUndo) return;
    final previous = state.undoStack.last;
    final remainingUndo = state.undoStack.sublist(0, state.undoStack.length - 1);
    final nextRedo = [...state.redoStack, state.document];
    state = state.copyWith(
      document: previous,
      undoStack: remainingUndo,
      redoStack: nextRedo,
      clearSelectedElement: true,
      currentSpreadIndex:
          state.currentSpreadIndex.clamp(0, previous.totalSpreads - 1),
    );
  }

  void redo() {
    if (!state.canRedo) return;
    final restored = state.redoStack.last;
    final remainingRedo = state.redoStack.sublist(0, state.redoStack.length - 1);
    final nextUndo = [...state.undoStack, state.document];
    state = state.copyWith(
      document: restored,
      undoStack: nextUndo,
      redoStack: remainingRedo,
      clearSelectedElement: true,
      currentSpreadIndex:
          state.currentSpreadIndex.clamp(0, restored.totalSpreads - 1),
    );
  }

  Future<void> _saveDraftLocally(MiniBookDocument doc) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode(doc.toJson()));
    } catch (_) {}
  }

  Future<bool> saveToLibrary(
    WidgetRef ref, {
    bool syncToCloud = true,
  }) async {
    state = state.copyWith(isSaving: true, statusMessage: null);
    try {
      final now = DateTime.now();
      final docId = (state.document.id == 'book_initial' ||
              state.document.id.startsWith('tpl_'))
          ? _uuid.v4()
          : state.document.id;
      final token = (state.document.shareToken == 'book_initial' ||
              state.document.shareToken.startsWith('tpl_'))
          ? 'bk_${_uuid.v4().replaceAll('-', '').substring(0, 9)}'
          : state.document.shareToken;

      final updatedBook = state.document.copyWith(
        id: docId,
        shareToken: token,
        backCover: state.document.backCover
            .syncedWithFrontCover(state.document.frontCover),
        updatedAt: now,
      );
      state = state.copyWith(document: updatedBook);

      final creationDoc = CreationDocument(
        id: updatedBook.id,
        title: updatedBook.frontCover.title.trim().isNotEmpty
            ? updatedBook.frontCover.title.trim()
            : updatedBook.title,
        type: CreationType.shortBook,
        content: updatedBook.toJson(),
        createdAt: updatedBook.createdAt,
        updatedAt: now,
        pageCount: updatedBook.totalSpreads,
        coverGradientKey: 'primary',
        syncStatus: SyncStatus.localOnly,
      );

      final repo = ref.read(creationsRepositoryProvider);
      await repo.saveCreationLocally(creationDoc);

      if (syncToCloud) {
        unawaited(
          ref.read(creationsProvider.notifier).uploadToCloud(creationDoc.id),
        );
      }

      unawaited(_saveDraftLocally(updatedBook));
      await ref.read(creationsProvider.notifier).loadCreations();

      state = state.copyWith(
        isSaving: false,
        hasUnsavedChanges: false,
        statusMessage: 'Mini Book saved to Library! 📖',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        statusMessage: 'Could not save Mini Book: $e',
      );
      return false;
    }
  }

  Future<String?> _toDataUriIfLocal(String? path) async {
    if (path == null || path.isEmpty) return path;
    if (path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('data:image')) {
      return path;
    }
    try {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final mime = path.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        return 'data:$mime;base64,${base64Encode(bytes)}';
      }
    } catch (_) {}
    return path;
  }

  /// Prepares base64 photos across covers, pages & layered page elements and
  /// uploads the Mini Book to RTDB & Firestore under its unique shareToken.
  Future<bool> uploadForSharing() {
    final existing = _inFlightUpload;
    if (existing != null) return existing;
    final future = _uploadForSharingInternal();
    _inFlightUpload = future;
    return future.whenComplete(() => _inFlightUpload = null);
  }

  Future<bool> _uploadForSharingInternal() async {
    try {
      final doc = state.document;
      final token = (doc.shareToken.trim().isEmpty ||
              doc.shareToken == 'book_initial' ||
              doc.shareToken.startsWith('tpl_'))
          ? 'bk_${_uuid.v4().replaceAll('-', '').substring(0, 10)}'
          : doc.shareToken.trim();

      final coverImg = await _toDataUriIfLocal(doc.frontCover.imagePath);
      final encodedPages = <MiniBookPage>[];
      for (final p in doc.pages) {
        final img = await _toDataUriIfLocal(p.imagePath);
        final bgImg = p.backgroundConfig?.imagePath != null
            ? await _toDataUriIfLocal(p.backgroundConfig!.imagePath)
            : null;
        final nextElements = <PageElementModel>[];
        for (final el in p.elements) {
          if (el.type == PageElementType.photo && el.imagePath != null) {
            final elImg = await _toDataUriIfLocal(el.imagePath);
            nextElements.add(el.copyWith(imagePath: elImg));
          } else {
            nextElements.add(el);
          }
        }
        encodedPages.add(
          p.copyWith(
            imagePath: img,
            backgroundConfig: p.backgroundConfig?.copyWith(imagePath: bgImg),
            elements: nextElements,
          ),
        );
      }

      final uploadDoc = doc.copyWith(
        shareToken: token,
        frontCover: doc.frontCover.copyWith(imagePath: coverImg),
        backCover: doc.backCover.syncedWithFrontCover(doc.frontCover),
        pages: encodedPages,
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(document: uploadDoc);
      unawaited(_saveDraftLocally(uploadDoc));

      final payload = uploadDoc.toJson();
      final body = jsonEncode(payload);

      bool rtdbOk = false;
      try {
        final rtdbUrl = Uri.parse(
          '${FirebaseCreationsRemoteDataSource.rtdbBaseUrl}/shared_pages/$token.json',
        );
        final res = await http
            .put(rtdbUrl,
                headers: {'Content-Type': 'application/json'}, body: body)
            .timeout(const Duration(seconds: 25));
        rtdbOk = res.statusCode >= 200 && res.statusCode < 300;
      } catch (e) {
        debugPrint('RTDB MiniBook upload notice: $e');
      }

      bool fsOk = false;
      try {
        if (Firebase.apps.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('shared_pages')
              .doc(token)
              .set(payload)
              .timeout(const Duration(seconds: 18));
          fsOk = true;
        }
      } catch (e) {
        debugPrint('Firestore MiniBook upload notice: $e');
      }

      return rtdbOk || fsOk;
    } catch (e) {
      debugPrint('uploadForSharing MiniBook error: $e');
      return false;
    }
  }
}

final shortBookProvider =
    StateNotifierProvider<ShortBookNotifier, ShortBookState>((ref) {
  return ShortBookNotifier();
});
