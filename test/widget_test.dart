import 'package:flutter_test/flutter_test.dart';
import 'package:egy_excursions/src/models/models.dart';

void main() {
  test('Tour parses WordPress payload and chooses adult price', () {
    final tour = Tour.fromJson({
      'id': 9,
      'name': 'Luxor',
      'price': 80,
      'adult_price': 95,
    });
    expect(tour.id, 9);
    expect(tour.displayPrice, 95);
  });
  test('Config parses live payment gateways', () {
    final config = AppConfig.fromJson({
      'payment_gateways': [
        {'id': 'stripe', 'title': 'Card'},
      ],
    });
    expect(config.paymentGateways.first.id, 'stripe');
  });
}
