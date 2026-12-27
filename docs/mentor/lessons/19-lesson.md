# 📘 درس 19: مدل و prompt (هوش مصنوعی)

## اصطلاحات
**مدل:** برنامه‌ای که متن تولید می‌کند. **prompt:** دستور به مدل. **provider:** شرکت ارائه‌دهنده.

## کد واقعی
`wrangler.toml`
```toml
AI_PROVIDER = "groq,gemini,cerebras,nvidianim,mistral,cloudflareai,ollamacloud,ovhcloud,llm7,kilocode,deepseek"   # رایگان‌ها اول، DeepSeek آخر
```
## توضیح خط‌به‌خط
- `AI_PROVIDER`: اسم تنظیم.
- فهرست با کاما: به ترتیب امتحان می‌شود؛ اگر یکی خراب بود بعدی.
- متن بعد از `#`: توضیح.

## مثال مستقل
```js
const prompt = 'Translate to Persian, answer with the word only: book';
console.log(prompt);
```
## تمرین پروژه
سه prompt برای ساخت جمله‌ی مثال بنویس (سطح مبتدی، کوتاه، بدون توضیح).

## سؤال‌ها
1. چرا چند provider؟
2. prompt مبهم چه مشکلی دارد؟

## منابع رسمی
- https://ai.google.dev/gemini-api/docs/prompting-strategies
