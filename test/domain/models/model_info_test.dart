import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/domain/models/model_info.dart';

void main() {
  group('EffectiveTraits', () {
    test('nobody says anything: everything is offered', () {
      const traits = EffectiveTraits();
      expect(traits.vision, isTrue);
      expect(traits.tools, isTrue);
    });

    test('the user says what the server does not', () {
      const traits = EffectiveTraits(
        declared: ModelTraits(vision: false, tools: false),
      );
      expect(traits.vision, isFalse);
      expect(traits.tools, isFalse);
    });

    test('what the server says wins, field by field', () {
      const traits = EffectiveTraits(
        reported: ModelTraits(vision: true),
        declared: ModelTraits(vision: false, tools: false),
      );
      expect(traits.vision, isTrue);
      expect(traits.tools, isFalse);
    });
  });
}
