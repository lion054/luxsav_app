import 'package:flutter_test/flutter_test.dart';
import 'package:luxsav_companion/data/catalogue.dart';

void main() {
  const cars = [
    Vehicle('Hatchback', 0, 5),
    Vehicle('Mid SUV', 55, 5),
    Vehicle('SUV', 185, 7),
    Vehicle('Minibus', 285, 15),
  ];

  test('a party is offered only the cars that seat it', () {
    final six = vehiclesFor(cars, 6, (v) => v.capacity);
    expect(six.map((v) => v.name), ['SUV', 'Minibus']);
    expect(vehiclesFor(cars, 2, (v) => v.capacity), cars);
  });

  test('when nothing seats the party, every car is still shown', () {
    expect(vehiclesFor(cars, 30, (v) => v.capacity), cars);
  });

  test('two types of the same name are told apart by their seats', () {
    const a = Vehicle('SUV', 55, 5), b = Vehicle('SUV', 185, 7);
    expect(a.key, isNot(b.key));
    expect(a.fits(6), isFalse);
    expect(b.fits(6), isTrue);
  });
}
