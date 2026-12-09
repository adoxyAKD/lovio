import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/entities/creation_document.dart';

/// Top-level worker entry point for parsing creation JSON files off the UI isolate.
Future<List<CreationDocument>> _loadAndParseCreationFiles(
    List<String> filePaths) async {
  final List<CreationDocument> list = [];
  for (final path in filePaths) {
    try {
      final file = File(path);
      final content = await file.readAsString();
      final jsonMap = jsonDecode(content) as Map<String, dynamic>;
      list.add(
        CreationDocument.fromJson(jsonMap).copyWith(localFilePath: path),
      );
    } catch (_) {
      // Skip malformed files cleanly without aborting remaining creations
    }
  }
  list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return list;
}

class LocalCreationsDataSource {
  Directory? _creationsDir;
  final Map<String, CreationDocument> _fallbackMemoryStorage = {};
  Future<void> _ioChain = Future<void>.value();

  LocalCreationsDataSource({Directory? customDirectory})
      : _creationsDir = customDirectory;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _ioChain = _ioChain.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<Directory?> _getCreationsDirectory() async {
    if (_creationsDir != null) return _creationsDir!;
    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final dir = Directory('${appDocDir.path}/lovio_creations');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _creationsDir = dir;
      return dir;
    } catch (e) {
      debugPrint('Path provider unavailable (e.g. in test environment): $e');
      return null;
    }
  }

  Future<File?> _getFile(String id) async {
    final dir = await _getCreationsDirectory();
    if (dir == null) return null;
    final safeId = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${dir.path}/$safeId.json');
  }

  Future<List<CreationDocument>> loadAll() {
    return _enqueue(() async {
      try {
        final dir = await _getCreationsDirectory();
        if (dir == null) {
          final list = _fallbackMemoryStorage.values.toList();
          list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return list;
        }

        final List<String> jsonPaths = [];
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is File && entity.path.endsWith('.json')) {
            jsonPaths.add(entity.path);
          }
        }

        if (jsonPaths.isEmpty) {
          return const [];
        }

        // Offload larger libraries to a background isolate; small lists parse cleanly inline
        if (jsonPaths.length >= 5) {
          return await Isolate.run(() => _loadAndParseCreationFiles(jsonPaths));
        }
        return await _loadAndParseCreationFiles(jsonPaths);
      } catch (e) {
        debugPrint('Error accessing local creations directory: $e');
        final list = _fallbackMemoryStorage.values.toList();
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        return list;
      }
    });
  }

  Future<CreationDocument> save(CreationDocument doc) {
    return _enqueue(() async {
      final file = await _getFile(doc.id);
      final docToSave = doc.copyWith(
        localFilePath: file?.path,
        updatedAt: DateTime.now(),
      );

      if (file != null) {
        final jsonString = jsonEncode(docToSave.toJson());
        // Atomic write via temp file + rename prevents partial/truncated reads during Isolate loadAll()
        final tempFile = File('${file.path}.tmp');
        await tempFile.writeAsString(jsonString, flush: true);
        if (await file.exists()) {
          await file.delete();
        }
        await tempFile.rename(file.path);
      } else {
        _fallbackMemoryStorage[docToSave.id] = docToSave;
      }

      return docToSave;
    });
  }

  Future<void> delete(String id) {
    return _enqueue(() async {
      try {
        final file = await _getFile(id);
        if (file != null && await file.exists()) {
          await file.delete();
        }
        _fallbackMemoryStorage.remove(id);
      } catch (e) {
        debugPrint('Error deleting local creation file $id: $e');
        _fallbackMemoryStorage.remove(id);
      }
    });
  }
}
