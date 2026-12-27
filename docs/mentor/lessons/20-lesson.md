# 📘 درس 20: فراخوانی مدل

## در پروژه چه می‌کند؟
درخواست را به سرویس انتخاب‌شده می‌فرستد.

## اصطلاحات
**fallback:** جایگزین هنگام خطا. **token:** واحد طول متن برای مدل. **API key:** کلید محرمانه.

## کد پروژه
📍 `src/index.js` — خط 2206 تا 2211
```js
2206 | async function callProvider(provider, prompt, maxTokens, env) {
2207 |   if (provider === "huggingface") return callHuggingFace(prompt, maxTokens, env);
2208 |   if (provider === "groq") return callGroq(prompt, maxTokens, env);
2209 |   if (provider === "gemini") return callGemini(prompt, maxTokens, env);
2210 |   if (provider === "deepseek") return callDeepSeek(prompt, maxTokens, env);
2211 |   if (provider === "openai") return callOpenAI(prompt, maxTokens, env);
```

## توضیح خط‌به‌خط
- `callProvider(provider, prompt, maxTokens, env)`: چه کسی، چه متنی، چه سقفی، تنظیمات.
- هر `if`: تابع همان شرکت را صدا می‌زند.
- کلید داخل `env` است، نه در کد.

## منابع رسمی
- https://developers.cloudflare.com/workers/configuration/secrets/
