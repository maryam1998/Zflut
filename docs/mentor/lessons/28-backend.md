# 📘 درس 28: بک‌اند — تابع، متغیر و شرط

## در پروژه چه می‌کند؟
**بک‌اند** برنامه‌ای است که روی سرور اجرا می‌شود؛ کاربر آن را نمی‌بیند. اپ درخواست می‌فرستد و بک‌اند جواب می‌دهد. این درس دو تابع کوچک سرور شماست.

## اصطلاحات از صفر
- **تابع:** چند دستور با یک اسم که هر بار لازم شد صدا می‌زنیم.
- **پارامتر:** ورودی تابع. **return:** خروجی تابع.
- **متغیر:** اسم برای یک مقدار. `const` یعنی دوباره عوض نمی‌شود.
- **شیء `{ }`:** مجموعه‌ی «نام: مقدار». **آرایه `[ ]`:** فهرست.

## کد پروژه
📍 `src/index.js` — خط 1294 تا 1299
```js
1294 | function json(data, status = 200) {
1295 |   return new Response(JSON.stringify(data), {
1296 |     status,
1297 |     headers: { "Content-Type": "application/json", ...CORS_HEADERS },
1298 |   });
1299 | }
```

### توضیح
- خط 1294: تابع `json` دو ورودی دارد: داده و کد وضعیت (اگر ندهیم `200` یعنی موفق).
- خط 1295: یک پاسخ تازه می‌سازد. `JSON.stringify` شیء را به متن تبدیل می‌کند.
- خط 1296: کد وضعیت.
- خط 1297: می‌گوید محتوا JSON است. `...CORS_HEADERS` یعنی همه‌ی سرخط‌های آن شیء را هم اضافه کن.
- هر جای سرور `return json(...)` دیدی، یعنی «این جواب را به اپ بده».

## کد پروژه
📍 `src/index.js` — خط 2155 تا 2165
```js
2155 | function getProviderChain(env) {
2156 |   const raw = (
2157 |     env.AI_PROVIDER ||
2158 |     "deepseek,kilocode,llm7,ovhcloud,groq,nvidianim,ollamacloud,cloudflareai,mistral,cohere,zai,aionlabs,modelscope,siliconflow,openrouter,cerebras,gr
2159 |   ).toLowerCase();
2160 |   const chain = raw
2161 |     .split(",")
2162 |     .map((p) => p.trim())
2163 |     .filter((p) => VALID_PROVIDERS.includes(p));
2164 |   return chain.length ? chain : ["openrouter"];
2165 | }
```

### توضیح
- خط 2155: ورودی `env` یعنی تنظیمات سرور.
- خط 2156 تا 2159: فهرست سرویس‌های هوش مصنوعی را از تنظیمات بخوان؛ `||` یعنی «اگر نبود، این متن پیش‌فرض». بعد حروف را کوچک کن.
- خط 2160 تا 2163: `split(",")` متن را تکه کن، `map` فاصله‌های هر تکه را بردار، `filter` فقط نام‌های معتبر را نگه دار.
- خط 2164: `شرط ? الف : ب` یعنی اگر فهرست خالی نبود همان، وگرنه `openrouter`.

## منابع رسمی
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Functions
- https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Working_with_objects
