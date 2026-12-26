// 🛑 نشانه‌ی «خطای D1 در همین درخواست». وقتی سقف‌ها قابلِ بررسی نیستند، فقط مدلِ رایگان مجاز است (load.js).
const failed = new WeakSet();
export const markD1Error = (request) => { if (request) failed.add(request); };
export const hasD1Error = (request) => !!request && failed.has(request);
