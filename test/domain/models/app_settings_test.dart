import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/domain/models/app_settings.dart';
import 'package:specterchat/domain/models/model_info.dart';

void main() {
  group('ApiSettings', () {
    test('has sensible defaults', () {
      const settings = ApiSettings();
      expect(settings.baseUrl, 'http://localhost:11434/v1');
      expect(settings.apiKey, '');
      expect(settings.selectedModel, '');
    });

    test('roundtrips through JSON', () {
      const settings = ApiSettings(
        baseUrl: 'http://example.com/v1',
        apiKey: 'sk-test',
        selectedModel: 'gpt-4',
        // What the user says of each model their server does not describe.
        modelTraits: {
          'gpt-oss:20b': ModelTraits(vision: false),
          'qwen3.8:27b': ModelTraits(vision: true, tools: true),
        },
      );
      final json =
          jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>;
      expect(ApiSettings.fromJson(json), settings);
    });

    test('copyWith works', () {
      const settings = ApiSettings();
      final updated = settings.copyWith(apiKey: 'sk-new');
      expect(updated.apiKey, 'sk-new');
      expect(updated.baseUrl, settings.baseUrl);
    });
  });

  group('GenerationSettings', () {
    test(
      'defaults to what Muse Glimmer 1.5 and Qwen 4 recommend for reasoning',
      () {
        const settings = GenerationSettings();
        expect(settings.temperature, 1.0);
        expect(settings.topP, 0.95);
        expect(settings.maxTokens, 4096);
        expect(settings.frequencyPenalty, 0.0);
        expect(settings.presencePenalty, 0.0);
      },
    );

    test('top-k, min-p and a repeat penalty saved earlier are ignored', () {
      expect(
        GenerationSettings.fromJson(const {
          'temperature': 0.5,
          'topK': 40,
          'minP': 0.1,
          'repeatPenalty': 1.1,
        }),
        const GenerationSettings(temperature: 0.5),
      );
    });

    test('roundtrips through JSON', () {
      const settings = GenerationSettings(temperature: 0.5, maxTokens: 2048);
      final json = settings.toJson();
      final restored = GenerationSettings.fromJson(json);
      expect(restored, settings);
    });

    test('reasoning is left to the model unless set', () {
      expect(const GenerationSettings().reasoningEffort, isNull);
      // Settings saved before the field existed.
      expect(
        GenerationSettings.fromJson(const {'temperature': 0.5}).reasoningEffort,
        isNull,
      );
    });

    test('a reasoning effort roundtrips under its API name', () {
      for (final effort in ReasoningEffort.values) {
        final json = GenerationSettings(reasoningEffort: effort).toJson();
        expect(json['reasoningEffort'], effort.name);
        expect(GenerationSettings.fromJson(json).reasoningEffort, effort);
      }
    });

    test('an effort a later build stored reads as the model default', () {
      expect(
        GenerationSettings.fromJson(const {
          'temperature': 0.5,
          'reasoningEffort': 'ultra',
        }),
        const GenerationSettings(temperature: 0.5),
      );
    });
  });

  group('McpServerConfig', () {
    test('has correct defaults', () {
      const config = McpServerConfig(
        id: 'srv-1',
        name: 'Test',
        url: 'http://localhost:3000',
      );
      expect(config.enabled, true);
      expect(config.headers, isEmpty);
    });

    test('roundtrips through JSON', () {
      const config = McpServerConfig(
        id: 'srv-1',
        name: 'Test',
        url: 'http://localhost:3000',
        headers: {'Authorization': 'Bearer x'},
        enabled: false,
      );
      final json =
          jsonDecode(jsonEncode(config.toJson())) as Map<String, dynamic>;
      expect(McpServerConfig.fromJson(json), config);
    });

    test('ignores runtime fields persisted by older versions', () {
      final restored = McpServerConfig.fromJson({
        'id': 'srv-1',
        'name': 'Old',
        'url': 'http://localhost:3000',
        'connected': true,
        'tools': [
          {
            'name': 'search',
            'description': '',
            'inputSchema': <String, Object?>{},
          },
        ],
        'instructions': 'x',
      });
      expect(restored.id, 'srv-1');
      expect(restored.enabled, isTrue);
    });
  });

  group('McpToolInfo', () {
    test('enabled defaults to true', () {
      const tool = McpToolInfo(
        name: 'test',
        description: 'desc',
        inputSchema: {},
      );
      expect(tool.enabled, true);
    });

    test('roundtrips through JSON', () {
      const tool = McpToolInfo(
        name: 'search',
        description: 'Search tool',
        inputSchema: {
          'type': 'object',
          'properties': {
            'q': {'type': 'string'},
          },
        },
        enabled: false,
      );
      final json = tool.toJson();
      final restored = McpToolInfo.fromJson(json);
      expect(restored, tool);
    });
  });

  group('AppSettings', () {
    test('has sensible defaults', () {
      const settings = AppSettings();
      expect(settings.api, const ApiSettings());
      expect(settings.generation, const GenerationSettings());
      expect(settings.defaultSystemPrompt, '');
      expect(settings.mcpServers, isEmpty);
    });

    test('roundtrips through JSON', () {
      const settings = AppSettings(
        api: ApiSettings(apiKey: 'sk-test'),
        defaultSystemPrompt: 'You are helpful',
        mcpServers: [
          McpServerConfig(
            id: 'srv-1',
            name: 'Test',
            url: 'http://localhost:3000',
          ),
        ],
      );
      final json =
          jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>;
      final restored = AppSettings.fromJson(json);
      expect(restored.api.apiKey, 'sk-test');
      expect(restored.defaultSystemPrompt, 'You are helpful');
      expect(restored.mcpServers.length, 1);
    });

    test('copyWith preserves unmodified fields', () {
      const settings = AppSettings(
        api: ApiSettings(apiKey: 'sk-1'),
        defaultSystemPrompt: 'prompt',
      );
      final updated = settings.copyWith(defaultSystemPrompt: 'new prompt');
      expect(updated.api.apiKey, 'sk-1');
      expect(updated.defaultSystemPrompt, 'new prompt');
    });
  });
}
