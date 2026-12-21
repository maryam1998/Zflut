import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zflut/core/analytics/ai_kind.dart';

void main() {
  Future<Object?> header(Future<void> Function(Future<void> Function()) wrap,
      String url) async {
    Object? seen;
    final dio = Dio()
      ..interceptors.add(AiKindInterceptor((u) => u.startsWith('https://w.test')))
      ..interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
        seen = o.headers['X-Ai-Kind'];
        h.resolve(Response(requestOptions: o, statusCode: 200));
      }));
    await wrap(() async => dio.get<dynamic>(url));
    return seen;
  }

  test('هدر فقط داخلِ withAiKind و فقط برای Worker', () async {
    Future<void> tagged(Future<void> Function() f) => withAiKind('translate', f);
    expect(await header(tagged, 'https://w.test/x'), 'translate');
    expect(await header(tagged, 'https://other.test/x'), isNull);
    expect(await header((f) => f(), 'https://w.test/x'), isNull);
  });
}
