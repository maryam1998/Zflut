import 'package:flutter_test/flutter_test.dart';
import 'package:zflut/core/analytics/conv_turns.dart';

void main() {
  String newId() => 'new-id';

  test('صف: رویدادِ کاربرِ دیگر فرستاده نمی‌شود و فقط ارسال‌شده‌ها حذف می‌شوند', () {
    final a = <String, dynamic>{'id': '1', 'a': 'u1'};
    final b = <String, dynamic>{'id': '2', 'a': 'u2'};
    final c = <String, dynamic>{'id': '3'};
    final q = [a, b, c];
    final sent = nextEventBatch(q, 'u1', 50);
    expect(sent, [a, c]);
    q.remove(a); // سرریزِ صف وسطِ ارسال
    final d = <String, dynamic>{'id': '4'};
    q.add(d);
    removeSentEvents(q, sent);
    expect(q, [b, d]);
  });

  test('پیامِ تازه هنوز شمرده نشده', () {
    expect(const ConvTurn('a').counted, isFalse);
  });

  test('پاسخ دوباره / ویرایشِ پیامِ شمرده‌شده: همان نوبت', () {
    final t = ConvTurn.resend(turnId: 'a', counted: true, answered: true, newId: newId);
    expect([t.id, t.counted], ['a', true]);
  });

  test('تلاشِ دوباره بعد از خطا: هنوز نوبت حساب نشده', () {
    final t = ConvTurn.resend(turnId: 'a', counted: false, answered: false, newId: newId);
    expect([t.id, t.counted], ['a', false]);
  });

  test('پیامِ قدیمیِ جواب‌گرفته: نوبتِ ساختگی ثبت نمی‌شود', () {
    final t = ConvTurn.resend(turnId: '', counted: false, answered: true, newId: newId);
    expect([t.id, t.counted], ['new-id', true]);
  });

  test('پیامِ قدیمیِ بی‌جواب: با اولین پاسخ یک نوبت', () {
    final t = ConvTurn.resend(turnId: '', counted: false, answered: false, newId: newId);
    expect(t.counted, isFalse);
  });
}
