import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'biometric_service.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int status;
  const ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class ApiService {
  static const baseUrl = 'https://egyexcursions.com/';
  static const apiPath = 'wp-json/egy-app/v1';

  Future<String?> get token async => BiometricService.sessionToken();
  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$apiPath/$path').replace(queryParameters: query);
  Future<Map<String, String>> headersFor(
    String path, {
    bool readOnly = false,
  }) async {
    const publicPaths = {
      'config',
      'categories',
      'reviews',
      'experience-photos',
      'guide/options',
      'vehicle/options',
      'custom-trip/config',
    };
    final publicRequest = readOnly
        ? (publicPaths.contains(path) ||
              path == 'tours' ||
              RegExp(r'^tours/[0-9]+$').hasMatch(path))
        : {
            'auth/login',
            'auth/register',
            'auth/forgot-password',
            'custom-trip/quote',
          }.contains(path);
    final auth = publicRequest ? null : await token;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (auth != null) 'Authorization': 'Bearer $auth',
    };
  }

  dynamic _decode(http.Response response) {
    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } on FormatException {
        final looksLikeHtml =
            response.body.contains('<html') ||
            response.body.contains('<p>') ||
            response.body.contains('critical error');
        throw ApiException(
          looksLikeHtml
              ? 'The website could not complete this request. Please try again or contact administration.'
              : 'The server returned an invalid response.',
          response.statusCode,
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map
          ? '${body['message'] ?? 'Request failed'}'
          : 'Request failed';
      throw ApiException(message, response.statusCode);
    }
    return body;
  }

  Future<dynamic> get(String path, [Map<String, String>? query]) async =>
      _decode(
        await http
            .get(
              _uri(path, query),
              headers: await headersFor(path, readOnly: true),
            )
            .timeout(const Duration(seconds: 25)),
      );
  Future<dynamic> post(String path, Map<String, dynamic> data) async => _decode(
    await http
        .post(
          _uri(path),
          headers: await headersFor(path),
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 30)),
  );
  Future<dynamic> multipart(
    String path,
    Map<String, String> fields,
    Map<String, List<String>> files,
  ) async {
    final request = http.MultipartRequest('POST', _uri(path));
    final auth = await token;
    if (auth != null) request.headers['Authorization'] = 'Bearer $auth';
    request.headers['Accept'] = 'application/json';
    request.fields.addAll(fields);
    for (final entry in files.entries) {
      for (final path in entry.value) {
        request.files.add(await http.MultipartFile.fromPath(entry.key, path));
      }
    }
    final streamed = await request.send().timeout(const Duration(minutes: 2));
    return _decode(await http.Response.fromStream(streamed));
  }

  Future<AppConfig> config() async =>
      AppConfig.fromJson(Map<String, dynamic>.from(await get('config')));
  Future<List<TourCategory>> categories() async =>
      (await get('categories') as List)
          .map((e) => TourCategory.fromJson(Map<String, dynamic>.from(e)))
          .toList();
  Future<List<Tour>> tours({String search = '', String category = ''}) async =>
      (await get('tours', {
            'per_page': '40',
            if (search.isNotEmpty) 'search': search,
            if (category.isNotEmpty) 'category': category,
          }) as List)
          .map((e) => Tour.fromJson(Map<String, dynamic>.from(e)))
          .toList();
  Future<Tour> tour(int id) async =>
      Tour.fromJson(Map<String, dynamic>.from(await get('tours/$id')));
  Future<AppUser> login(String login, String password) async {
    final data = Map<String, dynamic>.from(
      await post('auth/login', {'login': login, 'password': password}),
    );
    final access = data['token'];
    if (access is! String || access.isEmpty || data['user'] is! Map) {
      throw const ApiException('Incomplete sign-in response.');
    }
    await BiometricService.saveSession(access);
    return _resolvePartnerRole(
      AppUser.fromJson(Map<String, dynamic>.from(data['user'])),
    );
  }

  Future<AppUser> register(Map<String, dynamic> request) async {
    final data = Map<String, dynamic>.from(
      await post('auth/register', request),
    );
    final access = data['token'];
    if (access is! String || access.isEmpty || data['user'] is! Map) {
      throw const ApiException('Incomplete sign-in response.');
    }
    await BiometricService.saveSession(access);
    return AppUser.fromJson(Map<String, dynamic>.from(data['user']));
  }

  Future<String> forgotPassword(String email) async =>
      '${(await post('auth/forgot-password', {'email': email}))['message']}';
  Future<AppUser?> me() async {
    if (await token == null) return null;
    try {
      return await _resolvePartnerRole(
        AppUser.fromJson(Map<String, dynamic>.from(await get('me'))),
      );
    } catch (_) {
      return null;
    }
  }

  Future<AppUser> _resolvePartnerRole(AppUser user) async {
    // A migrated WordPress account can temporarily contain both partner roles.
    // Prefer the vehicle profile when it is accessible so an owner is never
    // routed back to the guide dashboard because of a stale guide role.
    if (user.role == 'egy_vehicle_owner' || user.role == 'vehicle_owner') {
      return user;
    }
    if (user.role == 'egy_guide' || user.role == 'guide') {
      try {
        await get('vehicle/profile');
        return AppUser(
          id: user.id,
          name: user.name,
          email: user.email,
          phone: user.phone,
          role: 'egy_vehicle_owner',
          company: user.company,
        );
      } catch (_) {}
      return user;
    }
    try {
      final partner = Map<String, dynamic>.from(
        await get('account/partner-role'),
      );
      final role = '${partner['role'] ?? ''}';
      if (role == 'egy_guide' || role == 'egy_vehicle_owner') {
        return AppUser(
          id: user.id,
          name: user.name,
          email: user.email,
          phone: user.phone,
          role: role,
          company: user.company,
        );
      }
    } catch (_) {}
    try {
      await get('guide/profile');
      return AppUser(
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        role: 'egy_guide',
        company: user.company,
      );
    } catch (_) {}
    try {
      await get('vehicle/profile');
      return AppUser(
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        role: 'egy_vehicle_owner',
        company: user.company,
      );
    } catch (_) {}
    return user;
  }

  Future<List<Booking>> bookings() async => (await get('bookings') as List)
      .map((e) => Booking.fromJson(Map<String, dynamic>.from(e)))
      .toList();
  Future<List<TourReview>> reviews({int? tourId, int perPage = 12}) async {
    try {
      return (await get('reviews', {
            'per_page': '$perPage',
            if (tourId != null) 'tour_id': '$tourId',
          }) as List)
          .map((e) => TourReview.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<TourReview> submitReview({
    required int tourId,
    required int rating,
    required String comment,
  }) async => TourReview.fromJson(
    Map<String, dynamic>.from(
      await post('reviews', {
        'tour_id': tourId,
        'rating': rating,
        'comment': comment,
      }),
    ),
  );
  Future<List<ExperiencePhoto>> experiencePhotos() async {
    try {
      return (await get('experience-photos') as List)
          .map((e) => ExperiencePhoto.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<CheckoutSession> _cashBooking(
    String path,
    Map<String, dynamic> request,
  ) async {
    final raw = await post(path, {
      ...request,
      'payment_method': 'cod',
      'return_to_app': false,
    });
    const check =
        'Booking could not be verified. Check your bookings or contact support before trying again.';
    if (raw is! Map || raw['success'] == false) throw const ApiException(check);
    final body = Map<String, dynamic>.from(raw);
    final method = body['payment_method']?.toString().trim().toLowerCase();
    if (method != null && method != 'cod') throw const ApiException(check);
    final session = CheckoutSession.fromJson(body);
    final status = session.status.toLowerCase().replaceFirst(
      RegExp('^wc-'),
      '',
    );
    if ((session.bookingId <= 0 &&
            (session.bookingNumber.trim().isEmpty ||
                ['0', 'null'].contains(session.bookingNumber.trim()))) ||
        !const {
          'pending',
          'processing',
          'on-hold',
          'confirmed',
          'completed',
          'pending-payment',
          'pending_payment',
          'pending_confirmation',
          'booked',
          'unpaid',
        }.contains(status)) {
      throw const ApiException(check);
    }
    return CheckoutSession(
      bookingId: session.bookingId,
      bookingNumber: session.bookingNumber.trim().isEmpty
          ? session.bookingId.toString()
          : session.bookingNumber,
      status: status,
    );
  }

  Future<CheckoutSession> createBooking(Map<String, dynamic> request) =>
      _cashBooking('bookings', request);
  Future<Map<String, dynamic>> customTripConfig() async =>
      Map<String, dynamic>.from(await get('custom-trip/config'));
  Future<Map<String, dynamic>> guideOptions() async =>
      Map<String, dynamic>.from(await get('guide/options'));
  Future<String> registerGuide(
    Map<String, String> fields,
    Map<String, List<String>> files,
  ) async => '${(await multipart('guide/register', fields, files))['message']}';
  Future<Map<String, dynamic>> guideProfile() async =>
      Map<String, dynamic>.from(await get('guide/profile'));
  Future<Map<String, dynamic>> saveGuideProfile(
    Map<String, String> fields,
    Map<String, List<String>> files,
  ) async => Map<String, dynamic>.from(
    await multipart('guide/profile', fields, files),
  );
  Future<List<String>> saveGuideAvailability(List<String> dates) async =>
      List<String>.from(
        (await post('guide/availability', {
                  'unavailable_dates': dates,
                }))['unavailable_dates']
                as List? ??
            const [],
      );
  Future<String> changeGuidePassword(
    String current,
    String password,
    String confirm,
  ) async =>
      '${(await post('guide/password', {'current_password': current, 'new_password': password, 'confirm_password': confirm}))['message']}';
  Future<Map<String, dynamic>> vehicleOptions() async =>
      Map<String, dynamic>.from(await get('vehicle/options'));
  Future<String> registerVehiclePartner(
    Map<String, String> fields,
    String identityPath,
  ) async =>
      '${(await multipart('vehicle/register', fields, {
        'identity_document': [identityPath],
      }))['message']}';
  Future<Map<String, dynamic>> vehiclePartnerProfile() async =>
      Map<String, dynamic>.from(await get('vehicle/profile'));
  Future<Map<String, dynamic>> saveVehicle(
    Map<String, String> fields,
    List<String> photos,
  ) async {
    // This host strips uploaded files from REST multipart requests. Send the
    // already-optimized images as base64 form data so WordPress receives them
    // without relying on PHP's $_FILES handling.
    final encoded = <Map<String, String>>[];
    for (var i = 0; i < photos.length; i++) {
      final file = File(photos[i]);
      final bytes = await file.readAsBytes();
      encoded.add({
        'name': 'vehicle_${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
        'data': base64Encode(bytes),
      });
    }
    final payload = Map<String, String>.from(fields);
    if (encoded.isNotEmpty) {
      payload['vehicle_photos_base64'] = jsonEncode(encoded);
    }
    return Map<String, dynamic>.from(
      await multipart('vehicle/save', payload, <String, List<String>>{}),
    );
  }

  Future<List<String>> saveVehicleAvailability(
    String id,
    List<String> dates,
  ) async => List<String>.from(
    (await post('vehicle/availability', {
              'id': id,
              'unavailable_dates': dates,
            }))['unavailable_dates']
            as List? ??
        const [],
  );
  Future<String> deleteVehicle(String id) async =>
      '${(await post('vehicle/delete', {'id': id}))['message']}';
  Future<String> changeVehiclePassword(
    String current,
    String password,
    String confirm,
  ) async =>
      '${(await post('vehicle/password', {'current_password': current, 'new_password': password, 'confirm_password': confirm}))['message']}';
  Future<String> requestAccountDeletion(String reason) async =>
      '${(await post('account/delete-request', {'reason': reason}))['message']}';
  Future<Map<String, dynamic>> customTripQuote(
    Map<String, dynamic> request,
  ) async =>
      Map<String, dynamic>.from(await post('custom-trip/quote', request));
  Future<CheckoutSession> customTripCheckout(Map<String, dynamic> request) {
    if (request['accepted_refund_policy'] != true) {
      throw const ApiException('Please accept the refund policy.');
    }
    return _cashBooking('custom-trip/checkout', request);
  }

  Future<CheckoutSession> bookTour(
    TourSelection selection, {
    required bool acceptedPolicy,
  }) {
    if (!acceptedPolicy) {
      throw const ApiException('Please accept the refund policy.');
    }
    return _cashBooking('checkout', {
      'items': [selection.toJson()],
      'accepted_refund_policy': true,
    });
  }

  Future<String> requestRefund(int bookingId, String reason) async =>
      '${(await post('bookings/$bookingId/refund', {'reason': reason}))['message'] ?? 'Refund request sent'}';
  Future<void> logout() async {
    try {
      await post('auth/logout', {}).timeout(const Duration(seconds: 5));
    } catch (_) {}
    await clearLocalSession();
  }

  Future<void> clearLocalSession() => BiometricService.clearSession();
}
