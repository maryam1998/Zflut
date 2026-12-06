// 💎 نسخه‌ی «آفلاینِ Pro» لغاتِ مقاطع تحصیلی (Preschool … University) → assets/data/pro_edu_bundle.bin
// تا تبِ لغات (مثلِ تبِ Talk) همان لحظه و بدونِ اینترنت بالا بیاید؛ نسخه‌ی کاملِ سرور بعداً در پس‌زمینه جایگزین می‌شود.
// اجرا (بعد از هر تغییرِ paid-content/education/primary-*.json):  node scripts/build-pro-edu-bundle.mjs
// ⚠️ XOR فقط مخفی‌سازیِ ساده است، نه رمزنگاریِ واقعی.
import fs from "node:fs";

const KEY = "lingova-pro-edu-v1";
const out = {};
for (const lv of ["a1", "a2", "b1", "b2", "c1"]) {
  out[`primary-${lv}`] = JSON.parse(fs.readFileSync(`paid-content/education/primary-${lv}.json`, "utf8"));
}
const b = Buffer.from(JSON.stringify(out), "utf8");
const k = Buffer.from(KEY, "utf8");
for (let i = 0; i < b.length; i++) b[i] ^= k[i % k.length];
fs.writeFileSync("assets/data/pro_edu_bundle.bin", b);
console.log("pro_edu_bundle.bin", (b.length / 1024).toFixed(0), "KB");
