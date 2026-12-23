import 'package:flutter/services.dart';

/// 📋 چسباندن با حفظِ قالب: اگر کلیپ‌بورد HTML داشته باشد (جدول/بولد/تیتر/لیست)
/// به مارک‌داونِ سبک تبدیل می‌شود؛ وگرنه همان متنِ ساده.
const _channel = MethodChannel('com.linglearn.app/clipboard');

Future<String> readClipboardAsMarkdown() async {
  final data = await Clipboard.getData(Clipboard.kTextPlain);
  final plain = data?.text ?? '';
  // متنی که خودش مارک‌داون است دست نمی‌خورد
  if (RegExp(r'\*\*[^*\n]+\*\*|^\s*\|?\s*:?-{3,}:?\s*\|', multiLine: true)
      .hasMatch(plain)) {
    return tabsToTable(plain); // مارک‌داون می‌ماند؛ ستون‌های Tab‌دار هم جدول می‌شوند
  }
  String? html;
  try {
    html = await _channel.invokeMethod<String>('getHtml');
  } catch (_) {
    html = null; // iOS / وب
  }
  if (html != null &&
      RegExp(r'<(table|b|strong|h[1-6]|li)[\s>/]|font-weight\s*:\s*(bold|[6-9]00)',
              caseSensitive: false)
          .hasMatch(html)) {
    final md = htmlToMarkdown(html);
    if (md.isNotEmpty) return md;
  }
  return tabsToTable(plain);
}

String htmlToMarkdown(String html) {
  final src = html.replaceAll(
      RegExp(r'<!--[\s\S]*?-->|<(style|script|head)\b[\s\S]*?</\1>',
          caseSensitive: false),
      '');
  final token = RegExp(r'''<(/?)([a-zA-Z][a-zA-Z0-9]*)((?:"[^"]*"|'[^']*'|[^'">])*)>|([^<]+|<)''');
  final out = StringBuffer();
  StringBuffer? cell;
  List<String>? row;
  final rows = <List<String>>[];
  var tableDepth = 0;
  final open = <MapEntry<String, bool>>[]; // تگ ← بولد است؟

  void write(String s) => (cell ?? out).write(s);
  void newline() => write(cell != null ? ' ' : '\n');

  for (final m in token.allMatches(src)) {
    final text = m.group(4);
    if (text != null) {
      final t = _entities(text.replaceAll(RegExp(r'[ \t\r\n]+'), ' '));
      final core = t.trim();
      if (core.isEmpty) {
        write(t.isEmpty ? '' : ' ');
      } else if (open.any((e) => e.value)) {
        final lead = t.startsWith(' ') ? ' ' : '';
        final tail = t.endsWith(' ') ? ' ' : '';
        write('$lead**$core**$tail');
      } else {
        write(t);
      }
      continue;
    }
    final closing = m.group(1) == '/';
    final tag = m.group(2)!.toLowerCase();
    final attrs = (m.group(3) ?? '').toLowerCase();

    if (tag == 'br') {
      newline();
      continue;
    }
    if (const {'img', 'meta', 'hr', 'input', 'link', 'col'}.contains(tag)) {
      continue;
    }

    if (closing) {
      final i = open.lastIndexWhere((e) => e.key == tag);
      if (i >= 0) open.removeRange(i, open.length);
    } else if (!attrs.trimRight().endsWith('/')) {
      final normal =
          RegExp(r'font-weight\s*:\s*(normal|[1-5]00)').hasMatch(attrs);
      final bold = !normal &&
          (tag == 'b' ||
              tag == 'strong' ||
              RegExp(r'font-weight\s*:\s*(bold|[6-9]00)').hasMatch(attrs));
      open.add(MapEntry(tag, bold));
    }

    if (tag == 'table') {
      if (!closing) {
        tableDepth++;
      } else if (tableDepth > 0 && --tableDepth == 0) {
        _writeTable(out, rows);
        rows.clear();
      }
    } else if (tag == 'tr' && tableDepth == 1) {
      if (!closing) {
        row = <String>[];
      } else if (row != null) {
        rows.add(row);
        row = null;
      }
    } else if ((tag == 'td' || tag == 'th') && tableDepth == 1) {
      if (!closing) {
        cell = StringBuffer();
      } else if (cell != null) {
        row?.add(_clean(cell.toString()).replaceAll('|', r'\|'));
        cell = null;
      }
    } else if (RegExp(r'^h[1-6]$').hasMatch(tag)) {
      newline();
      if (!closing) write('## ');
    } else if (tag == 'li') {
      if (!closing) {
        newline();
        write('- ');
      }
    } else if (const {'p', 'div', 'ul', 'ol', 'blockquote'}.contains(tag)) {
      newline();
    }
  }

  return _clean(out.toString())
      .split('\n')
      .map((l) => l.trim())
      .join('\n')
      // «- » و متنش روی یک خط بماند
      .replaceAll(RegExp(r'^-\n+', multiLine: true), '- ')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

/// بولدهای پشتِ‌سرهم یکی می‌شوند و فاصله‌های اضافه جمع می‌شوند.
String _clean(String s) => s
    .replaceAllMapped(RegExp(r'\*\*([ \t]*)\*\*'), (m) => m[1]!)
    .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
    .trim();

void _writeTable(StringBuffer out, List<List<String>> rows) {
  if (rows.isEmpty) return;
  var cols = 0;
  for (final r in rows) {
    if (r.length > cols) cols = r.length;
  }
  if (cols == 0) return;
  String line(List<String> r) =>
      '| ${[for (var i = 0; i < cols; i++) i < r.length ? r[i] : ''].join(' | ')} |';
  out.write('\n\n${line(rows.first)}\n|${List.filled(cols, '---').join('|')}|\n');
  for (final r in rows.skip(1)) {
    out.write('${line(r)}\n');
  }
  out.write('\n');
}

/// متنِ ساده‌ای که ستون‌هایش با Tab جدا شده (کپی از صفحه‌گسترده و…) → جدول
String tabsToTable(String text) {
  final lines = text.split(RegExp(r'\r?\n'));
  final out = StringBuffer();
  var i = 0;
  while (i < lines.length) {
    var j = i;
    while (j < lines.length && lines[j].contains('\t')) {
      j++;
    }
    if (j - i >= 2) {
      _writeTable(out, [
        for (final l in lines.sublist(i, j))
          [for (final c in l.split('\t')) c.trim().replaceAll('|', r'\|')]
      ]);
      i = j;
    } else {
      out.write('${lines[i]}${i < lines.length - 1 ? '\n' : ''}');
      i++;
    }
  }
  return out.toString();
}

String _entities(String s) => s.replaceAllMapped(
        RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'), (m) {
      final e = m[1]!;
      if (e.startsWith('#')) {
        final hex = e.length > 1 && (e[1] == 'x' || e[1] == 'X');
        final n = int.tryParse(e.substring(hex ? 2 : 1), radix: hex ? 16 : 10);
        return n == null || n > 0x10FFFF ? m[0]! : String.fromCharCode(n);
      }
      const named = {
        'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'",
        'nbsp': ' ', 'zwnj': '\u200c', 'laquo': '«', 'raquo': '»',
        'ndash': '–', 'mdash': '—', 'hellip': '…',
      };
      return named[e] ?? m[0]!;
    });
