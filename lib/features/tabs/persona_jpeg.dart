import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// پیکسل‌های خامِ عکسِ شخصیت → JPEG (بخش‌های شفاف سفید می‌شوند).
Uint8List encodePersonaJpeg(({Uint8List rgba, int width, int height}) src) {
  final px = Uint8List.fromList(src.rgba);
  // rawRgba پیش‌ضرب‌شده است، پس افزودنِ (255 - آلفا) همان زمینه‌ی سفید است.
  for (var i = 0; i + 3 < px.length; i += 4) {
    final white = 255 - px[i + 3];
    if (white == 0) continue;
    px[i] += white;
    px[i + 1] += white;
    px[i + 2] += white;
    px[i + 3] = 255;
  }
  return img.encodeJpg(
    img.Image.fromBytes(
      width: src.width,
      height: src.height,
      bytes: px.buffer,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    ),
    quality: 85,
  );
}
