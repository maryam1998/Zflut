# 📘 درس 24: کار پس‌زمینه (Android)

## در پروژه چه می‌کند؟
یادآور روزانه‌ی تمرین را نشان می‌دهد.

## اصطلاحات
**BroadcastReceiver:** کدی که با یک رویداد (مثلاً زنگ ساعت) بیدار می‌شود. **SharedPreferences:** حافظه‌ی ساده.

## کد پروژه
📍 `android/app/src/main/java/com/linglearn/app/overlay/ReminderReceiver.java` — خط 19 تا 30
```java
  19 | public class ReminderReceiver extends BroadcastReceiver {
  20 | 
  21 |     static final String PREFS = "zflut_reminder";
  22 |     private static final String ACT_FIRE = "com.linglearn.app.REMINDER_FIRE";
  23 |     private static final String CH = "zflut_reminder";
  24 |     private static final int NID = 7430;
  25 | 
  26 |     /** از BubblePlugin: ذخیره‌ی تنظیمات و (دوباره) زمان‌بندی. */
  27 |     static void configure(Context ctx, boolean enabled, int hour, int minute, String title, String body) {
  28 |         SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
  29 |         sp.edit().putBoolean("on", enabled).putInt("h", hour).putInt("m", minute)
  30 |                 .putString("title", title).putString("body", body).apply();
```

## توضیح خط‌به‌خط
- `extends BroadcastReceiver`: گیرنده‌ی رویداد.
- `PREFS, ACT_FIRE, CH, NID`: نام حافظه، رویداد، کانال و شماره‌ی اعلان.
- `configure(...)`: روشن/خاموش، ساعت و متن یادآور.
- `sp.edit()...apply()`: ذخیره کن.

## منابع رسمی
- https://developer.android.com/develop/background-work/background-tasks/broadcasts
