# 📘 درس 19: مدل و prompt (هوش مصنوعی)

## در پروژه چه می‌کند؟
ترتیب سرویس‌های هوش مصنوعی را تعیین می‌کند.

## اصطلاحات
**مدل:** برنامه‌ای که متن تولید می‌کند. **prompt:** دستور به مدل. **provider:** شرکت ارائه‌دهنده.

## کد پروژه
📍 `wrangler.toml` — خط 23 تا 23
```toml
  23 | AI_PROVIDER = "groq,gemini,cerebras,nvidianim,mistral,cloudflareai,ollamacloud,ovhcloud,llm7,kilocode,deepseek"   # رایگان‌ها اول، DeepSeek آخر
```

## توضیح خط‌به‌خط
- `AI_PROVIDER`: اسم تنظیم.
- فهرست با کاما: به ترتیب امتحان می‌شود؛ اگر یکی خراب بود بعدی.
- متن بعد از `#`: توضیح.

## منابع رسمی
- https://ai.google.dev/gemini-api/docs/prompting-strategies
