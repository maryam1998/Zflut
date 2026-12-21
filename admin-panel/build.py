# ساختِ src/admin_panel.js از admin-panel/panel.html (بعد از هر ویرایشِ panel.html اجرا کن:  python3 admin-panel/build.py)
import os
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, 'panel.html'), encoding='utf-8').read()
esc = src.replace('\\', '\\\\').replace('`', '\\`').replace('${', '\\${')
js = ('// ⚠️ این فایل از admin-panel/panel.html ساخته می‌شود (python3 admin-panel/build.py). فقط رابط؛ بدونِ داده.\n'
      'export const PANEL_HTML = `' + esc + '`;\n')
open(os.path.join(here, '..', 'src', 'admin_panel.js'), 'w', encoding='utf-8').write(js)
print('ok')
