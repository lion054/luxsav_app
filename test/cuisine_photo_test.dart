import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/models/cuisine_photo.dart';

void main() {
  test('cuisines map to the right dish', () {
    expect(CuisinePhoto.of('Italian').dish, 'Pizza');
    expect(CuisinePhoto.of('African, Spanish').dish, 'Grilled meat');
    expect(CuisinePhoto.of(null, name: 'Lookout Café').dish, 'Cappuccino');
    expect(CuisinePhoto.of('Steak house').dish, 'Grilled meat');
    expect(CuisinePhoto.of('Japanese').dish, 'Sushi');
    expect(CuisinePhoto.of('Chinese').dish, 'Ramen');
    expect(CuisinePhoto.of(null, name: 'Quiet Place').dish, 'Salad');
  });

  test('addresses are on the image server, at a size it keeps', () {
    final u = CuisinePhoto.of('Italian').url(width: 300);
    expect(
      u,
      startsWith('https://upload.wikimedia.org/wikipedia/commons/thumb/a/a3/'),
    );
    expect(u, endsWith('/500px-Eq_it-na_pizza-margherita_sep2005_sml.jpg'));
  });
}
