import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:interview_coach/models/interview_config.dart';
import 'package:interview_coach/services/gemini_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A fake Gemini server: [statusFor] decides the status code per key.
class _FakeGemini {
  final Map<String, List<int>> plan;
  final List<String> keysUsed = [];

  _FakeGemini(this.plan);

  MockClient get client => MockClient((request) async {
    final key = request.headers['x-goog-api-key']!;
    keysUsed.add(key);
    final codes = plan[key]!;
    final code = codes.length > 1 ? codes.removeAt(0) : codes.first;
    if (code == 200) {
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'Question from $key'},
                ],
              },
            },
          ],
        }),
        200,
      );
    }
    final body = code == 400
        ? '{"error":{"status":"INVALID_ARGUMENT","message":"API key not valid","details":[{"reason":"API_KEY_INVALID"}]}}'
        : '{"error":{"code":$code}}';
    return http.Response(body, code);
  });
}

const _config = InterviewConfig(role: 'Flutter Developer');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GeminiService.resetForTesting();
    GeminiService.retryDelay = Duration.zero;
  });

  tearDown(() {
    GeminiService.debugKeys = null;
    GeminiService.debugClient = null;
  });

  test('uses the first key while it works', () async {
    final fake = _FakeGemini({
      'k1': [200],
      'k2': [200],
    });
    GeminiService.debugKeys = ['k1', 'k2'];
    GeminiService.debugClient = fake.client;

    expect(await GeminiService.generateQuestion(_config), 'Question from k1');
    expect(fake.keysUsed, ['k1']);
  });

  test(
    'switches to key 2 when key 1 hits its limit, and remembers it',
    () async {
      final fake = _FakeGemini({
        'k1': [429],
        'k2': [200],
      });
      GeminiService.debugKeys = ['k1', 'k2'];
      GeminiService.debugClient = fake.client;

      expect(await GeminiService.generateQuestion(_config), 'Question from k2');
      expect(fake.keysUsed, ['k1', 'k2']);

      // Next request starts directly with key 2.
      fake.keysUsed.clear();
      await GeminiService.generateQuestion(_config);
      expect(fake.keysUsed, ['k2']);

      // The choice survives an app restart.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('gemini_active_key_index'), 1);
    },
  );

  test('goes back to key 1 when key 2 runs out', () async {
    final fake = _FakeGemini({
      'k1': [429, 200],
      'k2': [200, 429],
    });
    GeminiService.debugKeys = ['k1', 'k2'];
    GeminiService.debugClient = fake.client;

    await GeminiService.generateQuestion(_config); // k1 429 → k2 ok
    fake.keysUsed.clear();
    expect(await GeminiService.generateQuestion(_config), 'Question from k1');
    expect(fake.keysUsed, ['k2', 'k1']); // k2 429 → back to k1
  });

  test('a clear error when every key is out of quota', () async {
    final fake = _FakeGemini({
      'k1': [429],
      'k2': [429],
    });
    GeminiService.debugKeys = ['k1', 'k2'];
    GeminiService.debugClient = fake.client;

    expect(
      () => GeminiService.generateQuestion(_config),
      throwsA(
        isA<AiServiceException>().having(
          (e) => e.message,
          'message',
          contains('All 2 API keys have reached their limit'),
        ),
      ),
    );
  });

  test('skips an invalid key', () async {
    final fake = _FakeGemini({
      'bad': [400],
      'good': [200],
    });
    GeminiService.debugKeys = ['bad', 'good'];
    GeminiService.debugClient = fake.client;

    expect(await GeminiService.generateQuestion(_config), 'Question from good');
  });

  test('retries once on 503 with the same key before giving up', () async {
    final fake = _FakeGemini({
      'k1': [503, 200],
    });
    GeminiService.debugKeys = ['k1'];
    GeminiService.debugClient = fake.client;

    expect(await GeminiService.generateQuestion(_config), 'Question from k1');
    expect(fake.keysUsed, ['k1', 'k1']);
  });

  test('ignores placeholder and duplicate keys', () async {
    final fake = _FakeGemini({
      'k1': [429],
    });
    GeminiService.debugKeys = ['k1', 'PASTE_SECOND_KEY_HERE', '', 'k1'];
    GeminiService.debugClient = fake.client;

    expect(
      () => GeminiService.generateQuestion(_config),
      throwsA(
        isA<AiServiceException>().having(
          (e) => e.message,
          'message',
          contains('daily quota'),
        ),
      ),
    );
  });
}
