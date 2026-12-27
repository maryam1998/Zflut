# 📘 درس 24: کار پس‌زمینه (Android)

## اصطلاحات
**BroadcastReceiver:** کدی که با یک رویداد (مثلاً زنگ ساعت) بیدار می‌شود. **SharedPreferences:** حافظه‌ی ساده.

## کد واقعی
`android/app/src/main/java/com/linglearn/app/overlay/ReminderReceiver.java`
```java
public class ReminderReceiver extends BroadcastReceiver {

    static final String PREFS = "zflut_reminder";
    private static final String ACT_FIRE = "com.linglearn.app.REMINDER_FIRE";
    private static final String CH = "zflut_reminder";
    private static final int NID = 7430;

    /** از BubblePlugin: ذخیره‌ی تنظیمات و (دوباره) زمان‌بندی. */
    static void configure(Context ctx, boolean enabled, int hour, int minute, String title, String body) {
        SharedPreferences sp = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        sp.edit().putBoolean("on", enabled).putInt("h", hour).putInt("m", minute)
                .putString("title", title).putString("body", body).apply();
```
## توضیح خط‌به‌خط
- `extends BroadcastReceiver`: گیرنده‌ی رویداد.
- `PREFS, ACT_FIRE, CH, NID`: نام حافظه، رویداد، کانال و شماره‌ی اعلان.
- `configure(...)`: روشن/خاموش، ساعت و متن یادآور.
- `sp.edit()...apply()`: ذخیره کن.

## مثال مستقل
```java
public class Main {
  public static void main(String[] a) {
    int hour = 9;
    System.out.println("remind at " + hour);
  }
}
```
## تمرین پروژه
توضیح بده بعد از خاموش و روشن شدن گوشی، یادآور چطور باید برگردد؛ permission مربوط را پیدا کن.

## سؤال‌ها
1. چرا تنظیمات ذخیره می‌شود؟
2. `static final` یعنی چه؟

## منابع رسمی
- https://developer.android.com/develop/background-work/background-tasks/broadcasts
