# 📘 درس 4: Commit و تاریخچه (Git)

## اصطلاحات
**Git:** دفتر تاریخچه‌ی کد. **commit:** عکس ثبت‌شده از تغییرات. **push:** فرستادن به GitHub.

## کد واقعی
`.github/workflows/unzip-patch.yml`
```bash
          git config user.name  "github-actions[bot]"
          git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
          git add -A
          if git diff --cached --quiet; then
            echo "changed=false" >> "$GITHUB_OUTPUT"
            echo "No changes to commit."
          else
            git commit -m "chore: apply patch zip"
            git push
```
## توضیح خط‌به‌خط
- `git config`: نام و ایمیل ثبت‌کننده (اینجا ربات).
- `git add -A`: همه‌ی تغییرها را آماده‌ی ثبت کن.
- `git diff --cached --quiet`: اگر تغییری نیست، کاری نکن.
- `git commit -m`: ثبت با پیام.
- `git push`: ارسال.

## مثال مستقل
```bash
git init
echo hi > a.txt
git add a.txt
git commit -m "first"
git log --oneline
```
## تمرین پروژه
در GitHub تاریخچه (History) فایل `README.md` را ببین و یک commit را توضیح بده.

## سؤال‌ها
1. فرق commit و push؟
2. برگشتن از یک commit با `git revert` چه می‌کند؟

## منابع رسمی
- https://git-scm.com/book/en/v2
- https://docs.github.com/en/get-started
