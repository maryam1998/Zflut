// 👑 لایه‌ی سراسریِ «انتخاب و کپیِ متن» برای مدیر برداشته شد:
// گذاشتنِ SelectionArea روی کلِ برنامه احتمالاً باعثِ هنگ (ANR) در حسابِ مدیر بود.
// ویجت نگه داشته شده تا app.dart دست نخورد؛ فقط همان child را برمی‌گرداند.
import 'package:flutter/widgets.dart';

class AdminCopyHost extends StatelessWidget {
  final Widget child;
  const AdminCopyHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}
