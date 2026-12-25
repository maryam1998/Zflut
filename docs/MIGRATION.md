# راهنمای مهاجرت ZFlut (رفت و برگشت)

> وضعیت: **مرحله‌ی ۴ (آدرس AI و دانلود مدل‌ها قابل تنظیم است)**. موارد «برنامه‌ریزی‌شده» هنوز در کد نیستند.

## ۱. معماری فعلی

| بخش | جای فعلی |
|---|---|
| API | Cloudflare Worker (`src/`, نام `phrasebook-api`) |
| ورود (Auth) | Supabase Auth؛ اپ **مستقیم** وصل می‌شود |
| همگام‌سازی کاربر | Supabase Postgres (`user_sync`)؛ اپ **مستقیم** وصل می‌شود |
| دستگاه، اشتراک، خرید، مصرف، انجمن، محتوا، کش | Cloudflare D1 (`phrasebook-tr-cache`، binding `TR_DB`) |
| پشتیبان حساب‌ها | Worker جدای `auth-backup/` با D1 خودش |
| داده‌ی محلی | روی گوشی (sembast، SharedPreferences، فایل مدل‌ها) |

## ۲. جدول‌ها

### Supabase (Postgres)
- `auth.users`: حساب‌ها (مدیریت‌شده توسط Supabase).
- `public.user_sync(user_id, key, value jsonb, device_id, updated_at)`: کلید اصلی `(user_id, key)`؛ مقدار `key` یکی از `data`، `packs`، `data_prev`. دارای RLS.
- توابع: `backup_user_sync`، `admin_usage_stats`، `backup_auth_users` (در `supabase/*.sql` و `auth-backup/supabase.sql`).

### D1 (SQLite)

| گروه | جدول‌ها |
|---|---|
| کاربر و دستگاه | `devices` `device_events` `rate_limit` |
| **مالی (حساس)** | `entitlements` `iap_purchases` `iap_kv` `user_credits` `user_credit_features` `early_bird_claims` |
| سهمیه و مصرف | `feature_usage` `feature_daily` `feature_session` `use_log` `call_sentences` `call_sentences_daily` `story_daily` `ytsub_grant` `user_ai_daily` `global_daily` `ai_slot` `ai_queue` `topic_img_limits` |
| آمار | `usage_events` `usage_meta` `usage_seen` `usage_user_daily` `stat_slots` `ai_request_log` `ai_usage_daily` `ai_rollup` `ai_stats_meta` `ai_call_kinds` `conv_turns` `conv_replies` `yt_stats` `ad_stats` |
| انجمن | `community_items` `community_meta` `community_reports` `community_saves` |
| مدیریت | `admin_settings` `admin_audit` `admin_login_fail` `ads` `market_apps` `market_listings` `market_pages` `market_images` `market_stats` |
| کش و محتوا | `gen_cache` `example_pool` `topic_images` `tr_lock` `tr_suggest` `tr_votes` |
| auth-backup | `users` `state` |

بیشتر جدول‌ها هنگام اجرا توسط کد ساخته می‌شوند. **ممکن است جدول‌هایی (مثلاً محتوای پولی و کش ترجمه) فقط توسط اسکریپت seed ساخته شوند.** پس ملاک نهایی خروجی واقعی دیتابیس است:

```
npx wrangler d1 export phrasebook-tr-cache --remote --output d1.sql
```

## ۳. مسیرهای API

| دسته | مسیرها |
|---|---|
| عمومی | `GET /` ، `GET /health` ، `/reset-password` |
| نشست و دستگاه | `POST /api/session` ، `GET /api/devices` ، `POST /api/devices/{logout,revoke,logout-all}` |
| AI و متن | `POST /api/generate` `/api/translate-text` `/api/translate-batch` `/api/tr-share` `/api/translate-subtitles` `/api/transcribe` ، `/api/word-example` ، `/api/tts` `/api/tts-gemini` |
| یوتیوب | `GET /api/youtube-captions` `/api/youtube-resolve` |
| محتوا | `/api/content/{manifest,words,conversations,conversation,blob,conv-bundle,key}` ، `/api/topic-image` |
| انجمن | `/api/community/{ver,caps,list,mine,item,publish,visibility,delete,save,report,admin_*}` |
| اشتراک و مصرف | `/api/plans` `/api/promo` `/api/use` `/api/usage` ، `/api/iap/{start,verify}` |
| تبلیغ و آمار | `GET /api/ads` ، `POST /api/ads/event` `/api/events` |
| مدیریت | `/admin` ، `/admin/api/*` ، `/admin/usage-report` ، `/admin/credits` ، `/api/admin-check` |

فراخوانی‌های **مستقیم** اپ به Supabase که باید پشت API خودمان بروند: ثبت‌نام، ورود با رمز، ورود گوگل (idToken)، کد ایمیل (OTP)، بازیابی رمز، تمدید نشست، خروج، خواندن و نوشتن `user_sync`، و `backup_user_sync`. تنها استثنا OAuth گوگل با redirect است (وب و حالت بدون Client ID).

### درگاه `/v1` (مستقل از ارائه‌دهنده)

| مسیر | ورودی | خروجی |
|---|---|---|
| `POST /v1/auth/signup` | `email, password, name?` | `{session, user}` (تا تأیید ایمیل `session=null`) |
| `POST /v1/auth/password` | `email, password` | `{session, user}` |
| `POST /v1/auth/google` | `id_token, access_token?` | `{session, user}` |
| `POST /v1/auth/refresh` | `refresh_token` | `{session, user}` |
| `POST /v1/auth/otp` و `/otp/verify` | `email` ، `code` | `{ok}` ، `{session, user}` |
| `POST /v1/auth/recover` | `email` | `{ok}` |
| `GET /v1/auth/user` | Bearer | `{user}` |
| `POST /v1/auth/logout` | Bearer، `scope` | `{ok}` |
| `GET /v1/sync` | Bearer | `[{key, updated_at}]` |
| `GET /v1/sync/{key}` | Bearer | `[{key, value, device_id, updated_at}]` یا `[]` |
| `POST /v1/sync/{key}?device_id=&updated_at=` | Bearer، بدنه = خود `value` | `{ok}` |
| `POST /v1/sync/backup` | Bearer، `device_id` | `{done}` |

خطا: `{error:{code,message}}`. کلید `key` یکی از `data`، `packs`، `data_prev` است.

- `DB_PROVIDER`: پیش‌فرض `supabase` است و لازم نیست تعریف شود. `postgres` تا مرحله‌ی ۵ پاسخ ۵۰۱ می‌دهد.
- **سقف نرخ Supabase روی IP:** همه‌ی ورودها از IP مشترک Worker دیده می‌شوند. قبل از انتشار اپ مرحله‌ی ۳: (۱) `SUPABASE_SERVICE_KEY` از نوع `sb_secret_` باشد، (۲) در Authentication → Rate Limits گزینه‌ی IP address forwarding روشن شود.
- `GET /v1/status` → `{provider, ip_forwarding_key}`.
- اپ: `lib/core/backend/` (ورود و همگام‌سازی). نشست در `zflut-auth-session-v2`؛ نشست `sb-*-auth-token` نسخه‌ی قبلی یک بار منتقل می‌شود. این کد انتقال را حذف نکنید.
- تنها تماس مستقیم اپ با Supabase: `google_oauth_redirect.dart` (وب / بیلد بدون Client ID).
- آداپتور Postgres باید همین قرارداد را پیاده کند و توکن‌ها را طوری بدهد که `/api/session` بتواند تأیید کند (`verifySupabaseUser` در `src/auth.js`، مرحله‌ی ۵).

### وابستگی‌های مستقیم باقی‌مانده به Supabase
- صفحه‌ی `/reset-password` از مرورگر مستقیم Supabase را صدا می‌زند.
- `supabase/email_templates/recovery.html` آدرس Worker را ثابت دارد (با تغییر آدرس عوض شود).

## ۴. متغیرها

مقادیر غیرمحرمانه در `wrangler.toml` و محرمانه‌ها با `wrangler secret put` تنظیم می‌شوند.

### ⚠️ باید عیناً منتقل شوند
`SESSION_SECRET` (توکن نشست)، `CONV_KEY` (کلید محتوا)، `STATS_SALT`. تغییرشان می‌تواند نشست‌ها، باز کردن محتوا یا پیوستگی آمار را خراب کند.

### Worker

| گروه | نام‌ها |
|---|---|
| Supabase | `SUPABASE_URL` `SUPABASE_ANON_KEY` `SUPABASE_SERVICE_KEY` |
| امنیت و مدیریت | `AUTH_MODE` `ADMIN_KEY` `ADMIN_PANEL_EMAILS` `ADMIN_SESSION_EPOCH` `VIP_EMAILS` `PRO_EMAILS` `DEVICE_MODE` `DEVICE_ALLOW_LEGACY` `DEVICE_LIMIT_FREE` `DEVICE_LIMIT_PRO` `DEVICE_STALE_DAYS` |
| زنجیره‌ی AI | `AI_PROVIDER` و پسوندهای `_CALL` `_FREE` `_FREE_CALL` `_LIGHT` `_REVIEW` `_STRONG` `_TRANSLATE` |
| کلید AI | `<NAME>_API_KEY` برای DEEPSEEK, GROQ, GEMINI, CEREBRAS, MISTRAL, OPENROUTER, OPENAI, AVALAI, GROK/XAI, HF, COHERE, ZAI, SILICONFLOW, NVIDIA, OLLAMA, MODELSCOPE, AIONLABS, KILOCODE, LLM7, OVHCLOUD, POLLINATIONS, AI_HORDE؛ و `CF_ACCOUNT_ID` `CF_API_TOKEN` |
| مدل AI | `<NAME>_MODEL` ، `CF_AI_MODEL` `TOPIC_LLM_MODEL` `GEMINI_TTS_MODEL` `DEEPSEEK_THINKING` |
| آدرس AI | فعلاً فقط `DEEPSEEK_BASE_URL` و `HF_TTS_SPACE_{FA,AR}_URL` (+`HF_TTS_SPACE_TOKEN`، `HF_TTS_MODEL_{FA,AR}`)؛ بقیه در کد ثابت‌اند |
| خرید | `IAP_PACKAGE` `IAP_SKUS` `SKU_PRICES` `PLANS_JSON` `EARLY_BIRD_JSON` `BAZAAR_CLIENT_ID` `BAZAAR_CLIENT_SECRET` `BAZAAR_REFRESH_TOKEN` `MYKET_ACCESS_TOKEN` |
| سهمیه | `FREE_*` `DAILY_*` `PRO_*` `LIMIT_*` `GLOBAL_DAILY_AI` `USER_DAILY_AI` `CREDIT_COSTS` `MAX_PROMPT_CHARS` `EXAMPLE_POOL_MAX` `STORY_DAILY_LIMIT` `STORY_DAY_OFFSET_MIN` `SEC_*` |
| انجمن | `COMMUNITY_*` |
| ترجمه | `TR_MODEL_VERSION` `TR_ROMAN` `TR_REVIEW` `TR_COALESCE` `TR_VOTE_MIN_USERS` `TR_VOTE_MIN_WEIGHT` |
| هشدار و گزارش | `ALERT_EMAIL` `ALERT_FROM` `RESEND_API_KEY` `AI_PRICING` `AI_ALERT_COST_USD` `AI_ALERT_CALLS` `CF_ANALYTICS_TOKEN` `CF_PLAN` |

بخشی از تنظیمات AI از پنل مدیر در `admin_settings` ذخیره می‌شود و با دیتابیس منتقل می‌شود.

### Build اپ (`--dart-define` و GitHub Secrets)
`SUPABASE_URL` `SUPABASE_ANON_KEY` `GOOGLE_WEB_CLIENT_ID` `STORE_BUILD` ، `KEYSTORE_BASE64` `KEYSTORE_PASSWORD` `KEY_ALIAS` `KEY_PASSWORD` ، `CLOUDFLARE_ACCOUNT_ID` `CLOUDFLARE_API_TOKEN`

### تغییر آدرس AI و مدل‌ها

هر دو اختیاری و JSON به شکل «پیشوند اصلی → پیشوند جایگزین» هستند (فقط `https`).

```
npx wrangler secret put AI_URL_OVERRIDES
{"https://api.groq.com/":"https://proxy.example.ir/groq/","https://api.deepseek.com/":"https://proxy.example.ir/deepseek/","https://generativelanguage.googleapis.com/":"https://proxy.example.ir/gemini/"}

npx wrangler secret put MODEL_URL_OVERRIDES
{"https://huggingface.co/":"https://mirror.example.ir/hf/","https://github.com/":"https://mirror.example.ir/gh/","https://alphacephei.com/":"https://mirror.example.ir/vosk/"}
```

- آینه باید ادامه‌ی مسیر و query را حفظ کند، `Range` (ادامه‌ی دانلود) را پشتیبانی کند و ریدایرکت‌های GitHub و HuggingFace را خودش دنبال کند.
- برای برگشت، متغیر را حذف کنید؛ اپ با اجرای بعدی (آنلاین) آدرس‌های اصلی را برمی‌دارد.
- اپ مقدار را از `GET /v1/config` می‌گیرد. APKهای پیش از مرحله‌ی ۴ آن را نمی‌خوانند.
- شامل نمی‌شود: مدل‌های ML Kit گوگل، Edge TTS، سرویس‌های تصویر، یوتیوب و مترجم‌های پشتیبان.

## ۵. وابستگی‌ها

| وابستگی | کاربرد | جایگزین (برنامه‌ریزی‌شده) |
|---|---|---|
| Workers runtime | اجرای API | Node.js |
| D1 | دیتابیس اصلی | SQLite (کم‌تغییرترین) یا Postgres |
| Cache API (`caches.default`) | کش | حافظه/دیتابیس |
| `ctx.waitUntil` | کار پس‌زمینه | Promise در Node |
| Cron Triggers | `0 3 * * SUN` و `30 2 * * *` | cron سرور |
| Workers AI (`env.AI`) | تصویر موضوعی و کد تبدیل گفتار | API سازگار دیگر یا خاموش |
| Images binding | تبدیل به WebP | `sharp` یا ذخیره‌ی فرمت اصلی |
| Supabase Auth و Postgres | حساب و همگام‌سازی | Auth خودمان + Postgres |
| Google Sign-In | ورود | بدون تغییر (نیاز به دسترسی به گوگل) |

R2، KV، Realtime، Durable Objects و Supabase Storage در بررسی `src/` و `lib/` **دیده نشدند**.

### سرویس‌های بیرونی
- **از سرور:** ارائه‌دهنده‌های AI، `speech.platform.bing.com` (TTS)، کافه‌بازار، مایکت، `api.resend.com`، `api.cloudflare.com`.
- **مستقیم از گوشی:** یوتیوب، `lrclib.net`، مترجم‌های پشتیبان (Google، MyMemory، Lingva، LibreTranslate)، دانلود مدل از GitHub، HuggingFace و alphacephei.
- **فقط وب:** `cdnjs` و `jsDelivr`.

## ۶. ثابت‌هایی که نباید تغییر کنند
- نام پکیج `com.linglearn.app` و همان keystore و alias (نسخه‌ی آفلاین امن نگه دارید).
- deep link: `com.linglearn.app://login-callback`
- **شناسه‌ی UUID کاربران** (اشتراک و داده‌ها به آن وصل‌اند) و هش رمزها (bcrypt).
- کلید ذخیره‌ی نشست در گوشی: `sb-<project-ref>-auth-token`. اپ جدید باید آن را بخواند وگرنه کاربر خارج می‌شود.

## ۷. آدرس سرور در اپ
- `lib/core/config/backend_config.dart`
- `android/app/src/main/java/com/linglearn/app/overlay/BackendConfig.java`
- `WorkerAuthNative.java` آدرس را از `BackendConfig.BASE` می‌خواند.

## ۸. برگشت‌پذیری (برنامه‌ریزی‌شده)
اپ فقط با «قرارداد API» خودمان حرف می‌زند و انتخاب ارائه‌دهنده با `DB_PROVIDER=supabase|postgres` در بک‌اند است.

**سوییچ به‌تنهایی داده را منتقل نمی‌کند.** هر دو جهت همین ترتیب را دارند:
1. حالت فقط‌خواندنی روی مبدأ.
2. خروجی `auth.users` (با هش)، `user_sync` و دیتابیس D1/جایگزین.
3. ورود به مقصد با همان UUIDها.
4. مقایسه‌ی تعداد ردیف‌ها و آزمایش ورود و خرید.
5. تغییر `DB_PROVIDER` و در صورت نیاز DNS یا آدرس.
6. نگه داشتن مبدأ بدون تغییر تا اطمینان کامل.

اگر آدرس API عوض شود، یک آپدیت معمولی APK لازم است و داده‌ی محلی می‌ماند.

**APKهای قدیمی** مستقیم به Supabase می‌نویسند. بعد از مهاجرت، همگام‌سازی آن‌ها به سرور جدید نمی‌رسد. بخش‌های آفلاین کار می‌کنند. آپدیت مرحله‌ی ۳ باید مدتی قبل از مهاجرت منتشر شود.

## ۹. اجرای API روی Node (مرحله‌ی ۵الف)

همان کدِ `src/` بدونِ تغییر در پوشه‌ی `server/` اجرا می‌شود. `wrangler deploy` مثلِ قبل کار می‌کند. حساب‌ها و `user_sync` فعلاً روی Supabase می‌مانند (مرحله‌ی ۵ب).

| Cloudflare | جایگزین |
|---|---|
| D1 | SQLite (`server/d1.mjs`) |
| `caches.default` | حافظه (با ری‌استارت خالی می‌شود) |
| `ctx.waitUntil` | Promise؛ هنگامِ خاموش‌شدن منتظر می‌ماند |
| Cron Triggers | `server/cron.mjs` (از همان `wrangler.toml`، UTC) |
| Workers AI | خاموش؛ یا `WORKERS_AI_REST=1` |
| Images | `npm install sharp` (اختیاری)؛ بدونِ آن فرمتِ اصلی |

### راه‌اندازی (Node 22.13 یا بالاتر)

کلِ مخزن لازم است (`src/`، `assets/data/`، `wrangler.toml`، `server/`).

```
cd server
cp .env.example .env      # محرمانه‌ها را پر کنید
npm test                  # روی دیتابیسِ موقت
npx wrangler d1 export phrasebook-tr-cache --remote --output ../d1.sql
npm run import-d1 -- ../d1.sql
npm start
```

`import-d1` را **قبل از اولین `npm start`** اجرا کنید. فایلِ `d1.sql` اطلاعاتِ کاربران و خرید را دارد؛ commit نکنید.

### نکته‌ها
- جلوی سرور nginx یا Caddy با HTTPS بگذارید (کوکیِ پنلِ مدیر بدونِ HTTPS کار نمی‌کند) و `TRUST_PROXY=1` باشد. پراکسی باید `X-Forwarded-For` را تنظیم کند.
- فقط **یک پروسه** اجرا کنید (کش و cron داخلِ همان پروسه‌اند).
- اگر سرور در لحظه‌ی cron خاموش باشد، آن نوبت اجرا نمی‌شود.
- پشتیبان: `npm run backup` (روزانه در crontab سرور).
- متغیرهایی که فقط در داشبوردِ Cloudflare یا Secret هستند باید در `.env` هم باشند.
- Worker و Node هم‌زمان دو دیتابیسِ جدا دارند. تا وقتی اپ به Node منتقل نشده، داده‌ی Node آزمایشی است؛ موقعِ انتقالِ واقعی دوباره export/import کنید. ترتیبِ کامل در بخش ۸.
- برگشت به D1: بخشِ ۱۰.
- `auth-backup/` جزوِ این مرحله نیست.

## ۱۰. حساب‌ها روی Postgres خودمان (مرحله‌ی ۵ب)

`DB_PROVIDER=postgres` فقط روی سرورِ Node کار می‌کند (نه Cloudflare). Auth و `user_sync` به Postgres می‌روند؛ بقیه‌ی داده‌ها در SQLite می‌مانند. `src/` و اپ تغییری نکرده‌اند: `server/pg/auth.mjs` همان APIِ Supabase را داخلِ پروسه جواب می‌دهد و `SUPABASE_*` خودکار تنظیم می‌شوند.

> ⚠️ SQL این بخش هنوز روی Postgres و Supabaseِ واقعی اجرا نشده. اول روی یک کپی تمرین کنید.

### انتقال Supabase → Postgres
1. نیاز: Postgres 13 یا بالاتر با pgcrypto؛ سپس `cd server && npm install`.
2. در `.env`: `PUBLIC_URL` (https)، `DATABASE_URL`، `AUTH_JWT_SECRET`، `GOOGLE_WEB_CLIENT_ID`، `MAIL_FROM` و `SMTP_URL` یا `RESEND_API_KEY`، و موقتاً `SUPABASE_DATABASE_URL`. هنوز `DB_PROVIDER` را عوض نکنید.
3. نوشتن روی مبدأ را متوقف کنید (سرویس در حالِ تعمیر).
4. `npm run transfer -- to-postgres` و تعدادِ ردیف‌ها را با Supabase مقایسه کنید.
5. `DB_PROVIDER=postgres`، سپس `npm start`.
6. آزمایش: ورود با رمز، گوگل، کدِ ایمیل، بازیابیِ رمز، همگام‌سازی، و اپی که از قبل وارد بوده.

### برگشت Postgres → Supabase
1. سرور را متوقف کنید.
2. `npm run transfer -- to-supabase`. مواردِ `skipped_email_conflicts` را دستی بررسی کنید (همان ایمیل با دو UUID).
3. `DB_PROVIDER=supabase` و مقادیرِ قبلیِ `SUPABASE_*` را برگردانید.
4. برای برگشتِ داده‌های D1: `npm run export-d1 -- ../d1-back.sql` و اجرای آن روی یک دیتابیسِ D1ِ **خالی و جدید**، سپس تغییرِ `database_id` در `wrangler.toml`.

### محدودیت‌ها
- ورودِ گوگل با redirect (وب، یا بیلدِ بدونِ `GOOGLE_WEB_CLIENT_ID`) در حالتِ postgres پشتیبانی نمی‌شود.
- در برگشت به Supabase، نشست‌ها منتقل نمی‌شوند و کاربران باید دوباره وارد شوند.
- APKهای قبل از مرحله‌ی ۳ همچنان به Supabase می‌نویسند.
- حساب‌های حذف‌شده بین دو طرف هماهنگ نمی‌شوند.
- پشتیبانِ Postgres را با `pg_dump` بگیرید؛ `auth-backup/` آن را پوشش نمی‌دهد.
