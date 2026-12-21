import 'package:flutter_test/flutter_test.dart';
import 'package:zflut/core/analytics/conv_turns.dart';

void main() {
  String newId() => 'new-id';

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
