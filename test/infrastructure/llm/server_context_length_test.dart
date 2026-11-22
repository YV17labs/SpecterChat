import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/infrastructure/llm/server_context_length.dart';

void main() {
  group('runningModelsUri', () {
    test('replaces the /v1 of the OpenAI API', () {
      expect(
        runningModelsUri('http://localhost:11434/v1'),
        Uri.parse('http://localhost:11434/api/ps'),
      );
      expect(
        runningModelsUri('http://localhost:11434/v1/'),
        Uri.parse('http://localhost:11434/api/ps'),
      );
    });

    test('keeps the path, port and credentials the server sits under', () {
      expect(
        runningModelsUri('https://me:pw@box.lan:8443/ollama/v1'),
        Uri.parse('https://me:pw@box.lan:8443/ollama/api/ps'),
      );
    });

    test('null for what is not an http(s) URL', () {
      expect(runningModelsUri(''), isNull);
      expect(runningModelsUri('localhost:11434/v1'), isNull);
      expect(runningModelsUri('ftp://box.lan/v1'), isNull);
    });
  });

  group('readRunningModels', () {
    const ps = {
      'models': [
        {'name': 'gemma4:12b', 'model': 'gemma4:12b', 'context_length': 8192},
        {
          'name': 'qwen3.8:27b',
          'model': 'qwen3.8:27b',
          'context_length': 32768,
        },
      ],
    };

    test('the window the listed model was loaded with', () {
      expect(readRunningModels(ps, 'qwen3.8:27b'), (
        published: true,
        tokens: 32768,
      ));
      expect(readRunningModels(ps, 'gemma4:12b').tokens, 8192);
    });

    test('published, but no window, for a model not loaded yet', () {
      expect(readRunningModels(ps, 'qwen3.6:35b'), (
        published: true,
        tokens: null,
      ));
      expect(readRunningModels(const {'models': <Object>[]}, 'x'), (
        published: true,
        tokens: null,
      ));
      expect(
        readRunningModels(const {
          'models': [
            {'name': 'x', 'context_length': 0},
          ],
        }, 'x').tokens,
        isNull,
      );
    });

    test('not published by what is not such a listing', () {
      for (final body in [
        '<html>Not Found</html>',
        const {'error': 'not found'},
        null,
      ]) {
        expect(readRunningModels(body, 'x'), (published: false, tokens: null));
      }
    });
  });
}
