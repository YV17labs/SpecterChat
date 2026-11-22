import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:specterchat/application/images/drawing_session.dart';
import 'package:specterchat/application/images/pending_image.dart';
import 'package:specterchat/domain/models/annotation.dart';
import 'package:specterchat/domain/services/i_image_io.dart';
import 'package:specterchat/presentation/providers/composer_provider.dart';
import 'package:specterchat/presentation/providers/image_providers.dart';
import 'package:specterchat/presentation/providers/model_catalog_provider.dart';

import '../../support/fakes.dart';

/// A file holding [bytes], counting how often it is read.
class _File {
  final Uint8List bytes;
  int reads = 0;
  _File(this.bytes);

  ImageFileSource named(String name) => (
    name: name,
    read: () async {
      reads++;
      return bytes;
    },
  );
}

ImageFileSource _png(String name, [int seed = 0]) =>
    FakeImageIo.pickedFile(name, fakePngBytes(seed));

void main() {
  late ProviderContainer container;
  late bool acceptsImages;
  const id = 'conv';

  setUp(() {
    acceptsImages = true;
    container = ProviderContainer(
      overrides: [
        imageNormalizerProvider.overrideWithValue(
          const PassThroughImageNormalizer(),
        ),
        acceptsImagesProvider.overrideWith((_) => acceptsImages),
      ],
    );
    addTearDown(container.dispose);
  });

  ComposerNotifier notifier() => container.read(composerProvider(id).notifier);
  List<PendingImage> images() => container.read(composerProvider(id));

  test('attach validates, queues and reports the new id', () async {
    final sub = container.listen(composerProvider(id), (_, _) {});
    addTearDown(sub.close);
    final result = await notifier().attach(_png('a.png'));
    expect(result, isA<Attached>());
    final image = images().single;
    expect(image.id, (result as Attached).id);
    expect(image.name, 'a.png');
    expect(image.image.mimeType, 'image/png');
    expect(image.isAnnotated, isFalse);
  });

  test('a model that takes no picture is refused one, unread', () async {
    acceptsImages = false;
    final sub = container.listen(composerProvider(id), (_, _) {});
    addTearDown(sub.close);
    final file = _File(fakePngBytes());
    expect(await notifier().attach(file.named('a.png')), isA<ImagesNotRead>());
    expect(file.reads, 0);
    expect(images(), isEmpty);
  });

  test('a draft whose images the model cannot take stays a draft', () async {
    final sub = container.listen(composerProvider(id), (_, _) {});
    addTearDown(sub.close);
    await notifier().attach(_png('a.png'));
    acceptsImages = false;
    container.invalidate(acceptsImagesProvider);
    expect(notifier().take(), isNull);
    expect(images(), hasLength(1));
  });

  test('attach refuses unsupported bytes', () async {
    final sub = container.listen(composerProvider(id), (_, _) {});
    addTearDown(sub.close);
    final result = await notifier().attach(
      FakeImageIo.pickedFile('x.bin', Uint8List.fromList([1, 2, 3])),
    );
    expect(result, isA<UnsupportedImage>());
    expect(images(), isEmpty);
  });

  test('attach refuses once the message is full', () async {
    final sub = container.listen(composerProvider(id), (_, _) {});
    addTearDown(sub.close);
    for (var i = 0; i < kMaxPendingImages; i++) {
      expect(await notifier().attach(_png('$i', i)), isA<Attached>());
    }
    expect(notifier().freeSlots, 0);
    final file = _File(fakePngBytes(99));
    expect(
      await notifier().attach(file.named('one too many')),
      isA<NoRoomForImage>(),
    );
    expect(file.reads, 0);
    expect(images(), hasLength(kMaxPendingImages));
  });

  test('remove, applyAnnotation, take and restore', () async {
    final sub = container.listen(composerProvider(id), (_, _) {});
    addTearDown(sub.close);
    final a = (await notifier().attach(_png('a', 1)) as Attached).id;
    final b = (await notifier().attach(_png('b', 2)) as Attached).id;

    const annotation = Annotation(
      shapes: [
        AnnotationShape.mask(points: [NPoint(0.5, 0.5)]),
      ],
    );
    notifier().applyAnnotation(
      a,
      const AnnotationResult(
        annotation: annotation,
        includeMask: true,
        keepOriginal: true,
      ),
    );
    expect(images().first.annotation?.annotation, annotation);
    expect(images().first.outgoingCount, 3);
    expect(notifier().freeSlots, kMaxPendingImages - 4);
    // The editor of `a` may re-use the two slots its extras take.
    expect(notifier().freeSlotsFor(a), kMaxPendingImages - 2);
    expect(notifier().freeSlotsFor(b), kMaxPendingImages - 4);
    expect(notifier().freeSlotsFor('missing'), kMaxPendingImages - 4);

    // An empty annotation clears everything back to plain.
    notifier().applyAnnotation(
      a,
      const AnnotationResult(
        annotation: Annotation.empty,
        includeMask: false,
        keepOriginal: false,
      ),
    );
    expect(images().first.isAnnotated, isFalse);
    expect(images().first.annotation, isNull);

    notifier().remove(b);
    expect(images().map((i) => i.id), [a]);

    final taken = notifier().take()!;
    expect(taken.map((i) => i.id), [a]);
    expect(images(), isEmpty);

    notifier().restore(taken);
    expect(images().map((i) => i.id), [a]);
  });

  test('drafts are per conversation', () async {
    final sub1 = container.listen(composerProvider('one'), (_, _) {});
    final sub2 = container.listen(composerProvider('two'), (_, _) {});
    addTearDown(sub1.close);
    addTearDown(sub2.close);
    await container.read(composerProvider('one').notifier).attach(_png('a'));
    expect(container.read(composerProvider('one')), hasLength(1));
    expect(container.read(composerProvider('two')), isEmpty);
  });
}
