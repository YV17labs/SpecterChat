import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/domain/models/message_stats.dart';

void main() {
  test("a turn's sampling reads back as recorded, settings dropped since "
      'included', () {
    const sent = {'temperature': 1.0, 'topP': 0.95, 'topK': 20};
    final stats =
        MessageStats.fromJson(const {
              'runtimeType': 'generation',
              'model': 'qwen3.8:27b',
              'generation': sent,
              'startedAt': '2026-11-22T10:00:00.000Z',
              'durationMs': 1000,
              'outcome': 'completed',
            })
            as GenerationStats;
    expect(stats.generation, sent);
    expect(stats.toJson()['generation'], sent);
  });
}
