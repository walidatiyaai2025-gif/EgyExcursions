import 'package:egy_excursions/src/models/models.dart';
import 'package:egy_excursions/src/services/api_service.dart';
import 'package:egy_excursions/src/services/biometric_service.dart';
import 'package:egy_excursions/src/ui/booking_message.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Missing Keychain entitlement never blocks public tours or leaks credentials', () async {
    SharedPreferences.setMockInitialValues({'session_present': true});
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int attempts = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      attempts++;
      throw PlatformException(
        code: '-34018',
        message: 'A required entitlement is missing.',
      );
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final api = ApiService();
    for (final path in [
      'config',
      'categories',
      'tours',
      'tours/123',
      'reviews',
      'experience-photos',
      'custom-trip/config',
    ]) {
      expect(
        await api.headersFor(path, readOnly: true),
        isNot(contains('Authorization')),
      );
    }
    expect(attempts, 0);
    expect(await api.token, isNull);
    expect(attempts, greaterThan(0));
    await BiometricService.saveSession('temporary-test-token');
    expect(BiometricService.temporarySession, isTrue);
    expect(
      (await api.headersFor('bookings', readOnly: true))['Authorization'],
      'Bearer temporary-test-token',
    );
    expect(await BiometricService.saveCredentials('sample', 'sample'), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(prefs.getBool('session_present'), isNot(true));
    expect(await BiometricService.isEnabled(), isFalse);
    await api.clearLocalSession();
    expect(await api.token, isNull);
  });

  test(
    'WhatsApp preserves itinerary, pickup, special characters and price',
    () {
      final selection = TourSelection(
        tour: Tour.fromJson({'id': 7, 'name': 'Luxor & Aswan', 'price': 35}),
        date: DateTime(2030, 11, 2),
        adults: 2,
        children: 1,
        infants: 1,
        pickup: 'فندق #1 + Nile',
        options: const [TourOption(name: 'Lunch & guide', price: 20)],
      );
      final text = BookingMessage.draft(
        'EX-54',
        BookingMessage.tour(selection, 'USD'),
      );
      for (final term in [
        'EX-54',
        'Luxor & Aswan',
        '2030-11-02',
        'فندق #1 + Nile',
        'Adults: 2',
        'Children: 1',
        'Infants: 1',
        'Lunch & guide',
        'USD',
        'Cash on arrival',
      ]) {
        expect(text, contains(term));
      }
      for (final web in [false, true]) {
        final uri = BookingMessage.url(text, web: web);
        expect(uri.queryParameters['text'], text);
        expect(
          web ? uri.pathSegments.first : uri.queryParameters['phone'],
          '201012508034',
        );
      }
    },
  );
  test(
    'Custom trip shares the actual quote and excludes private contact fields',
    () {
      final text = BookingMessage.custom(
        {
          'date': '2030-06-20',
          'pickup': 'Hotel',
          'customer': {
            'name': 'Traveler',
            'email': 'private@example.invalid',
            'phone': '000000',
          },
          'adults': 3,
          'children': 2,
        },
        {
          'vehicle_name': 'Van',
          'guide_name': 'Ali',
          'guide_language': 'English',
          'destination_name': 'Cairo',
          'schools': ['Museum (15 min)'],
          'visits': ['Giza (2h)'],
          'lines': [
            {'key': 'meal', 'label': 'Lunch', 'amount': 12},
          ],
          'total': 150,
        },
      );
      for (final term in [
        'Van',
        'Ali',
        'English',
        'Giza (2h)',
        'Museum (15 min)',
        'Lunch',
        'USD 150',
        '2030-06-20',
        'Hotel',
        'Traveler',
      ]) {
        expect(text, contains(term));
      }
      expect(text, isNot(contains('@')));
      expect(text, isNot(contains('000000')));
    },
  );
}
