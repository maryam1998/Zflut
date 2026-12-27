# 📘 درس 4: Commit و تاریخچه (Git)

## در پروژه چه می‌کند؟
تغییرهای زیپ آپلودشده را خودکار ثبت می‌کند.

## اصطلاحات
**Git:** دفتر تاریخچه‌ی کد. **commit:** عکس ثبت‌شده از تغییرات. **push:** فرستادن به GitHub.

## کد پروژه
📍 `.github/workflows/unzip-patch.yml` — خط 85 تا 93
```bash
  85 |           git config user.name  "github-actions[bot]"
  86 |           git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
  87 |           git add -A
  88 |           if git diff --cached --quiet; then
  89 |             echo "changed=false" >> "$GITHUB_OUTPUT"
  90 |             echo "No changes to commit."
  91 |           else
  92 |             git commit -m "chore: apply patch zip"
  93 |             git push
```

## توضیح خط‌به‌خط
- `git config`: نام و ایمیل ثبت‌کننده (اینجا ربات).
- `git add -A`: همه‌ی تغییرها را آماده‌ی ثبت کن.
- `git diff --cached --quiet`: اگر تغییری نیست، کاری نکن.
- `git commit -m`: ثبت با پیام.
- `git push`: ارسال.

## منابع رسمی
- https://git-scm.com/book/en/v2
- https://docs.github.com/en/get-started
