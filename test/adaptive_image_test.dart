import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';

const _sizes = ImageSizes(
  thumb: 'https://x.test/a-w480.webp',
  medium: 'https://x.test/a-w960.webp',
  large: 'https://x.test/a-w1600.webp',
);

String _url(ImageProvider p) {
  final inner = p is ResizeImage ? p.imageProvider : p;
  return (inner as NetworkImage).url;
}

void main() {
  testWidgets('picks a network image for a URL, an asset for a bundled path', (
    tester,
  ) async {
    // Neither path resolves to real bytes in a test environment (no network,
    // no such asset) — that's fine, this only checks which ImageProvider
    // AdaptiveImage picked, not that the bytes loaded.
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            SizedBox(
              width: 200,
              height: 100,
              child: AdaptiveImage('http://127.0.0.1:8000/uploads/hotel.jpg'),
            ),
            AdaptiveImage('assets/images/hotel_1.jpg'),
          ],
        ),
      ),
    );
    tester.takeException(); // the doomed-to-fail asset/network loads above

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images, hasLength(2));
    expect(
      images[0].image,
      isA<ResizeImage>(),
      reason: 'a network photo is decoded at the size it is shown',
    );
    expect(_url(images[0].image), 'http://127.0.0.1:8000/uploads/hotel.jpg');
    expect(images[1].image, isA<AssetImage>());
  });

  group('the size it loads', () {
    test('the smallest copy that is sharp in the space', () {
      // A 160-point card on a 3x phone needs 480 pixels.
      expect(AdaptiveImage.pick('o.jpg', _sizes, 160, 3), _sizes.thumb);
      expect(AdaptiveImage.pick('o.jpg', _sizes, 300, 3), _sizes.medium);
      // A full-width hero.
      expect(AdaptiveImage.pick('o.jpg', _sizes, 390, 3), _sizes.large);
      // No copies: the original.
      expect(AdaptiveImage.pick('o.jpg', null, 390, 3), 'o.jpg');
    });

    testWidgets('a card loads the thumb, decoded small', (tester) async {
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SizedBox(
              width: 160,
              height: 120,
              child: AdaptiveImage(
                'https://x.test/a.jpg',
                sizes: _sizes,
                colour: 0xC81E1E,
              ),
            ),
          ),
        ),
      );
      tester.takeException();
      final image = tester.widget<Image>(find.byType(Image));
      expect(_url(image.image), _sizes.thumb);
      expect((image.image as ResizeImage).width, 480);
    });
  });

  group('portal fields', () {
    test('sizes and colour are read, and anything else is null', () {
      expect(
        ImageSizes.fromJson({
          'thumb': 't',
          'medium': 'm',
          'large': 'l',
        })?.medium,
        'm',
      );
      expect(ImageSizes.fromJson(null), isNull);
      expect(ImageSizes.fromJson({'thumb': 't'}), isNull);
      expect(ImageSizes.parseHex('#c81e1e'), 0xC81E1E);
      expect(ImageSizes.parseHex('red'), isNull);
      expect(ImageSizes.hex(0x00ab01), '#00ab01');
    });
  });
}
