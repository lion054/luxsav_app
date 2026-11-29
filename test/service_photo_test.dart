import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/widgets/adaptive_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Catalogue.load();
    await Get.putAsync<Loc>(() => Loc().init(), permanent: true);
  });

  ServiceItem withoutPhoto() {
    final s = Catalogue.services(
      category: ServiceCategory.activity,
    ).firstWhere((s) => s.destination.image != null);
    return ServiceItem.fromJson(s.toJson()..remove('image'));
  }

  Future<void> pump(WidgetTester tester, Widget w) async {
    await tester.pumpWidget(MaterialApp(home: Center(child: w)));
    tester.takeException(); // bundled sample photos have no bytes in tests
  }

  testWidgets(
    'a listing without a photo shows its destination, labelled as such',
    (tester) async {
      final item = withoutPhoto();
      await pump(tester, ServicePhoto.of(item, width: 300, height: 200));
      final shown = tester.widget<AdaptiveImage>(
        find.byType(AdaptiveImage).first,
      );
      expect(shown.path, item.destination.image);
      expect(
        find.text('${Loc.alized.cat_activities} · ${item.destination.name}'),
        findsOneWidget,
      );
      expect(find.byType(DesignedTile), findsNothing);
    },
  );

  testWidgets('a small thumbnail has no room for the label', (tester) async {
    final item = withoutPhoto();
    await pump(tester, ServicePhoto.of(item, width: 56, height: 56));
    expect(find.textContaining(item.destination.name), findsNothing);
  });

  testWidgets('a listing with a photo shows it, with its sizes', (
    tester,
  ) async {
    final base = withoutPhoto();
    final item = ServiceItem.fromJson({
      ...base.toJson(),
      'image': 'https://x.test/a.jpg',
      'image_sizes': {
        'thumb': 'https://x.test/a-w480.webp',
        'medium': 'https://x.test/a-w960.webp',
        'large': 'https://x.test/a-w1600.webp',
      },
      'image_colour': '#336699',
    });
    await pump(tester, ServicePhoto.of(item, width: 300, height: 200));
    final shown = tester.widget<AdaptiveImage>(
      find.byType(AdaptiveImage).first,
    );
    expect(shown.path, 'https://x.test/a.jpg');
    expect(shown.sizes?.large, 'https://x.test/a-w1600.webp');
    expect(shown.colour, 0x336699);
  });
}
