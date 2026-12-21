import 'package:flutter_test/flutter_test.dart';
import 'package:zflut/core/topic_art/topic_art.dart';

void main() {
  test('کارت‌های منبع تصویرِ AI نمی‌گیرند', () {
    expect(topicArtEligible('health'), isTrue);
    expect(topicArtEligible('c:x'), isTrue);
    expect(topicArtEligible('src:pdf'), isFalse);
  });
}
