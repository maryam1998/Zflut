#!/usr/bin/env python3
"""ایجنت مدیر هزینه و بهینه‌سازی AI.

فقط می‌خواند: Cloudflare GraphQL Analytics + کوئری‌های SELECT روی D1.
هیچ مدل AI صدا زده نمی‌شود، پس سهمیه‌ی AI اپ مصرف نمی‌شود.
خروجی: یک Issue فارسی + فایل HTML (با کادر نرخ دلار).
"""
import datetime
import jalali
import html
import json
import os
import pathlib
import re
import subprocess
import tempfile
import urllib.error
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TITLE = "💰 ایجنت مدیر هزینه و بهینه‌سازی AI"
CF = "https://api.cloudflare.com/client/v4"
PRICES = json.loads((HERE / "ai_cost_prices.json").read_text(encoding="utf-8"))
UNKNOWN = "نامشخص"
LIMITS = {  # همان اعداد src/cf_usage.js
    "free": {"requests": 100_000, "rowsRead": 5_000_000, "rowsWritten": 100_000,
             "neurons": 10_000, "storage": 5 * 1024 ** 3},
    "paid": {"requests": 10_000_000, "rowsRead": 25_000_000_000, "rowsWritten": 50_000_000,
             "neurons": 10_000, "storage": 5 * 1024 ** 3},
}
FEATURES = {"translate": "ترجمه", "other": "درخواست‌های عمومی", "example": "مثال‌ساز", "chat": "گفتگو",
            "story": "داستان‌ساز", "grammar": "گرامر", "videocall": "ویدیو کال", "ytsub": "زیرنویس یوتیوب",
            "live": "ترجمه‌ی زنده", "magnifier": "ذره‌بین", "import": "ایمپورت"}


class Money(float):
    """مبلغ دلاری؛ هنگام نمایش، معادل تومان هم اضافه می‌شود."""


# ---------------- خواندن داده (فقط‌خواندنی) ----------------
BALANCE_URL = "https://api.deepseek.com/user/balance"
D1_URL = re.compile(re.escape(CF) + r"/accounts/[0-9a-fA-F-]+/d1/database/[0-9a-fA-F-]+/query")


def allowed(url, body):
    """تنها سه درخواست مجاز است؛ هیچ مسیر اجرای مدل AI یا تغییر داده در این فهرست نیست."""
    if url == BALANCE_URL:
        return body is None
    if body is None:
        return False
    if url == CF + "/graphql":
        return body.get("query", "").lstrip().startswith("query")
    sql = body.get("sql", "").strip()
    return bool(D1_URL.fullmatch(url)) and sql.upper().startswith("SELECT ") and ";" not in sql


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


OPENER = urllib.request.build_opener(NoRedirect)


def http_json(url, token, body=None):
    if not allowed(url, body):
        raise ValueError("درخواست غیرمجاز: فقط خواندن")
    req = urllib.request.Request(url, data=None if body is None else json.dumps(body).encode(),
                                 headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"})
    try:
        with OPENER.open(req, timeout=30) as r:
            return json.load(r), None
    except urllib.error.HTTPError as e:
        return None, f"HTTP {e.code}"
    except (urllib.error.URLError, TimeoutError, ValueError):
        return None, "اتصال ناموفق"


def graphql(token, account, node):
    q = f"query($tag: string!) {{ viewer {{ accounts(filter: {{ accountTag: $tag }}) {{ r: {node} }} }} }}"
    j, err = http_json(CF + "/graphql", token, {"query": q, "variables": {"tag": account}})
    if err:
        return None, err
    if j.get("errors"):
        return None, str(j["errors"][0].get("message", "GraphQL error"))[:150]
    try:
        return j["data"]["viewer"]["accounts"][0]["r"], None
    except (KeyError, IndexError, TypeError):
        return None, "حساب پیدا نشد"


def d1(token, account, db, sql, params=()):
    j, err = http_json(f"{CF}/accounts/{account}/d1/database/{db}/query", token,
                       {"sql": sql, "params": list(params)})
    if err or not j.get("success"):
        return None, err or "کوئری ناموفق", 0
    r = j["result"][0]
    return r["results"], None, (r.get("meta") or {}).get("rows_read", 0)


def collect(now):
    token = os.environ.get("CF_READONLY_TOKEN", "").strip()
    account = os.environ.get("CLOUDFLARE_ACCOUNT_ID", "").strip()
    toml = (ROOT / "wrangler.toml").read_text(encoding="utf-8")
    m = re.search(r'database_id\s*=\s*"([\w-]+)"', toml)
    data = {"vars": dict(re.findall(r'^(AI_PROVIDER\w*)\s*=\s*"([^"]*)"', toml, re.M)), "errors": {}, "d1_read": 0}
    # موجودی DeepSeek مستقل از Cloudflare خوانده می‌شود و توکن مدل مصرف نمی‌کند
    key = os.environ.get("DEEPSEEK_API_KEY", "").strip()
    data["ds_key"] = bool(key)
    if key:
        j, err = http_json(BALANCE_URL, key)
        data["balance"] = None if err else j.get("balance_infos")
        if err:
            data["errors"]["موجودی DeepSeek"] = err
    if not token or not account or not m:
        data["errors"]["اتصال Cloudflare"] = "CF_READONLY_TOKEN یا CLOUDFLARE_ACCOUNT_ID تعریف نشده (docs/AI-COST.md بخش ۸)"
        return data
    today = now.date()
    since = lambda n: (today - datetime.timedelta(days=n)).isoformat()
    dt = f'datetime_geq: "{since(6)}T00:00:00Z", datetime_leq: "{now.strftime("%Y-%m-%dT%H:%M:%SZ")}"'
    dd = f'date_geq: "{since(6)}", date_leq: "{today.isoformat()}"'
    nodes = {
        "workers": f"workersInvocationsAdaptive(limit: 10000, filter: {{ {dt} }}) {{ sum {{ requests }} dimensions {{ date }} }}",
        "d1use": f"d1AnalyticsAdaptiveGroups(limit: 10000, filter: {{ {dd} }}) {{ sum {{ rowsRead rowsWritten }} dimensions {{ date }} }}",
        "d1size": f"d1StorageAdaptiveGroups(limit: 10000, filter: {{ {dd} }}) {{ max {{ databaseSizeBytes }} dimensions {{ date databaseId }} }}",
        "ai": f"aiInferenceAdaptiveGroups(limit: 10000, filter: {{ {dt} }}) {{ sum {{ totalNeurons }} dimensions {{ date modelId }} }}",
    }
    for key, node in nodes.items():
        data[key], err = graphql(token, account, node)
        if err:
            data["errors"]["آمار Cloudflare: " + key] = err

    def query(name, sql, params=()):
        data[name], err, n = d1(token, account, m.group(1), sql, params)
        data["d1_read"] += n
        if err:
            data["errors"]["دیتابیس: " + name] = err

    query("usage", "SELECT day, feature, provider, cached, ok, SUM(n) n, SUM(in_tok) in_tok, SUM(out_tok) out_tok, SUM(cost) cost FROM ("
          "SELECT date day, feature, service provider, 0 cached, 1 ok, success_count - cached_count n, in_tok, out_tok, "
          "CAST(ROUND(total_cost_usd * 1000000) AS INTEGER) cost FROM daily_stats WHERE date >= ?1 "
          "UNION ALL SELECT date, feature, service, 1, 1, cached_count, 0, 0, 0 FROM daily_stats WHERE date >= ?1 "
          "UNION ALL SELECT date, feature, service, 0, 0, fail_count, 0, 0, 0 FROM daily_stats WHERE date >= ?1"
          ") WHERE n > 0 GROUP BY day, feature, provider, cached, ok", [since(29)])
    query("glob", "SELECT day, ai_count, whisper_count FROM global_daily WHERE day >= ?1 ORDER BY day", [since(6)])
    query("settings", "SELECT k, v FROM admin_settings WHERE k LIKE 'ai:%'")
    query("fx", "SELECT v FROM admin_settings WHERE k = 'usd_toman'")  # نرخ ذخیره‌شده در پنل
    return data


# ---------------- ساخت گزارش ----------------
def price(provider, in_tok, out_tok, day, peak=True):
    p = PRICES["paid"].get(provider)
    if not p:
        return None
    if provider == "deepseek":
        rate = p["peak" if peak else "now"]
    else:
        rate = p["now"] if day <= p["until"] else p["after"]
    return (in_tok * rate[0] + out_tok * rate[1]) / 1e6


def balance_state(data, old, now):
    """هزینه‌ی واقعی DeepSeek = کاهش موجودی نسبت به اجرای قبل. خروجی: (وضعیت تازه، مبلغ دلاری، توضیح)"""
    usd_row = next((b for b in data.get("balance") or [] if b.get("currency") == "USD"), None)
    if not usd_row:
        return old, None, "موجودی دلاری خوانده نشد"
    new = {"t": now.strftime("%Y-%m-%d %H:%M"), "b": float(usd_row.get("total_balance") or 0)}
    if not old:
        return new, None, "اولین ثبت موجودی؛ از اجرای بعد محاسبه می‌شود"
    diff = old["b"] - new["b"]
    if diff < 0:
        return new, None, "موجودی بیشتر شده (شارژ)؛ هزینه‌ی این بازه قابل محاسبه نیست"
    return new, diff, f"کاهش موجودی از {old['t']} UTC (به شرط نبود شارژ در این بازه؛ کل حساب)"


def build(data, now, spent=None, spent_note=""):
    """لیستی از بلوک‌ها: ('h', متن) | ('p', متن یا لیست) | ('t', سرستون، ردیف‌ها)"""
    B = []
    H = lambda t: B.append(("h", t))
    P = lambda *parts: B.append(("p", list(parts)))
    T = lambda head, rows: B.append(("t", head, rows))
    today = now.date()
    iso = lambda n: (today - datetime.timedelta(days=n)).isoformat()
    plan = "paid" if os.environ.get("CF_PLAN", "").lower() == "paid" else "free"
    lim = LIMITS[plan]

    P(f"تاریخ: {now:%Y-%m-%d %H:%M} UTC · پلن Cloudflare: {'پولی' if plan == 'paid' else 'رایگان (فرض پیش‌فرض)'}")
    P("این ایجنت هیچ مدل AI را صدا نمی‌زند، پس از سهمیه‌ی AI اپ چیزی کم نمی‌کند.")
    errs = data.get("errors", {})
    cf_ok = lambda keys: "✅ متصل" if all(data.get(k) is not None for k in keys) else "❌ ناموفق"
    H("وضعیت اتصال (همه فقط‌خواندنی)")
    T(["منبع", "وضعیت"],
      [["آمار مصرف Cloudflare", cf_ok(["workers", "d1use", "d1size", "ai"])],
       ["دیتابیس D1 (فقط SELECT)", cf_ok(["usage", "glob", "settings"])],
       ["موجودی DeepSeek", "✅ متصل" if data.get("balance") else "❌ ناموفق" if data.get("ds_key") else "تنظیم نشده"]])
    for k, v in errs.items():
        P(f"❔ {k}: {v}")
    if data.get("d1_read"):
        P(f"این اجرا {data['d1_read']:,} ردیف از سهمیه‌ی خواندن D1 مصرف کرد (سهمیه‌ی AI: صفر).")
    top_at = len(B)

    # ۱) سهمیه
    H("۱) سهمیه‌ی رایگان Cloudflare: مصرف و باقی‌مانده (اندازه‌گیری واقعی)")

    def by_day(rows, pick):
        out = {}
        for r in rows or []:
            d = r["dimensions"]["date"]
            out[d] = out.get(d, 0) + (pick(r) or 0)
        return out

    meters = [("درخواست Worker", "workers", lambda r: r["sum"]["requests"], "requests"),
              ("خواندن ردیف D1", "d1use", lambda r: r["sum"]["rowsRead"], "rowsRead"),
              ("نوشتن ردیف D1", "d1use", lambda r: r["sum"]["rowsWritten"], "rowsWritten"),
              ("نورون Workers AI", "ai", lambda r: r["sum"]["totalNeurons"], "neurons")]
    rows, alerts = [], []
    for label, src, pick, key in meters:
        if data.get(src) is None:
            rows.append([label, f"{lim[key]:,}", UNKNOWN, UNKNOWN, UNKNOWN, UNKNOWN])
            continue
        d = by_day(data[src], pick)
        now_v, peak = d.get(iso(0), 0), max(d.values(), default=0)
        monthly = plan == "paid" and key != "neurons"
        pct = peak * 100 / lim[key]
        rows.append([label, f"{lim[key]:,}" + (" (ماهانه)" if monthly else " (روزانه)"), f"{now_v:,.0f}",
                     f"{d.get(iso(1), 0):,.0f}", UNKNOWN if monthly else f"{max(lim[key] - now_v, 0):,.0f}",
                     f"{peak:,.0f}" + ("" if monthly else f" ({pct:.0f}٪)")])
        if not monthly and pct >= 70:
            alerts.append(f"⚠️ {label}: بیشترین مصرف ۷ روز اخیر {pct:.0f}٪ سقف رایگان بوده است.")
    T(["منبع", "سقف", "امروز", "دیروز", "باقی‌مانده امروز", "بیشترین در ۷ روز"], rows)
    if data.get("d1size") is not None:
        latest = {}
        for r in sorted(data["d1size"], key=lambda r: r["dimensions"]["date"]):
            latest[r["dimensions"]["databaseId"]] = r["max"]["databaseSizeBytes"] or 0
        used = sum(latest.values())
        P(f"حجم D1: {used / 1048576:,.1f} مگابایت از ۵٬۱۲۰؛ بزرگ‌ترین دیتابیس "
          f"{max(latest.values(), default=0) / 1048576:,.1f} مگابایت (سقف هر دیتابیس رایگان: ۵۰۰).")
    for a in alerts:
        P(a)

    if data.get("ai") is not None:
        models = {}
        for r in data["ai"]:
            name = r["dimensions"]["modelId"]
            models[name] = models.get(name, 0) + (r["sum"]["totalNeurons"] or 0)
        daily = by_day(data["ai"], lambda r: r["sum"]["totalNeurons"])
        over = sum(max(v - 10000, 0) for v in daily.values())
        H("مصرف Workers AI در ۷ روز، به تفکیک مدل")
        T(["مدل", "نورون", "ارزش دلاری"],
          [[k, f"{v:,.0f}", Money(v / 1000 * PRICES["neuron_usd_per_1000"])]
           for k, v in sorted(models.items(), key=lambda x: -x[1])] or [["مصرفی ثبت نشده", "0", Money(0)]])
        P("مقدار بالاتر از سقف رایگان در این ۷ روز: ", f"{over:,.0f} نورون ≈ ",
          Money(over / 1000 * PRICES["neuron_usd_per_1000"]),
          ". در پلن رایگان این مقدار صورت‌حساب نمی‌شود و درخواست خطا می‌گیرد.")

    # ۲) سرویس‌ها
    usage = data.get("usage")
    H("۲) سرویس‌های AI متصل (۳۰ روز اخیر، ثبت‌شده در خود اپ)")
    real = [r for r in (usage or []) if not r["cached"]]
    prov = {}
    for r in real:
        x = prov.setdefault(r["provider"], {"ok": 0, "fail": 0, "in": 0, "out": 0, "today": 0, "tt": 0,
                                            "cost": 0.0, "low": 0.0, "paid": False})
        x["ok" if r["ok"] else "fail"] += r["n"]
        x["in"] += r["in_tok"]
        x["out"] += r["out_tok"]
        if r["day"] == iso(0):
            x["today"] += r["n"]
            x["tt"] += r["in_tok"] + r["out_tok"]
        c = price(r["provider"], r["in_tok"], r["out_tok"], r["day"])
        if c is not None:
            x["paid"] = True
            x["cost"] += c
            x["low"] += price(r["provider"], r["in_tok"], r["out_tok"], r["day"], False)
    if usage is None:
        P("داده‌ی مصرف خوانده نشد: " + UNKNOWN)
    elif not prov:
        P("در ۳۰ روز اخیر درخواست AI ثبت نشده است.")
    else:
        T(["سرویس", "موفق", "ناموفق", "توکن تقریبی", "امروز", "هزینه‌ی تخمینی اگر پولی باشد (سقف)"],
          [[k, f"{v['ok']:,}", f"{v['fail']:,}", f"{v['in'] + v['out']:,}", f"{v['today']:,}",
            Money(v["cost"]) if v["paid"] else "تعرفه ثبت نشده"]
           for k, v in sorted(prov.items(), key=lambda x: -(x[1]["ok"] + x[1]["fail"]))])
        if "deepseek" in prov:
            P("DeepSeek اگر همه در ساعت ارزان بوده باشد: ", Money(prov["deepseek"]["low"]),
              "؛ اگر همه در ساعت اوج: ", Money(prov["deepseek"]["cost"]), ".")
        recorded = sum(r["cost"] for r in real) / 1e6
        P("هزینه‌ای که خود اپ ثبت کرده (طبق AI_PRICING): ", Money(recorded),
          ". صورت‌حساب واقعی را فقط پنل هر سرویس نشان می‌دهد.")
    H("همه‌ی سرویس‌های متصل در تنظیمات")
    chains = dict(data.get("vars", {}))
    chains.update({r["k"][3:]: r["v"] for r in data.get("settings") or []
                   if r["k"].startswith(("ai:AI_PROVIDER", "ai:SEC_"))})
    listed = {}
    for name, value in chains.items():
        for item in value.split(","):
            pr = item.split(":")[0].strip().lower()
            if pr:
                listed.setdefault(pr, set()).add(name)
    for pr in ["cloudflareai", *prov]:
        if pr not in ("all_failed", "n/a"):
            listed.setdefault(pr, set())
    paid = {"deepseek", "openai", "avalai", "grok", "openrouter"}
    keyless = {"kilocode", "llm7", "ovhcloud"}
    T(["سرویس", "نوع", "تعداد زنجیره‌ها", "درخواست ۳۰ روز", "سهمیه‌ی باقی‌مانده"],
      [[pr, "پولی" if pr in paid else "رایگان، بدون کلید" if pr in keyless else "سهمیه‌ی رایگان یا پولی (بسته به حساب)",
        len(c), UNKNOWN if usage is None else f"{prov[pr]['ok'] + prov[pr]['fail']:,}" if pr in prov else "0",
        "جدول بخش ۱" if pr == "cloudflareai" else "توضیح در جدول بعدی همین گزارش" if pr in ("groq", "deepseek") else UNKNOWN]
       for pr, c in sorted(listed.items())])
    P("وجود یا نبود کلید هر سرویس (Secretهای Cloudflare) بررسی نمی‌شود.")
    H("باقی‌مانده‌ی سهمیه‌ی سرویس‌های بیرونی")
    g = prov.get("groq", {"today": 0, "tt": 0})
    P(f"Groq امروز دست‌کم {g['today']:,} درخواست و حدود {g['tt']:,} توکن داشته است. سقف توکن رایگان gpt-oss-120b "
      "۲۰۰٬۰۰۰ در روز گزارش شده؛ سقف درخواست بین منابع متناقض است (۱۰۰ یا ۱٬۰۰۰). عدد حساب خودت: console.groq.com/settings/limits")
    P("Gemini، Cerebras، Mistral و بقیه: باقی‌مانده " + UNKNOWN + " است (بدون مصرف سهمیه قابل خواندن نیست)؛ پنل هر سرویس را ببین.")
    if data.get("balance"):
        for b in data["balance"]:
            if b.get("currency") == "USD":
                P("موجودی DeepSeek: ", Money(float(b.get("total_balance") or 0)))
            else:
                P(f"موجودی DeepSeek: {b.get('total_balance')} {b.get('currency')}")
    else:
        P("موجودی DeepSeek: " + UNKNOWN + " (وضعیت اتصال را ببین).")
    if data.get("glob"):
        T(["روز", "درخواست AI (شمارنده‌ی سرور)", "تبدیل صدا (Whisper)"],
          [[r["day"], f"{r['ai_count']:,}", f"{r['whisper_count']:,}"] for r in data["glob"]])

    # ۳) قابلیت‌ها
    H("۳) قابلیت‌های پرمصرف (۳۰ روز)")
    feats = {}
    for r in usage or []:
        x = feats.setdefault(r["feature"], {"api": 0, "cache": 0, "tok": 0, "cost": 0.0})
        x["cache" if r["cached"] else "api"] += r["n"]
        x["tok"] += r["in_tok"] + r["out_tok"]
        x["cost"] += r["cost"] / 1e6
    total = sum(x["tok"] for x in feats.values())
    ranked = sorted(feats.items(), key=lambda x: (-x[1]["tok"], -x[1]["api"]))
    if ranked:
        T(["قابلیت", "درخواست به AI", "از کش", "سهم توکن", "هزینه‌ی ثبت‌شده"],
          [[FEATURES.get(k, k), f"{v['api']:,}", f"{v['cache']:,}",
            f"{v['tok'] * 100 / total:.0f}٪" if total else "۰٪", Money(v["cost"])] for k, v in ranked])
    else:
        P(UNKNOWN if usage is None else "داده‌ای ثبت نشده است.")

    # تفکیک هزینه
    H("۴) تفکیک هزینه‌ی واقعی، تخمینی و سهمیه‌ی رایگان")
    est = lambda name: Money(prov[name]["cost"]) if name in prov else (UNKNOWN if usage is None else Money(0))
    neurons = UNKNOWN
    if data.get("ai") is not None:
        neurons = f"{sum(r['sum']['totalNeurons'] or 0 for r in data['ai'] if r['dimensions']['date'] == iso(0)):,.0f} از ۱۰٬۰۰۰ نورون امروز"
    T(["قلم", "نوع", "مقدار", "توضیح"],
      [["DeepSeek", "✅ واقعی", Money(spent) if spent is not None else UNKNOWN, spent_note or "کلید تنظیم نشده"],
       ["Cloudflare (صورت‌حساب)", "⚪ نامشخص", UNKNOWN, "مبلغ صورت‌حساب را این ایجنت نمی‌خواند؛ پنل Billing"],
       ["DeepSeek، ۳۰ روز", "🟡 تخمینی", est("deepseek"), "توکن تقریبی × تعرفه‌ی ساعت اوج"],
       ["Gemini، ۳۰ روز", "🟡 تخمینی", est("gemini"), "فقط اگر کلید پولی باشد"],
       ["Workers AI", "🟢 سهمیه‌ی رایگان", neurons, "مصرف واقعی؛ زیر سقف هزینه ندارد"],
       ["سایر سرویس‌های رایگان", "🟢 سهمیه‌ی رایگان", UNKNOWN, "باقی‌مانده بدون مصرف سهمیه قابل خواندن نیست"]])

    # سه اقدام اولویت‌دار
    actions = []
    saved = {r["k"][3:]: r["v"] for r in data.get("settings") or []}
    chain = saved.get("AI_PROVIDER_TRANSLATE") or data.get("vars", {}).get("AI_PROVIDER_TRANSLATE", "")
    fails = sum(v["fail"] for v in prov.values())
    calls = fails + sum(v["ok"] for v in prov.values())
    if usage is None or data.get("workers") is None or data.get("ai") is None:
        actions.append(("اتصال فقط‌خواندنی Cloudflare را کامل کن", "بدون آن مصرف واقعی معلوم نیست (docs/AI-COST.md بخش ۸)."))
    if alerts:
        actions.append(("سهمیه‌ی Cloudflare نزدیک سقف است", alerts[0].lstrip("⚠️ ") + " سرویس cloudflareai را در زنجیره‌ها عقب‌تر ببر."))
    if calls and fails * 100 / calls >= 5:
        actions.append(("سرویس‌های خراب را از ابتدای زنجیره بردار", f"{fails * 100 / calls:.0f}٪ درخواست‌ها ناموفق بوده است."))
    if chain.split(",")[0].strip() == "deepseek":
        actions.append(("برای ترجمه‌ی تکی یک سرویس رایگان را اول بگذار", "الان DeepSeek پولی اول است. اول کیفیت فارسی را با ۳۰ جمله مقایسه کن."))
    if "gemini" in prov and today.isoformat() <= "2027-01-15":
        actions.append(("وضعیت کلید Gemini را بررسی کن", "اگر پولی است، قیمت از ۱ ژانویه ۲۰۲۷ دو برابر می‌شود."))
    if "deepseek" in prov:
        actions.append(("AvalAI را برای DeepSeek آزمایش کن", "تعرفه‌ی آن در همه‌ی ساعت‌ها برابر ساعت ارزان DeepSeek اعلام شده و پرداخت ریالی است."))
    for k, v in ranked[:3]:
        n = v["api"] + v["cache"]
        if n >= 50 and v["cache"] * 100 / n < 30:
            actions.append((f"کشِ «{FEATURES.get(k, k)}» را بررسی کن", f"فقط {v['cache'] * 100 / n:.0f}٪ درخواست‌ها از کش جواب گرفته است."))
            break
    actions += [("سقف هزینه و هشدار بگذار", "در سرویس پولی مبلغ کم شارژ کن و برای کلید سقف تعیین کن."),
                ("گزارش هفته‌ی بعد را مقایسه کن", "هر بار فقط یک تغییر بده تا اثرش معلوم شود."),
                ("کیفیت فارسی مدل ارزان‌تر را بسنج", "قبل از هر تغییر، ۳۰ جمله‌ی واقعی را مقایسه کن.")]
    top = [("h", "🎯 سه اقدام پیشنهادی به ترتیب اولویت"),
           ("t", ["اولویت", "اقدام", "چرا / چطور"],
            [[label, a, why] for label, (a, why) in zip(("🔴 ۱", "🟠 ۲", "⚪ ۳"), actions)])]
    B[top_at:top_at] = top

    # ۵) مقایسه
    H("۵) مقایسه‌ی مدل‌های رایگان و ارزان‌تر")

    def usd_cell(s):
        parts = [Money(float(x)) for x in s.split("/")]
        return parts[0] if len(parts) == 1 else parts

    T(["مدل", "سهمیه‌ی رایگان", "ورودی / ۱M توکن", "خروجی / ۱M توکن", "پرداخت تومانی مستقیم", "نکته"],
      [[m[0], m[1], usd_cell(m[2]), usd_cell(m[3]), m[4], m[5]] for m in PRICES["models"]])
    P(f"قیمت‌ها در {PRICES['checked']} بررسی شده و دستی در ai_cost_prices.json به‌روز می‌شوند. کیفیت فارسی آزمایش نشده است.")

    # ۶) پیش‌بینی
    H("۶) پیش‌بینی ۳۰ روز آینده")
    daily = {}
    for r in real:
        if r["day"] == iso(0):
            continue
        x = daily.setdefault(r["day"], {"n": 0, "ds": [0, 0], "gm": [0, 0]})
        x["n"] += r["n"]
        key = {"deepseek": "ds", "gemini": "gm"}.get(r["provider"])
        if key:
            x[key][0] += r["in_tok"]
            x[key][1] += r["out_tok"]
    if len(daily) < 3:
        P("کمتر از ۳ روز کامل داده هست؛ پیش‌بینی " + UNKNOWN + ".")
    else:
        first = min(daily)
        span = min(7, (today - datetime.date.fromisoformat(first)).days)
        window = [daily.get(iso(i), {"n": 0, "ds": [0, 0], "gm": [0, 0]}) for i in range(1, span + 1)]
        avg = lambda f: sum(f(x) for x in window) / span * 30
        n30 = avg(lambda x: x["n"])
        ds = price("deepseek", avg(lambda x: x["ds"][0]), avg(lambda x: x["ds"][1]), "2027-01-01")
        gm = price("gemini", avg(lambda x: x["gm"][0]), avg(lambda x: x["gm"][1]), "2027-01-01")
        P(f"بر پایه‌ی میانگین {span} روز اخیر: حدود {n30:,.0f} درخواست AI در ۳۰ روز.")
        T(["سناریو", "DeepSeek ماهانه", "Gemini ماهانه (اگر پولی، تعرفه‌ی ۲۰۲۷)", "جمع ماهانه", "جمع سالانه"],
          [[name, Money(ds * k), Money(gm * k), Money((ds + gm) * k), Money((ds + gm) * k * 365 / 30)]
           for name, k in (("ادامه‌ی وضع فعلی", 1), ("رشد ۲ برابری", 2), ("رشد ۵ برابری", 5))])
        prev = [daily.get(iso(i), {"n": 0})["n"] for i in range(8, 15)]
        if first <= iso(14) and sum(prev):
            change = (sum(x["n"] for x in window) - sum(prev)) * 100 / sum(prev)
            P(f"روند: {change:+.0f}٪ نسبت به هفته‌ی قبل.")
        P("این برآورد است (سقف تعرفه، توکن تقریبی)، نه صورت‌حساب.")

    if data.get("ai") is not None:
        total_n = sum(r["sum"]["totalNeurons"] or 0 for r in data["ai"] if r["dimensions"]["date"] != iso(0))
        extra = max(total_n / 6 - 10000, 0) * 30
        P(f"نورون Workers AI: میانگین ۶ روز کامل اخیر {total_n / 6:,.0f} در روز. هزینه‌ی مازاد ۳۰ روز در پلن پولی: ",
          Money(extra / 1000 * PRICES["neuron_usd_per_1000"]), " (به‌علاوه‌ی حداقل ماهانه‌ی ", Money(PRICES["workers_paid_min_usd"]), "). سالانه با حداقل اشتراک: ",
          Money((extra / 1000 * PRICES["neuron_usd_per_1000"] + PRICES["workers_paid_min_usd"]) * 12), ".")

    # ۷) تومانی
    H("۷) جابه‌جایی به سرویس با پرداخت تومانی")
    tin = sum(v["in"] for v in prov.values())
    tout = sum(v["out"] for v in prov.values())
    P(f"قیمت‌ها برای DeepSeek V4.1 Flash و هر ۱ میلیون توکن است. هزینه‌ی ماهانه برای کل حجم ۳۰ روز اخیر تو "
      f"({tin + tout:,} توکن) تخمین زده شده است.")
    rows = []
    for name, i, o, ti, to, src in PRICES["offers"]:
        own = (tin * ti + tout * to) / 1e6 if ti else None
        calc = (tin * i + tout * o) / 1e6 if i else None
        rows.append([name, Money(i) if i else UNKNOWN, Money(o) if o else UNKNOWN,
                     f"{ti:,} / {to:,}" if ti else UNKNOWN,
                     f"{own:,.0f} تومان" if own is not None and tin + tout else UNKNOWN,
                     Money(calc) if calc is not None and tin + tout else UNKNOWN, src])
    T(["سرویس", "ورودی دلاری", "خروجی دلاری", "تومان اعلامی (ورودی / خروجی)", "ماهانه با تومان اعلامی",
       "ماهانه با دلارِ تو", "منبع"], rows)
    P(f"قیمت‌ها در {PRICES['checked']} از سایت خود سرویس‌ها برداشته شده و عوض می‌شوند. کیفیت، پایداری و امنیت آن‌ها "
      "آزمایش نشده است؛ متن کاربران از سرور واسطه رد می‌شود.")
    T(["سرویس", "پرداخت", "شرایط اعلام‌شده", "نکته"], PRICES["terms"])
    P("ترتیب امن: ۱) فقط یک سرویس را با اعتبار کم آزمایش کن ۲) کیفیت فارسی و سرعت را بسنج ۳) آن را پشتیبان زنجیره کن "
      "۴) بعد اولویت بده. ایجنت هیچ‌کدام را خودش فعال نمی‌کند.")

    H("آموزش کوتاه مدیریت هزینه")
    for t in ["۱. اول بخش ۱ را ببین: آیا چیزی نزدیک سقف است؟",
              "۲. بعد بخش ۳: کدام قابلیت بیشترین توکن را دارد؟",
              "۳. هر هفته فقط یک تغییر بده و کیفیت را با چند جمله‌ی واقعی بسنج.",
              "۴. در سرویس پولی مبلغ کم شارژ کن و برای کلید سقف هزینه بگذار.",
              "۵. هفته‌ی بعد مقایسه کن؛ اگر کیفیت بد شد تغییر را برگردان."]:
        P(t)

    # ۸) نامشخص‌ها
    H("۸) چه چیزهایی اندازه‌گیری نمی‌شود")
    for t in ["توکن‌ها تخمینی‌اند (اپ توکن واقعی سرویس را ثبت نمی‌کند).",
              "صدای آنلاین (TTS)، تصویرهای موضوعی و Whisper در جدول سرویس‌ها نیستند (نورون‌ها فقط سهم Cloudflare را نشان می‌دهند).",
              "تلاش‌های ناموفق میانی زنجیره و ترجمه‌ی روی گوشی شمرده نمی‌شوند.",
              "Supabase، تبدیل تصویر Cloudflare و دقیقه‌های GitHub Actions: " + UNKNOWN + "."]:
        P("• " + t)
    return B


# ---------------- خروجی ----------------
def parse_rate(text):
    s = str(text or "").translate(str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "01234567890123456789"))
    s = re.sub(r"[,٬\s]|تومان|تومن", "", s).replace("هزار", "000")
    return int(s) if re.fullmatch(r"\d{4,9}", s) else 0


def usd(v):
    return f"${v:,.2f}" if v >= 1 else f"${v:,.4f}" if v else "$0"


def md_cell(v, rate):
    if isinstance(v, list):
        return " / ".join(md_cell(x, rate) for x in v)
    if isinstance(v, Money):
        return usd(v) + (f" ({v * rate:,.0f} تومان)" if rate else "")
    return str(v).replace("|", "\\|").replace("\n", " ")


def to_markdown(blocks, rate):
    out = [f"نرخ دلار: **{rate:,} تومان**" if rate else
           "نرخ دلار وارد نشده: پنل مدیریت ← کادر «نرخ دلار» را پر کن و ذخیره بزن."]
    if os.environ.get("REPO_PRIVATE") == "false":
        out.append("\n> ⚠️ این ریپو عمومی است و این گزارش برای همه قابل دیدن است.")
    for b in blocks:
        if b[0] == "h":
            out += ["", "## " + b[1]]
        elif b[0] == "p":
            out += ["", "".join(md_cell(x, rate) for x in b[1])]
        else:
            out += ["", "| " + " | ".join(b[1]) + " |", "|" + "---|" * len(b[1])]
            out += ["| " + " | ".join(md_cell(c, rate) for c in r) + " |" for r in b[2]]
    return "\n".join(out) + "\n"


def html_cell(v):
    if isinstance(v, list):
        return " / ".join(html_cell(x) for x in v)
    if isinstance(v, Money):
        return f'<span dir="ltr">{usd(v)}</span><small data-usd="{float(v):.8f}"></small>'
    return html.escape(str(v))


def to_html(blocks, rate):
    body = []
    for b in blocks:
        if b[0] == "h":
            body.append(f"<h2>{html.escape(b[1])}</h2>")
        elif b[0] == "p":
            body.append("<p>" + "".join(html_cell(x) for x in b[1]) + "</p>")
        else:
            head = "".join(f"<th>{html.escape(h)}</th>" for h in b[1])
            rows = "".join("<tr>" + "".join(f"<td>{html_cell(c)}</td>" for c in r) + "</tr>" for r in b[2])
            body.append(f'<div class="w"><table><tr>{head}</tr>{rows}</table></div>')
    return f"""<!doctype html><html lang="fa" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>گزارش هزینه‌ی AI</title>
<style>:root{{color-scheme:light dark}}body{{font:15px/1.8 system-ui,Tahoma,sans-serif;margin:0 auto;max-width:900px;padding:12px}}
h2{{font-size:17px}}.w{{overflow-x:auto}}table{{border-collapse:collapse;min-width:100%}}th,td{{border:1px solid #8886;padding:4px 8px}}
.box{{border:2px solid #c9a227;border-radius:10px;padding:10px}}input{{font-size:18px;padding:6px;width:12em;max-width:100%}}small{{opacity:.75;margin-inline-start:.4em}}</style></head>
<body><h1>💰 هزینه و بهینه‌سازی AI</h1>
<div class="box"><label for="rate">قیمت هر دلار به تومان:</label><br>
<input id="rate" inputmode="numeric" placeholder="عدد را وارد کن" value="{rate or ''}"></div>
{''.join(body)}
<script>
const box=document.getElementById('rate');
const digits=s=>s.replace(/هزار/g,'000').replace(/[۰-۹]/g,d=>'۰۱۲۳۴۵۶۷۸۹'.indexOf(d)).replace(/[٠-٩]/g,d=>'٠١٢٣٤٥٦٧٨٩'.indexOf(d)).replace(/[^0-9]/g,'');
function show(){{const r=Number(digits(box.value));
document.querySelectorAll('[data-usd]').forEach(e=>e.textContent=r?Math.round(e.dataset.usd*r).toLocaleString('fa-IR')+' تومان':'');}}
try{{if(!box.value)box.value=localStorage.getItem('usdToman')||''}}catch(e){{}}
box.addEventListener('input',()=>{{try{{localStorage.setItem('usdToman',box.value)}}catch(e){{}}show()}});show();
</script></body></html>"""


def main():
    now = datetime.datetime.now(datetime.timezone.utc)
    report = str(HERE / "report.sh")
    old = subprocess.run(["bash", report, "get", TITLE], capture_output=True, text=True, cwd=ROOT)
    m = re.search(r"<!--usd_toman:(\d+)-->", old.stdout)
    rate = parse_rate(os.environ.get("USD_TOMAN")) or (int(m.group(1)) if m else 0)
    if old.returncode and not rate:
        print("::warning::گزارش قبلی خوانده نشد؛ نرخ دلار قبلی در دسترس نیست")
    data = collect(now)
    # اولویت: عدد همین اجرا ← نرخ پنل مدیریت ← عدد گزارش قبلی
    if not parse_rate(os.environ.get("USD_TOMAN")) and data.get("fx"):
        try:
            rate = int(float(data["fx"][0]["v"])) or rate
        except (KeyError, TypeError, ValueError):
            pass
    prev = re.search(r"<!--ds:(\{[^}]*\})-->", old.stdout)
    try:
        prev = json.loads(prev.group(1)) if prev else None
    except ValueError:
        prev = None
    if old.returncode:
        state, spent, note = None, None, "گزارش قبلی خوانده نشد"
    else:
        state, spent, note = balance_state(data, prev, now)
    blocks = build(data, now, spent, note if data.get("ds_key") else "")
    out = ROOT / "ai-cost-report"
    out.mkdir(exist_ok=True)
    (out / "ai-cost-report.html").write_text(jalali.add(to_html(blocks, rate)), encoding="utf-8")
    md = to_markdown(blocks, rate) + "\n_آموزش: docs/AI-COST.md_\n" + (f"<!--usd_toman:{rate}-->\n" if rate else "")
    md += f"<!--ds:{json.dumps(state)}-->\n" if state else ""
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".md", delete=False) as fh:
        fh.write(md)
    put = subprocess.run(["bash", report, "put", TITLE, fh.name], capture_output=True, text=True, cwd=ROOT)
    os.unlink(fh.name)
    if put.returncode:
        raise SystemExit("ثبت Issue ناموفق بود: " + put.stderr[-300:])
    print("report saved")


if __name__ == "__main__":
    main()
