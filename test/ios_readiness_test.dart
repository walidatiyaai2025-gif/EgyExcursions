import 'dart:async';

import 'package:egy_excursions/src/app.dart';

import 'package:egy_excursions/src/models/models.dart';
import 'package:egy_excursions/src/ui/animated_splash_screen.dart';
import 'package:egy_excursions/src/ui/account_privacy.dart';
import 'package:egy_excursions/src/ui/reviews_screen.dart';
import 'package:egy_excursions/src/ui/profile_screen.dart';
import 'package:egy_excursions/src/state/app_state.dart';
import 'package:egy_excursions/src/services/api_service.dart';
import 'package:egy_excursions/src/services/biometric_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeApi extends ApiService {
  final pending = Completer<AppConfig>();
  @override
  Future<AppConfig> config() => pending.future;
  @override
  Future<AppUser?> me() async => null;
  @override
  Future<List<Tour>> tours({String search = '', String category = ''}) async =>
      [
        Tour.fromJson({'id': 2, 'name': 'Cairo'}),
      ];
  @override
  Future<List<TourCategory>> categories() async => [];
  @override
  Future<List<TourReview>> reviews({int? tourId, int perPage = 12}) async => [];
  @override
  Future<List<ExperiencePhoto>> experiencePhotos() async => [];
}

void main() {
  for (final size in [const Size(375, 812), const Size(1024, 1366)]) {
    testWidgets('Main navigation and home at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final state = AppState(FakeApi())..loading = false;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(home: RootShell()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Account'), findsWidgets);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.text('Cart'), findsNothing);
      final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(nav.labelTextStyle!.resolve({})!.color, Colors.white);
      expect(
        nav.labelTextStyle!.resolve({WidgetState.selected})!.color,
        const Color(0xFFE7B64D),
      );
    });
  }
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  test('Catalog is usable when settings are slow', () async {
    final api = FakeApi();
    final state = AppState(api);
    await state.bootstrap().timeout(const Duration(seconds: 2));
    expect(state.loading, isFalse);
    expect(state.tours.single.id, 2);
    api.pending.complete(const AppConfig());
    await Future<void>.delayed(Duration.zero);
  });
  test(
    'Move a previous session to secure storage and clear it on sign-out',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', 'mock-token');
      expect(await BiometricService.sessionToken(), 'mock-token');
      expect(prefs.containsKey('auth_token'), isFalse);
      expect(await BiometricService.sessionToken(), 'mock-token');
      await BiometricService.setEnabled(true);
      await BiometricService.saveCredentials('mock', 'test-only');
      await BiometricService.clearSession();
      expect(await BiometricService.isEnabled(), isFalse);
      expect(await BiometricService.sessionToken(), isNull);
      expect(await BiometricService.hasSavedCredentials(), isFalse);
    },
  );
  test('Block persists across launches and can be undone', () async {
    const item = TourReview(author: 'Test', source: 'App');
    await ReviewSafety.toggle(item);
    ReviewSafety.blocked.value = {};
    await ReviewSafety.restore();
    expect(ReviewSafety.blocked.value, contains(ReviewSafety.keyFor(item)));
    await ReviewSafety.toggle(item);
    expect(ReviewSafety.blocked.value, isEmpty);
  });
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 1366),
  ]) {
    testWidgets('Splash and guest account at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final state = AppState(FakeApi())..loading = false;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(
            home: AnimatedSplashScreen(child: ProfileScreen()),
          ),
        ),
      );
      for (var n = 0; n < 42; n++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyLink), findsOneWidget);
    });
  }
  testWidgets('Partner can initiate or cancel deletion without a server call', (
    tester,
  ) async {
    final state = AppState(FakeApi())..user = const AppUser(role: 'egy_guide');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: Scaffold(body: PartnerAccountMenu())),
      ),
    );
    await tester.tap(find.byTooltip('Account settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account and data'));
    await tester.pumpAndSettle();
    expect(find.text('Send request'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(state.user, isNotNull);
  });
}
