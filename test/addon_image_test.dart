import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';

void main() {
  test(
    'an add-on carries its description and picture, and keeps them when saved',
    () {
      final a = ServiceAddon.listFrom([
        {
          'key': 2,
          'name': 'Dinner · Zambezi Breeze',
          'price': 28,
          'per_person': true,
          'choose_one': true,
          'desc': ' Three courses on the river. ',
          'image': 'https://portal.example/uploads/boat.jpg',
          'image_sizes': {
            'thumb': 't.webp',
            'medium': 'm.webp',
            'large': 'l.webp',
          },
        },
        {'key': 3, 'name': 'Plain', 'price': 0, 'image': ''},
      ]);
      expect(a.first.desc, 'Three courses on the river.');
      expect(a.first.image, 'https://portal.example/uploads/boat.jpg');
      expect(a.first.imageSizes?.thumb, 't.webp');
      expect(a.last.desc, '');
      expect(a.last.image, isNull, reason: 'an empty address is no picture');
      final again = ServiceAddon.listFrom([a.first.toJson()]).single;
      expect(again.desc, a.first.desc);
      expect(again.imageSizes?.large, 'l.webp');
    },
  );
}
