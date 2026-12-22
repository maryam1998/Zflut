"""تصویرهای آزمایشیِ مصنوعی + نمونه‌های واقعیِ scripts/ocr/samples (اگر باشند) → پوشه‌ی خروجی."""
import pathlib, shutil, sys
from PIL import Image, ImageDraw, ImageFont, features

assert features.check("raqm"), "Pillow needs raqm for RTL text"
N = "/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf"
C = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
TEXT = {
    "fa": ["سلام، امروز حالت چطور است؟", "من فردا ساعت ۸ می‌رسم.", "من با WhatsApp کار می‌کنم", "گوشی Galaxy S24 خریدم"],
    "ar": ["مرحبا، كيف حالك اليوم؟", "سأصل غدا في الساعة الثامنة.", "أين يمكنني شراء تذكرة القطار؟"],
    "ckb": ["سڵاو، ئەمڕۆ چۆنی؟", "من سبەینێ کاتژمێر هەشت دەگەم.", "ڕۆژێکی خۆشە لە هەولێر", "مرۆڤ و گوڵ و چیا", "تکایە دووبارەی بکەرەوە."],
    "zh": ["你好，今天过得怎么样？", "我明天八点到。"],
    "ja": ["こんにちは、お元気ですか。", "明日の八時に着きます。"],
    "ko": ["안녕하세요, 오늘 어때요?", "내일 여덟 시에 도착해요."],
}
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
for lang, lines in TEXT.items():
    font_path = N if lang in ("fa", "ar", "ckb") else C
    for i, text in enumerate(lines):
        for style, bg, fg, size in (("light", "white", "black", 44), ("dark", "#1C2541", "white", 32)):
            font = ImageFont.truetype(font_path, size)
            kw = {"direction": "rtl"} if font_path == N else {}
            box = ImageDraw.Draw(Image.new("RGB", (1, 1))).textbbox((0, 0), text, font=font, **kw)
            im = Image.new("RGB", (box[2] - box[0] + 60, box[3] - box[1] + 60), bg)
            ImageDraw.Draw(im).text((30 - box[0], 30 - box[1]), text, font=font, fill=fg, **kw)
            name = f"{lang}-{i}-{style}"
            im.save(out / f"{name}.png")
            (out / f"{name}.txt").write_text(text, encoding="utf-8")
real = out / "real"; real.mkdir(exist_ok=True)
for p in pathlib.Path(__file__).parent.glob("samples/*/*"):
    if p.suffix.lower() in (".png", ".jpg", ".jpeg") and p.with_suffix(".txt").exists():
        shutil.copy(p, real / f"{p.parent.name}-{p.name}")
        shutil.copy(p.with_suffix(".txt"), real / f"{p.parent.name}-{p.stem}.txt")
