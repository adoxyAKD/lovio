import 'dart:convert';
import 'dart:io';
import 'package:flutter/widgets.dart';

/// Bounded in-memory cache of resolved avatar [ImageProvider]s so repeated widget
/// rebuilds never re-run synchronous `base64Decode` or `File.existsSync()` on the UI thread.
final Map<String, ImageProvider> _avatarProviderCache =
    <String, ImageProvider>{};
const int _maxAvatarCacheEntries = 32;

/// Helper to resolve [ImageProvider] from any avatar source:
/// - Web URL (`http://` or `https://`)
/// - Base64 Data URI (`data:image/...;base64,...`) or raw Base64 string
/// - Local device file path (`/data/user/...` or `C:\...`)
ImageProvider? getAvatarImageProvider(String? photoUrl) {
  if (photoUrl == null || photoUrl.isEmpty) return null;

  final cached = _avatarProviderCache[photoUrl];
  if (cached != null) return cached;

  ImageProvider? resolved;

  // 1. Remote HTTP/HTTPS URL
  if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
    resolved = NetworkImage(photoUrl);
  }
  // 2. Base64 Data URI or raw base64 string (decoded once & cached)
  else if (photoUrl.startsWith('data:image') ||
      (photoUrl.length > 200 &&
          !photoUrl.contains('/') &&
          !photoUrl.contains('\\'))) {
    try {
      final commaIndex = photoUrl.indexOf(',');
      final b64String =
          commaIndex != -1 ? photoUrl.substring(commaIndex + 1) : photoUrl;
      final bytes = base64Decode(b64String);
      resolved = MemoryImage(bytes);
    } catch (_) {}
  }
  // 3. Local file system path
  else {
    try {
      final file = File(photoUrl);
      if (file.existsSync()) {
        resolved = FileImage(file);
      }
    } catch (_) {}
  }

  if (resolved != null) {
    if (_avatarProviderCache.length >= _maxAvatarCacheEntries) {
      _avatarProviderCache.remove(_avatarProviderCache.keys.first);
    }
    _avatarProviderCache[photoUrl] = resolved;
  }

  return resolved;
}
