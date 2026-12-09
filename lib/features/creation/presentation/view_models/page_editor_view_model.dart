import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../data/data_sources/remote/firebase_creations_remote_data_source.dart';
import '../../domain/entities/creation_document.dart';
import '../../domain/entities/creation_item.dart';
import '../../domain/entities/page_document.dart';
import '../../constants/page_editor_assets.dart';
import 'creations_view_model.dart';

class PageEditorState {
  final PageDocument document;
  final List<PageDocument> undoStack;
  final List<PageDocument> redoStack;
  final String? selectedElementId;
  final bool isSaving;
  final bool hasUnsavedChanges;
  final String? statusMessage;

  const PageEditorState({
    required this.document,
    this.undoStack = const [],
    this.redoStack = const [],
    this.selectedElementId,
    this.isSaving = false,
    this.hasUnsavedChanges = false,
    this.statusMessage,
  });

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  PageElementModel? get selectedElement {
    if (selectedElementId == null) return null;
    try {
      return document.elements.firstWhere((e) => e.id == selectedElementId);
    } catch (_) {
      return null;
    }
  }

  PageEditorState copyWith({
    PageDocument? document,
    List<PageDocument>? undoStack,
    List<PageDocument>? redoStack,
    String? selectedElementId,
    bool clearSelectedElement = false,
    bool? isSaving,
    bool? hasUnsavedChanges,
    String? statusMessage,
  }) {
    return PageEditorState(
      document: document ?? this.document,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
      selectedElementId: clearSelectedElement
          ? null
          : (selectedElementId ?? this.selectedElementId),
      isSaving: isSaving ?? this.isSaving,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      statusMessage: statusMessage,
    );
  }
}

final pageEditorProvider =
    StateNotifierProvider<PageEditorNotifier, PageEditorState>((ref) {
  return PageEditorNotifier();
});

class PageEditorNotifier extends StateNotifier<PageEditorState> {
  static const String _draftKey = 'lovio_page_draft_v1';
  static const String _draftsListKey = 'lovio_page_drafts_v1';
  final Uuid _uuid = const Uuid();

  PageEditorNotifier()
      : super(
          PageEditorState(
            document: PageDocument(
              id: const Uuid().v4(),
              title: 'Cherished Moment',
              shareToken: const Uuid().v4().substring(0, 8),
              createdAt: DateTime.now(),
              updatedAt: DateTime.now(),
              background: const PageBackgroundConfig(
                type: PageBackgroundType.gradient,
                gradientColors: [0xFFFDE8E9, 0xFFE9D8FD],
                animationEffect: BackgroundAnimationEffect.floatingPetals,
              ),
            ),
          ),
        );

  void startNewPage({
    String? title,
    String? message,
    bool hasSurpriseIntro = true,
  }) {
    final pageId = _uuid.v4();
    final token = _uuid.v4().replaceAll('-', '').substring(0, 10);

    final List<PageElementModel> initialElements = [];

    // If initial text/message was supplied in write screen, add as the primary message element
    if (message != null && message.trim().isNotEmpty) {
      initialElements.add(
        PageElementModel(
          id: _uuid.v4(),
          type: PageElementType.text,
          x: 20,
          y: 60,
          text: message.trim(),
          fontFamily: 'Playfair Display',
          fontSize: 20,
          textColor: 0xFF0F172A, // Midnight Navy (Sharp & High Contrast)
          textAlign: 'center',
          isItalic: true,
          zIndex: 1,
        ),
      );
    }

    final now = DateTime.now();
    state = PageEditorState(
      document: PageDocument(
        id: pageId,
        title: (title != null && title.trim().isNotEmpty)
            ? title.trim()
            : 'My Cherished Page',
        writtenMessage: message?.trim() ?? '',
        shareToken: token,
        hasSurpriseIntro: hasSurpriseIntro,
        createdAt: now,
        updatedAt: now,
        elements: initialElements,
        background: const PageBackgroundConfig(
          type: PageBackgroundType.gradient,
          gradientColors: [0xFFF6B8C8, 0xFFEC8FA8],
          animationEffect: BackgroundAnimationEffect.floatingPetals,
        ),
      ),
      undoStack: [],
      redoStack: [],
      hasUnsavedChanges: true,
    );

    // Save initial draft
    saveDraft();
  }

  void setHasSurpriseIntro(bool value) {
    if (state.document.hasSurpriseIntro == value) return;
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(
        hasSurpriseIntro: value,
        updatedAt: DateTime.now(),
      ),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  /// Updates title and primary message on the active document without resetting
  /// any previously configured surprise intro, theme, or canvas settings.
  void applyContentStep({
    required String title,
    required String message,
  }) {
    continueDraftWithContent(
      state.document,
      title: title,
      message: message,
    );
  }

  /// Load an existing document from library or draft without duplicating elements
  void loadDocument(PageDocument doc) {
    // Automatically de-duplicate any repeating identical text elements
    final seenCoords = <String>{};
    final seenTextBodies = <String>{};
    final uniqueElements = <PageElementModel>[];

    for (final elem in doc.elements) {
      if (elem.type == PageElementType.text) {
        final textTrimmed = elem.text?.trim() ?? '';
        if (textTrimmed.isNotEmpty) {
          // If long text (e.g. prompt or written message) was duplicated across elements, keep only the first one
          if (textTrimmed.length > 12 && seenTextBodies.contains(textTrimmed)) {
            continue;
          }
          seenTextBodies.add(textTrimmed);
        }

        final coordKey = '${elem.x.round()}_${elem.y.round()}';
        if (seenCoords.contains(coordKey)) {
          continue;
        }
        seenCoords.add(coordKey);
      }
      uniqueElements.add(elem);
    }

    final repairedToken =
        (doc.shareToken.trim().isEmpty || doc.shareToken.trim() == 'p_token')
            ? _uuid.v4().replaceAll('-', '').substring(0, 10)
            : doc.shareToken.trim();
    final cleanedDoc = doc.copyWith(
      shareToken: repairedToken,
      elements: uniqueElements,
    );

    state = PageEditorState(
      document: cleanedDoc,
      undoStack: [],
      redoStack: [],
      hasUnsavedChanges: false,
    );
    saveDraft();
  }

  void _pushHistory() {
    final newUndo = List<PageDocument>.from(state.undoStack)..add(state.document);
    if (newUndo.length > 25) {
      newUndo.removeAt(0);
    }
    state = state.copyWith(
      undoStack: newUndo,
      redoStack: [], // New action clears redo stack
      hasUnsavedChanges: true,
    );
  }

  void undo() {
    if (!state.canUndo) return;
    final newUndo = List<PageDocument>.from(state.undoStack);
    final prevDoc = newUndo.removeLast();
    final newRedo = List<PageDocument>.from(state.redoStack)..add(state.document);
    final keepSelected = state.selectedElementId != null &&
        prevDoc.elements.any((e) => e.id == state.selectedElementId);

    state = state.copyWith(
      document: prevDoc,
      undoStack: newUndo,
      redoStack: newRedo,
      clearSelectedElement: !keepSelected,
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void redo() {
    if (!state.canRedo) return;
    final newRedo = List<PageDocument>.from(state.redoStack);
    final nextDoc = newRedo.removeLast();
    final newUndo = List<PageDocument>.from(state.undoStack)..add(state.document);
    final keepSelected = state.selectedElementId != null &&
        nextDoc.elements.any((e) => e.id == state.selectedElementId);

    state = state.copyWith(
      document: nextDoc,
      undoStack: newUndo,
      redoStack: newRedo,
      clearSelectedElement: !keepSelected,
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  /// Explicitly records an undo checkpoint before a continuous slider or gesture.
  void pushHistoryCheckpoint() {
    _pushHistory();
  }

  /// Live-updates an element without pushing to the undo stack (pair with [pushHistoryCheckpoint]).
  void updateElementLive(
      String id, PageElementModel Function(PageElementModel) updater) {
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return updater(e);
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
  }

  void setTitle(String title) {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(title: title),
    );
    saveDraft();
  }

  void setWrittenMessage(String message) {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(writtenMessage: message),
    );
    saveDraft();
  }

  void setBackground(PageBackgroundConfig bg) {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(background: bg),
    );
    saveDraft();
  }

  /// Live background updates for sliders/gestures without flooding undo stack.
  void updateBackgroundLive(PageBackgroundConfig bg) {
    state = state.copyWith(
      document: state.document.copyWith(background: bg),
      hasUnsavedChanges: true,
    );
  }

  void removeBackgroundImage() {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(
        background: state.document.background.copyWith(
          clearImagePath: true,
          imageOpacity: 1.0,
          imageScale: 1.0,
          imageOffsetX: 0.0,
          imageOffsetY: 0.0,
          imageFit: 'cover',
        ),
      ),
    );
    saveDraft();
  }

  void resetBackground() {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(
        background: const PageBackgroundConfig(
          type: PageBackgroundType.gradient,
          gradientColors: [0xFFF6B8C8, 0xFFEC8FA8],
          animationEffect: BackgroundAnimationEffect.floatingPetals,
        ),
      ),
    );
    saveDraft();
  }

  void setOpeningStyle(OpeningRevealStyle style) {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(
        openingStyle: style,
        updatedAt: DateTime.now(),
      ),
    );
    saveDraft();
  }

  void setOccasion(CardOccasion occasion) {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(
        occasion: occasion,
        updatedAt: DateTime.now(),
      ),
    );
    saveDraft();
  }

  void setOpeningScreenConfig({
    String? introText,
    String? fontFamily,
    int? textColor,
    String? textAlign,
    bool pushHistory = true,
  }) {
    if (pushHistory) {
      _pushHistory();
    }
    state = state.copyWith(
      document: state.document.copyWith(
        openingIntroText: introText ?? state.document.openingIntroText,
        openingFontFamily: fontFamily ?? state.document.openingFontFamily,
        openingTextColor: textColor ?? state.document.openingTextColor,
        openingTextAlign: textAlign ?? state.document.openingTextAlign,
        updatedAt: DateTime.now(),
      ),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void updateSurpriseConfig(
    SurpriseConfig config, {
    bool pushHistory = true,
  }) {
    if (pushHistory) {
      _pushHistory();
    }
    state = state.copyWith(
      document: state.document.copyWith(
        surpriseConfig: config,
        updatedAt: DateTime.now(),
      ),
      hasUnsavedChanges: true,
    );
    if (pushHistory) {
      saveDraft();
    }
  }

  void resetSurpriseConfig() {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(
        openingStyle: OpeningRevealStyle.romanticPinkEnvelope,
        occasion: CardOccasion.love,
        openingIntroText: '',
        openingFontFamily: 'Playfair Display',
        openingTextColor: 0xFFFFFFFF,
        openingTextAlign: 'center',
        surpriseConfig: const SurpriseConfig(),
        updatedAt: DateTime.now(),
      ),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void updateShareConfig(ShareCustomization config) {
    state = state.copyWith(
      document: state.document.copyWith(
        shareConfig: config,
        updatedAt: DateTime.now(),
      ),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void selectElement(String? id) {
    state = state.copyWith(
      selectedElementId: id,
      clearSelectedElement: id == null,
    );
  }

  void addElement(PageElementModel element) {
    _pushHistory();
    final newElements = List<PageElementModel>.from(state.document.elements)
      ..add(element);
    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      selectedElementId: element.id,
    );
    saveDraft();
  }

  void addText({
    String text = PageEditorAssets.defaultNewTextElement,
    String fontFamily = 'Playfair Display',
    double fontSize = 18,
    int color = 0xFF0F172A,
  }) {
    final element = PageElementModel(
      id: _uuid.v4(),
      type: PageElementType.text,
      x: 40,
      y: 120 + (state.document.elements.length * 30.0) % 200,
      text: text,
      fontFamily: fontFamily,
      fontSize: fontSize,
      textColor: color,
      zIndex: state.document.elements.length + 1,
    );
    addElement(element);
  }

  void addPhoto(String imagePath, {PhotoShape shape = PhotoShape.roundedRectangle}) {
    final element = PageElementModel(
      id: _uuid.v4(),
      type: PageElementType.photo,
      imagePath: imagePath,
      photoShape: shape,
      x: 90,
      y: 160,
      width: 180,
      height: 180,
      zIndex: state.document.elements.length + 1,
    );
    addElement(element);
  }

  void addSticker(String symbol, {StickerAnimationEffect animation = StickerAnimationEffect.floating}) {
    final element = PageElementModel(
      id: _uuid.v4(),
      type: PageElementType.sticker,
      stickerSymbol: symbol,
      stickerAnimation: animation,
      x: 144 + ((state.document.elements.length * 16.0) % 64) - 32,
      y: 120 + (state.document.elements.length * 32.0) % 220,
      scale: 1.0,
      zIndex: state.document.elements.length + 1,
    );
    addElement(element);
  }

  void updateElement(String id, PageElementModel Function(PageElementModel) updater) {
    _pushHistory();
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return updater(e);
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
    );
    saveDraft();
  }

  void updateElementPosition(String id, Offset delta) {
    // Note: To avoid saturating undo stack on every micro drag event,
    // we directly mutate position without pushHistory here;
    // calling finishDrag will push history or user can undo discretely.
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(
          x: (e.x + delta.dx).clamp(-50.0, 600.0),
          y: (e.y + delta.dy).clamp(-50.0, 4000.0),
        );
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
  }

  void recordGestureCommit() {
    _pushHistory();
    saveDraft();
  }

  void updateElementScaleLive(String id, double scale) {
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(scale: scale.clamp(0.25, 4.0));
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
  }

  void updateElementRotationLive(String id, double rotation) {
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(rotation: rotation);
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
  }

  /// Atomically commits a drag/pinch/rotate gesture: snapshots the pre-gesture
  /// document onto the undo stack BEFORE mutating coordinates.
  void commitElementTransform(
    String id, {
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) {
    PageElementModel? current;
    for (final e in state.document.elements) {
      if (e.id == id) {
        current = e;
        break;
      }
    }
    if (current == null) return;

    final nextX = (x ?? current.x).clamp(-160.0, 480.0);
    final nextY = (y ?? current.y).clamp(-160.0, 3800.0);
    final nextScale = (scale ?? current.scale).clamp(0.25, 4.0);
    final nextRot = rotation ?? current.rotation;

    if ((nextX - current.x).abs() < 0.05 &&
        (nextY - current.y).abs() < 0.05 &&
        (nextScale - current.scale).abs() < 0.002 &&
        (nextRot - current.rotation).abs() < 0.002) {
      return;
    }

    _pushHistory();
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(
          x: nextX,
          y: nextY,
          scale: nextScale,
          rotation: nextRot,
        );
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void setElementExactPosition(String id, double x, double y,
      {bool recordHistory = false}) {
    if (recordHistory) _pushHistory();
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(
          x: x.clamp(-160.0, 600.0),
          y: y.clamp(-160.0, 4000.0),
        );
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
    if (recordHistory) saveDraft();
  }

  void alignElementCenterHorizontal(
      String id, double canvasWidth, double elementWidth) {
    _pushHistory();
    final targetX = (canvasWidth - elementWidth) / 2;
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(x: targetX);
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void alignElementCenterVertical(
      String id, double canvasHeight, double elementHeight) {
    _pushHistory();
    final targetY = (canvasHeight - elementHeight) / 2;
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(y: targetY);
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void nudgeElement(String id, double dx, double dy) {
    _pushHistory();
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(
          x: (e.x + dx).clamp(-50.0, 600.0),
          y: (e.y + dy).clamp(-50.0, 4000.0),
        );
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void rotateElementStep(String id, double angleInDegrees) {
    _pushHistory();
    final radDelta = angleInDegrees * math.pi / 180.0;
    final newElements = state.document.elements.map((e) {
      if (e.id == id) {
        return e.copyWith(rotation: (e.rotation + radDelta) % (2 * math.pi));
      }
      return e;
    }).toList();

    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      hasUnsavedChanges: true,
    );
    saveDraft();
  }

  void updateElementScale(String id, double scale) {
    updateElement(id, (e) => e.copyWith(scale: scale.clamp(0.25, 4.0)));
  }

  void updateElementRotation(String id, double rotation) {
    updateElement(id, (e) => e.copyWith(rotation: rotation));
  }

  void bringToFront(String id) {
    _pushHistory();
    final elements = List<PageElementModel>.from(state.document.elements);
    final idx = elements.indexWhere((e) => e.id == id);
    if (idx != -1) {
      final elem = elements.removeAt(idx);
      elements.add(elem);
      final normalized = [
        for (int i = 0; i < elements.length; i++)
          elements[i].copyWith(zIndex: i + 1),
      ];
      state = state.copyWith(
        document: state.document.copyWith(elements: normalized),
      );
      saveDraft();
    }
  }

  void sendToBack(String id) {
    _pushHistory();
    final elements = List<PageElementModel>.from(state.document.elements);
    final idx = elements.indexWhere((e) => e.id == id);
    if (idx != -1) {
      final elem = elements.removeAt(idx);
      elements.insert(0, elem);
      final normalized = [
        for (int i = 0; i < elements.length; i++)
          elements[i].copyWith(zIndex: i + 1),
      ];
      state = state.copyWith(
        document: state.document.copyWith(elements: normalized),
      );
      saveDraft();
    }
  }

  void duplicateElement(String id) {
    _pushHistory();
    final elem = state.document.elements.firstWhere((e) => e.id == id);
    final duplicated = elem.copyWith(
      id: _uuid.v4(),
      x: elem.x + 20,
      y: elem.y + 20,
      zIndex: state.document.elements.length + 1,
    );
    final newElements = List<PageElementModel>.from(state.document.elements)
      ..add(duplicated);
    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      selectedElementId: duplicated.id,
    );
    saveDraft();
  }

  void deleteElement(String id) {
    _pushHistory();
    final newElements =
        state.document.elements.where((e) => e.id != id).toList();
    state = state.copyWith(
      document: state.document.copyWith(elements: newElements),
      clearSelectedElement: state.selectedElementId == id,
    );
    saveDraft();
  }

  void clearCanvas() {
    _pushHistory();
    state = state.copyWith(
      document: state.document.copyWith(elements: []),
      clearSelectedElement: true,
    );
    saveDraft();
  }

  void toggleShareable(bool isShareable) {
    state = state.copyWith(
      document: state.document.copyWith(isShareable: isShareable),
    );
    saveDraft();
  }

  // Autosave Draft
  Future<void> saveDraft() async {
    try {
      await _persistDraftDocument(state.document);
    } catch (_) {
      // Ignored for draft
    }
  }

  Future<void> _persistDraftDocument(PageDocument doc) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(doc.toJson());
    await prefs.setString(_draftKey, jsonStr);

    final hasContent = doc.writtenMessage.trim().isNotEmpty ||
        doc.elements.isNotEmpty ||
        (doc.title.trim().isNotEmpty &&
            doc.title != 'Cherished Moment' &&
            doc.title != 'My Cherished Page');
    if (!hasContent) return;

    final existing = await _readDraftsList(prefs);
    existing.removeWhere((d) => d.id == doc.id);
    existing.insert(0, doc.copyWith(updatedAt: DateTime.now()));
    if (existing.length > 10) {
      existing.removeRange(10, existing.length);
    }
    await prefs.setString(
      _draftsListKey,
      jsonEncode(existing.map((d) => d.toJson()).toList()),
    );
  }

  Future<List<PageDocument>> _readDraftsList(SharedPreferences prefs) async {
    final listStr = prefs.getString(_draftsListKey);
    if (listStr == null || listStr.isEmpty) return [];
    try {
      final decoded = jsonDecode(listStr) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(PageDocument.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch all available unsaved drafts sorted newest-first
  Future<List<PageDocument>> getAvailableDrafts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final drafts = await _readDraftsList(prefs);

      // Include legacy single draft key if not already present
      final singleStr = prefs.getString(_draftKey);
      if (singleStr != null && singleStr.isNotEmpty) {
        try {
          final singleDoc =
              PageDocument.fromJson(jsonDecode(singleStr) as Map<String, dynamic>);
          if (!drafts.any((d) => d.id == singleDoc.id)) {
            drafts.add(singleDoc);
          }
        } catch (_) {}
      }

      // Keep only meaningful drafts
      final filtered = drafts.where((d) {
        return d.writtenMessage.trim().isNotEmpty ||
            d.elements.isNotEmpty ||
            (d.title.trim().isNotEmpty &&
                d.title != 'Cherished Moment' &&
                d.title != 'My Cherished Page');
      }).toList();

      filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return filtered;
    } catch (_) {
      return [];
    }
  }

  /// Auto-save written content from the Create Content page without navigating
  Future<PageDocument?> saveWriteDraft({
    PageDocument? existingDraft,
    required String title,
    required String message,
  }) async {
    final trimmedTitle = title.trim();
    final trimmedMessage = message.trim();
    if (trimmedTitle.isEmpty && trimmedMessage.isEmpty) return existingDraft;

    final now = DateTime.now();
    PageDocument doc;
    if (existingDraft != null) {
      final updatedElements = List<PageElementModel>.from(existingDraft.elements);
      final textIndex =
          updatedElements.indexWhere((e) => e.type == PageElementType.text);
      if (textIndex != -1 && trimmedMessage.isNotEmpty) {
        updatedElements[textIndex] =
            updatedElements[textIndex].copyWith(text: trimmedMessage);
      } else if (textIndex == -1 && trimmedMessage.isNotEmpty) {
        updatedElements.insert(
          0,
          PageElementModel(
            id: _uuid.v4(),
            type: PageElementType.text,
            x: 20,
            y: 60,
            text: trimmedMessage,
            fontFamily: 'Playfair Display',
            fontSize: 20,
            textColor: 0xFF0F172A,
            textAlign: 'center',
            isItalic: true,
            zIndex: 1,
          ),
        );
      }
      doc = existingDraft.copyWith(
        title: trimmedTitle.isNotEmpty ? trimmedTitle : existingDraft.title,
        writtenMessage: trimmedMessage,
        elements: updatedElements,
        updatedAt: now,
      );
    } else {
      final pageId = _uuid.v4();
      final token = _uuid.v4().replaceAll('-', '').substring(0, 10);
      doc = PageDocument(
        id: pageId,
        title: trimmedTitle.isNotEmpty ? trimmedTitle : 'A Note For You',
        writtenMessage: trimmedMessage,
        shareToken: token,
        createdAt: now,
        updatedAt: now,
        elements: trimmedMessage.isNotEmpty
            ? [
                PageElementModel(
                  id: _uuid.v4(),
                  type: PageElementType.text,
                  x: 20,
                  y: 60,
                  text: trimmedMessage,
                  fontFamily: 'Playfair Display',
                  fontSize: 20,
                  textColor: 0xFF0F172A,
                  textAlign: 'center',
                  isItalic: true,
                  zIndex: 1,
                ),
              ]
            : const [],
        background: const PageBackgroundConfig(
          type: PageBackgroundType.gradient,
          gradientColors: [0xFFF6B8C8, 0xFFEC8FA8],
          animationEffect: BackgroundAnimationEffect.floatingPetals,
        ),
      );
    }

    try {
      await _persistDraftDocument(doc);
    } catch (_) {}
    return doc;
  }

  /// Continue an existing unsaved draft with updated title & message while preserving canvas elements
  void continueDraftWithContent(
    PageDocument draft, {
    required String title,
    required String message,
  }) {
    final trimmedTitle = title.trim();
    final trimmedMessage = message.trim();
    final updatedElements = List<PageElementModel>.from(draft.elements);
    final textIndex =
        updatedElements.indexWhere((e) => e.type == PageElementType.text);

    if (trimmedMessage.isNotEmpty) {
      if (textIndex != -1) {
        updatedElements[textIndex] =
            updatedElements[textIndex].copyWith(text: trimmedMessage);
      } else {
        updatedElements.insert(
          0,
          PageElementModel(
            id: _uuid.v4(),
            type: PageElementType.text,
            x: 20,
            y: 60,
            text: trimmedMessage,
            fontFamily: 'Playfair Display',
            fontSize: 20,
            textColor: 0xFF0F172A,
            textAlign: 'center',
            isItalic: true,
            zIndex: 1,
          ),
        );
      }
    }

    final updatedDoc = draft.copyWith(
      title: trimmedTitle.isNotEmpty ? trimmedTitle : draft.title,
      writtenMessage: trimmedMessage,
      elements: updatedElements,
      updatedAt: DateTime.now(),
    );

    loadDocument(updatedDoc);
  }

  /// Delete a single draft by ID from local storage
  Future<void> deleteDraftById(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final drafts = await _readDraftsList(prefs);
      drafts.removeWhere((d) => d.id == id);
      await prefs.setString(
        _draftsListKey,
        jsonEncode(drafts.map((d) => d.toJson()).toList()),
      );

      final singleStr = prefs.getString(_draftKey);
      if (singleStr != null && singleStr.isNotEmpty) {
        try {
          final singleDoc =
              PageDocument.fromJson(jsonDecode(singleStr) as Map<String, dynamic>);
          if (singleDoc.id == id) {
            if (drafts.isNotEmpty) {
              await prefs.setString(_draftKey, jsonEncode(drafts.first.toJson()));
            } else {
              await prefs.remove(_draftKey);
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<bool> loadDraftIfExists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_draftKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        final loaded = PageDocument.fromJson(map);
        state = PageEditorState(
          document: loaded,
          undoStack: [],
          redoStack: [],
          hasUnsavedChanges: false,
        );
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
      await prefs.remove(_draftsListKey);
    } catch (_) {}
  }

  // Screen 4: Save to My Library with Local First & Firebase Sync
  Future<bool> saveToLibrary(WidgetRef ref, {bool syncToCloud = true}) async {
    state = state.copyWith(isSaving: true);
    try {
      // Read providers synchronously BEFORE async gaps so WidgetRef stays safe
      final repo = ref.read(creationsRepositoryProvider);
      final creationsNotifier = ref.read(creationsProvider.notifier);

      final doc = state.document.copyWith(
        updatedAt: DateTime.now(),
      );

      final creationDoc = CreationDocument(
        id: doc.id,
        title: doc.title.isNotEmpty ? doc.title : 'My Cherished Page',
        type: CreationType.page,
        content: doc.toJson(),
        createdAt: doc.createdAt,
        updatedAt: DateTime.now(),
        pageCount: 1,
        coverGradientKey: 'primary',
        syncStatus: SyncStatus.localOnly,
      );

      // Save locally into Creations Repository (Atomic local-first save)
      await repo.saveCreationLocally(creationDoc);

      // Reload creations cleanly before kicking off cloud sync
      await creationsNotifier.loadCreations();

      // Clear temporary in-progress draft once persisted in Library
      await clearDraft();

      // Cloud upload in background without blocking UI
      if (syncToCloud) {
        unawaited(
          creationsNotifier.uploadToCloud(creationDoc.id).catchError((_) {}),
        );
      }

      state = state.copyWith(
        document: doc,
        isSaving: false,
        hasUnsavedChanges: false,
        statusMessage: 'Saved to My Library successfully! ✨',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        statusMessage: 'Error saving: $e',
      );
      return false;
    }
  }

  /// Creates an independent duplicate copy of the active card in My Library
  /// with its own unique ID and shareToken, leaving the current preview untouched.
  Future<PageDocument?> duplicateCurrentCard(WidgetRef ref) async {
    try {
      final now = DateTime.now();
      final src = state.document;
      final baseTitle =
          src.title.trim().isNotEmpty ? src.title.trim() : 'My Cherished Page';
      final duplicateTitle = baseTitle.endsWith('(Copy)')
          ? baseTitle
          : '$baseTitle (Copy)';
      final duplicateId = _uuid.v4();
      final duplicateToken = _uuid.v4().replaceAll('-', '').substring(0, 10);

      final clonedElements = src.elements
          .map((e) => e.copyWith(id: _uuid.v4()))
          .toList();

      final duplicatedDoc = src.copyWith(
        id: duplicateId,
        title: duplicateTitle,
        shareToken: duplicateToken,
        elements: clonedElements,
        createdAt: now,
        updatedAt: now,
        isPostedToFeed: false,
        viewsCount: 0,
      );

      final creationDoc = CreationDocument(
        id: duplicatedDoc.id,
        title: duplicatedDoc.title,
        type: CreationType.page,
        content: duplicatedDoc.toJson(),
        createdAt: now,
        updatedAt: now,
        pageCount: 1,
        coverGradientKey: 'primary',
        syncStatus: SyncStatus.localOnly,
      );

      final repo = ref.read(creationsRepositoryProvider);
      await repo.saveCreationLocally(creationDoc);
      await ref.read(creationsProvider.notifier).loadCreations();
      return duplicatedDoc;
    } catch (e) {
      debugPrint('duplicateCurrentCard error: $e');
      return null;
    }
  }

  // Screen 5: Post to Public Feed
  Future<bool> postToPublicFeed(WidgetRef ref) async {
    state = state.copyWith(isSaving: true);
    try {
      final updated = state.document.copyWith(
        isPostedToFeed: true,
        isShareable: true,
        updatedAt: DateTime.now(),
      );

      state = state.copyWith(document: updated);

      // Save locally & sync to cloud
      await saveToLibrary(ref, syncToCloud: true);
      await uploadForSharing();

      state = state.copyWith(
        isSaving: false,
        statusMessage: 'Posted to Lovio Feed successfully! 🌟',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        statusMessage: 'Could not post to feed: $e',
      );
      return false;
    }
  }

  /// Upload the active page to Firebase Realtime Database and Cloud Firestore under its shareToken
  Future<bool> uploadForSharing() async {
    try {
      final doc = state.document;

      // Encode local images to base64 data URI so recipients on web & other phones can view them
      final updatedElements = <PageElementModel>[];
      for (final elem in doc.elements) {
        if (elem.type == PageElementType.photo &&
            elem.imagePath != null &&
            elem.imagePath!.isNotEmpty &&
            !elem.imagePath!.startsWith('http://') &&
            !elem.imagePath!.startsWith('https://') &&
            !elem.imagePath!.startsWith('data:image')) {
          try {
            final file = File(elem.imagePath!);
            if (await file.exists()) {
              final bytes = await file.readAsBytes();
              final base64String = base64Encode(bytes);
              final mimeType = elem.imagePath!.toLowerCase().endsWith('.png')
                  ? 'image/png'
                  : 'image/jpeg';
              final dataUri = 'data:$mimeType;base64,$base64String';
              updatedElements.add(elem.copyWith(imagePath: dataUri));
              continue;
            }
          } catch (e) {
            debugPrint('Error converting photo to data URI for sharing: $e');
          }
        }
        updatedElements.add(elem);
      }

      // Encode local background image if present so web & other devices render it
      PageBackgroundConfig updatedBg = doc.background;
      final bgImg = updatedBg.imagePath;
      if (bgImg != null &&
          bgImg.isNotEmpty &&
          !bgImg.startsWith('http://') &&
          !bgImg.startsWith('https://') &&
          !bgImg.startsWith('data:image')) {
        try {
          final file = File(bgImg);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            final base64String = base64Encode(bytes);
            final mimeType = bgImg.toLowerCase().endsWith('.png')
                ? 'image/png'
                : 'image/jpeg';
            updatedBg = updatedBg.copyWith(
                imagePath: 'data:$mimeType;base64,$base64String');
          }
        } catch (e) {
          debugPrint('Error converting background photo to data URI: $e');
        }
      }

      // Encode local surprise background image if present
      SurpriseConfig updatedSurprise = doc.surpriseConfig;
      final surpriseBgImg = updatedSurprise.backgroundImagePath;
      if (surpriseBgImg != null &&
          surpriseBgImg.isNotEmpty &&
          !surpriseBgImg.startsWith('http://') &&
          !surpriseBgImg.startsWith('https://') &&
          !surpriseBgImg.startsWith('data:image')) {
        try {
          final file = File(surpriseBgImg);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            final base64String = base64Encode(bytes);
            final mimeType = surpriseBgImg.toLowerCase().endsWith('.png')
                ? 'image/png'
                : 'image/jpeg';
            updatedSurprise = updatedSurprise.copyWith(
                backgroundImagePath: 'data:$mimeType;base64,$base64String');
          }
        } catch (e) {
          debugPrint('Error converting surprise background photo to data URI: $e');
        }
      }

      final safeToken =
          (doc.shareToken.trim().isEmpty || doc.shareToken.trim() == 'p_token')
              ? _uuid.v4().replaceAll('-', '').substring(0, 10)
              : doc.shareToken.trim();

      final docToUpload = doc.copyWith(
        shareToken: safeToken,
        background: updatedBg,
        elements: updatedElements,
        surpriseConfig: updatedSurprise,
        updatedAt: DateTime.now(),
      );
      state = state.copyWith(document: docToUpload);
      saveDraft();
      final jsonPayload = docToUpload.toJson();
      final body = jsonEncode(jsonPayload);

      // 1. Upload to Firebase Realtime Database at /shared_pages/${safeToken}.json
      bool rtdbOk = false;
      try {
        final rtdbUrl = Uri.parse(
            '${FirebaseCreationsRemoteDataSource.rtdbBaseUrl}/shared_pages/$safeToken.json');
        final res = await http
            .put(rtdbUrl,
                headers: {'Content-Type': 'application/json'}, body: body)
            .timeout(const Duration(seconds: 20));
        rtdbOk = res.statusCode >= 200 && res.statusCode < 300;
      } catch (e) {
        debugPrint('RTDB uploadForSharing notice: $e');
      }

      // 2. Also save into Cloud Firestore 'shared_pages' collection (overwriting cleanly)
      bool firestoreOk = false;
      try {
        if (Firebase.apps.isNotEmpty) {
          final db = FirebaseFirestore.instance;
          await db
              .collection('shared_pages')
              .doc(safeToken)
              .set(jsonPayload)
              .timeout(const Duration(seconds: 12));
          firestoreOk = true;
        }
      } catch (e) {
        debugPrint('Firestore uploadForSharing notice: $e');
      }

      return rtdbOk || firestoreOk;
    } catch (e) {
      debugPrint('uploadForSharing error: $e');
      return false;
    }
  }
}

