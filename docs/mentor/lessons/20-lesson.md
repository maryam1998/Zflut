# 📘 درس 20: فراخوانی مدل

## اصطلاحات
**fallback:** جایگزین هنگام خطا. **token:** واحد طول متن برای مدل. **API key:** کلید محرمانه.

## کد واقعی
`src/index.js`
```js
async function callProvider(provider, prompt, maxTokens, env) {
  if (provider === "huggingface") return callHuggingFace(prompt, maxTokens, env);
  if (provider === "groq") return callGroq(prompt, maxTokens, env);
  if (provider === "gemini") return callGemini(prompt, maxTokens, env);
  if (provider === "deepseek") return callDeepSeek(prompt, maxTokens, env);
  if (provider === "openai") return callOpenAI(prompt, maxTokens, env);
```
## توضیح خط‌به‌خط
- `callProvider(provider, prompt, maxTokens, env)`: چه کسی، چه متنی، چه سقفی، تنظیمات.
- هر `if`: تابع همان شرکت را صدا می‌زند.
- کلید داخل `env` است، نه در کد.

## مثال مستقل
```js
const list = [() => { throw 1 }, () => 'ok'];
for (const f of list) { try { console.log(f()); break; } catch {} }
```
## تمرین پروژه
روند «اگر اولی خطا داد بعدی» را با سه تابع ساختگی بنویس.

## سؤال‌ها
1. `maxTokens` چرا مهم است؟
2. کلید کجا نگه‌داری می‌شود؟

## منابع رسمی
- https://developers.cloudflare.com/workers/configuration/secrets/
