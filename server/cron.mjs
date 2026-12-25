// جایگزینِ Cron Triggers (زمان‌ها UTC، مثلِ Cloudflare).
const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

function field(spec, value, names) {
  if (spec === "*") return true;
  return spec.split(",").some((p) => (names && names.includes(p.toUpperCase()) ? names.indexOf(p.toUpperCase()) : Number(p)) === value);
}

export function cronMatches(expr, d) {
  const [min, hour, dom, mon, dow] = expr.trim().split(/\s+/);
  // در Cloudflare روزِ هفته‌ی عددی 1..7 است (1 = یکشنبه)
  const dowOk = /^[\d,]+$/.test(dow) ? field(dow, d.getUTCDay() + 1) : field(dow, d.getUTCDay(), DAYS);
  return field(min, d.getUTCMinutes()) && field(hour, d.getUTCHours()) && field(dom, d.getUTCDate()) &&
    field(mon, d.getUTCMonth() + 1) && dowOk;
}

export function startCron(crons, fire) {
  let last = 0;
  const timer = setInterval(() => {
    const now = new Date();
    const minute = Math.floor(now.getTime() / 60000);
    if (minute === last) return;
    last = minute;
    for (const c of crons) if (cronMatches(c, now)) fire(c, now.getTime());
  }, 15000);
  return () => clearInterval(timer);
}
