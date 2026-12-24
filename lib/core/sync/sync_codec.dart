// 📁 مسیر: lib/core/sync/sync_codec.dart
//
// فشرده‌سازیِ ردیفِ «data» در جدولِ user_sync:
//   {"_enc": "gzip64", "_data": "<JSONِ فشرده‌شده با gzip، به‌صورتِ base64>"}
// ردیف‌های قدیمی (بدونِ فشرده‌سازی) همچنان خوانده می‌شوند.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

const String _kEncKey = '_enc';
const String _kDataKey = '_data';
const String _kGzip64 = 'gzip64';

String? _gzip64(String text) {
  final bytes = utf8.encode(text);
  final List<int>? z = GZipEncoder().encode(bytes);
  if (z == null) return null;
  final out = base64Encode(z);
  // اگر فشرده‌سازی سودی نداشت، همان متنِ ساده فرستاده شود
  return out.length < bytes.length ? out : null;
}

dynamic _gunzip64(String b64) =>
    jsonDecode(utf8.decode(GZipDecoder().decodeBytes(base64Decode(b64))));

/// مقداری که باید در ستونِ value نوشته شود.
Future<Map<String, dynamic>> packSyncData(Map<String, String> data) async {
  final text = jsonEncode(data);
  if (text.length < 1024) return data;
  final z = await compute(_gzip64, text);
  if (z == null) return data;
  return <String, dynamic>{_kEncKey: _kGzip64, _kDataKey: z};
}

/// مقدارِ خوانده‌شده از ابر ← داده‌ی اصلی. اگر باز نشود خطا می‌دهد تا
/// CloudSync چیزی روی آن ننویسد.
Future<dynamic> unpackSyncData(dynamic v) async {
  if (v is! Map || !v.containsKey(_kEncKey)) return v;
  final data = v[_kDataKey];
  if (v[_kEncKey] != _kGzip64 || data is! String) {
    throw const FormatException('unknown user_sync encoding');
  }
  return compute(_gunzip64, data);
}
