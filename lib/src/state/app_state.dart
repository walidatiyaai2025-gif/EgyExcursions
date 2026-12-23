import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../services/biometric_service.dart';

class AppState extends ChangeNotifier {
  final ApiService api;
  AppState(this.api);
  AppConfig config = const AppConfig();
  AppUser? user;
  List<TourCategory> categories = [];
  List<Tour> tours = [];
  List<Tour> homeTours = [];
  List<TourReview> reviews = [];
  List<ExperiencePhoto> experiencePhotos = [];

  final Set<int> favorites = {};
  bool loading = true;
  bool catalogLoading = false;
  String? error;

  void setRegisteredUser(AppUser value) {
    user = value;
    notifyListeners();
  }

  int _authGeneration = 0;
  Future<void> bootstrap() async {
    loading = true;
    error = null;
    notifyListeners();
    final generation = _authGeneration;
    try {
      if (!await BiometricService.rememberMe()) {
        await api.clearLocalSession();
      }
      final catalog = refreshCatalog(notify: false);
      final account = api
          .me()
          .timeout(const Duration(seconds: 10), onTimeout: () => null)
          .then((value) {
            if (generation == _authGeneration) user = value;
          }, onError: (_) {});
      _secondaryContent();
      await Future.wait([catalog, account]);
    } catch (_) {
      error = 'Unable to load journeys. Check your connection and retry.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _secondaryContent() async {
    Future<void> load<T>(Future<T> operation, void Function(T) apply) async {
      try {
        final data = await operation;
        apply(data);
        notifyListeners();
      } catch (_) {}
    }

    await Future.wait([
      load(api.config(), (v) => config = v),
      load(api.categories(), (v) => categories = v),
      load(api.reviews(perPage: 8), (v) => reviews = v),
      load(api.experiencePhotos(), (v) => experiencePhotos = v),
    ]);
  }

  Future<void> refreshCatalog({bool notify = true}) async {
    catalogLoading = true;
    if (notify) notifyListeners();
    try {
      final loaded = await api.tours().timeout(const Duration(seconds: 12));
      tours = loaded;
      homeTours = List<Tour>.from(loaded);
      error = loaded.isEmpty ? 'No journeys are currently available.' : null;
    } catch (e) {
      error = 'Unable to load journeys. Check your connection and try again.';
    }
    catalogLoading = false;
    if (notify) notifyListeners();
  }

  Future<void> search({String search = '', String category = ''}) async {
    loading = true;
    notifyListeners();
    try {
      tours = await api.tours(search: search, category: category);
      error = null;
    } catch (e) {
      error = 'Unable to load journeys. Check your connection and try again.';
    }
    loading = false;
    notifyListeners();
  }

  void toggleFavorite(int id) {
    favorites.contains(id) ? favorites.remove(id) : favorites.add(id);
    notifyListeners();
  }

  Future<void> refreshReviews([int? tourId]) async {
    reviews = await api.reviews(
      tourId: tourId,
      perPage: tourId == null ? 8 : 30,
    );
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    _authGeneration++;
    user = await api.login(email, password);
    notifyListeners();
  }

  Future<void> signOut() async {
    _authGeneration++;
    await api.logout();

    favorites.clear();
    user = null;
    notifyListeners();
  }
}
