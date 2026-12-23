import 'package:egy_excursions/src/models/models.dart';
import 'package:egy_excursions/src/services/api_service.dart';
import 'package:egy_excursions/src/state/app_state.dart';
import 'package:egy_excursions/src/ui/booking_review_screen.dart';
import 'package:egy_excursions/src/ui/custom_trip_screen.dart';
import 'package:egy_excursions/src/ui/reviews_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BookingApi extends ApiService {
  String? path;
  Map<String, dynamic>? sent;
  Map<String, dynamic> reply = {
    'order_id': 97,
    'order_number': 'EX97',
    'status': 'pending',
    'payment_url': 'https://example.invalid/checkout',
  };
  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    this.path = path;
    sent = data;
    return reply;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final custom in [false, true]) {
    testWidgets('Cash booking without redirect, custom=$custom', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = BookingApi();
      final state = AppState(api)..user = const AppUser(id: 44);
      final selection = TourSelection(
        tour: Tour.fromJson({'id': 4, 'price': 70}),
        date: DateTime(2030, 3, 2),
        pickup: 'hotel',
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            home: custom
                ? const CustomTripReviewScreen(
                    request: {
                      'adults': 2,
                      'children': 0,
                      'payment_method': 'card',
                    },
                    quote: {'destination_name': 'Luxor', 'total': 70},
                  )
                : BookingReviewScreen(selection: selection),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cash on arrival'), findsOneWidget);
      final submit = find.textContaining('Pay cash on arrival');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(api.sent, isNull);
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(api.path, custom ? 'custom-trip/checkout' : 'checkout');
      expect(api.sent!['payment_method'], 'cod');
      expect(api.sent!['accepted_refund_policy'], isTrue);
      expect(api.sent!.containsKey('paid'), isFalse);
      expect(find.text('Booking #EX97'), findsOneWidget);
      expect(find.text('Share booking on WhatsApp'), findsOneWidget);
      expect(find.text('Cart'), findsNothing);
      final receipt = tester.widget<CashBookingResult>(
        find.byType(CashBookingResult),
      );
      expect(receipt.details, contains(custom ? 'Luxor' : 'hotel'));
      if (!custom) {
        expect(api.sent!['items'], hasLength(1));
      }
    });
  }
  test('Unverified responses cannot become cash receipts', () async {
    final api = BookingApi();
    for (final reply in <Map<String, dynamic>>[
      {},
      {'order_id': 7, 'status': 'failed'},
      {'booking_id': 1, 'payment_method': 'paypal'},
      {'order_id': 3, 'success': false},
    ]) {
      api.reply = reply;
      await expectLater(
        api.customTripCheckout({'accepted_refund_policy': true}),
        throwsA(isA<ApiException>()),
      );
    }
  });
  testWidgets('Long Tripadvisor review fits a narrow carousel card', (
    tester,
  ) async {
    const review = TourReview(
      author: 'Carlos A',
      source: 'Tripadvisor',
      date: '2026-11-04',
      rating: 5,
      comment: 'A carefully organized private journey with professional drivers, knowledgeable guides and excellent flexibility throughout the day. We especially appreciated their help along the way.',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 285,
              height: 240,
              child: SingleChildScrollView(
                child: ReviewCard(review: review, compact: true),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Posted on Tripadvisor'), findsOneWidget);
    expect(find.text(review.date), findsOneWidget);
    expect(tester.widget<Text>(find.text(review.comment)).maxLines, 3);
  });
}
