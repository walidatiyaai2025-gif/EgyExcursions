import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/models.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'ui/home_screen.dart';
import 'ui/profile_screen.dart';
import 'ui/tour_detail_screen.dart';

import 'ui/about_contact_screen.dart';
import 'ui/animated_splash_screen.dart';
import 'ui/custom_trip_screen.dart';
import 'ui/guide_screens.dart';
import 'ui/vehicle_partner_screens.dart';
import 'ui/biometric_gate.dart';

class EgyExcursionsApp extends StatelessWidget {
  const EgyExcursionsApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Egy Excursions',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const BiometricGate(child: AnimatedSplashScreen(child: RootShell())),
  );
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int index = 0;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    final vehicleOwner =
        user?.role == 'egy_vehicle_owner' || user?.role == 'vehicle_owner';
    final guide = user?.role == 'egy_guide' || user?.role == 'guide';

    // Partner accounts use a completely separate root branch.  Do not keep
    // the customer profile in the same widget tree, even offstage, because a
    // role refresh used to leave customer cards painted behind the dashboard.
    if (index == 3 && vehicleOwner) {
      return Scaffold(
        key: ValueKey('vehicle-owner-root-${user?.id}'),
        backgroundColor: AppColors.cream,
        body: const SafeArea(
          top: false,
          child: VehiclePartnerDashboardScreen(),
        ),
        bottomNavigationBar: _bottomNavigation(),
      );
    }
    if (index == 3 && guide) {
      return Scaffold(
        key: ValueKey('guide-root-${user?.id}'),
        backgroundColor: AppColors.cream,
        body: const SafeArea(top: false, child: GuideDashboardScreen()),
        bottomNavigationBar: _bottomNavigation(),
      );
    }
    final accountScreen = switch (user?.role) {
      _ => const ProfileScreen(key: ValueKey('root-customer-account')),
    };
    final mainScreens = [
      HomeScreen(
        onExplore: () => setState(() => index = 1),
        onCustomTrip: openCustomTrip,
        onMenu: () => scaffoldKey.currentState?.openDrawer(),
      ),
      ExploreScreen(onOpen: openTour),
      SavedScreen(onOpen: openTour),
    ];
    final body = index == 3
        ? ColoredBox(
            key: ValueKey('isolated-account-${user?.id}-${user?.role}'),
            color: AppColors.cream,
            child: accountScreen,
          )
        : IndexedStack(index: index, children: mainScreens);
    return Scaffold(
      key: scaffoldKey,
      drawer: _AppMenu(
        onAccount: () => setState(() => index = 3),
        onCustomTrip: openCustomTrip,
        onSignedOut: () => setState(() => index = 0),
      ),
      body: SafeArea(top: false, child: body),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  NavigationBar _bottomNavigation() => NavigationBar(
    selectedIndex: index,
    onDestinationSelected: (value) => setState(() => index = value),
    backgroundColor: AppColors.navy,
    indicatorColor: AppColors.gold,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: states.contains(WidgetState.selected)
            ? AppColors.gold
            : Colors.white,
      ),
    ),
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined, color: Colors.white),
        selectedIcon: Icon(Icons.home, color: AppColors.navy),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.travel_explore, color: Colors.white),
        selectedIcon: Icon(Icons.travel_explore, color: AppColors.navy),
        label: 'Explore',
      ),
      NavigationDestination(
        icon: Icon(Icons.favorite_border, color: Colors.white),
        selectedIcon: Icon(Icons.favorite, color: AppColors.navy),
        label: 'Saved',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline, color: Colors.white),
        selectedIcon: Icon(Icons.person, color: AppColors.navy),
        label: 'Account',
      ),
    ],
  );
  void openTour(Tour tour) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => TourDetailScreen(tour: tour)),
  );
  void openCustomTrip() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const CustomTripScreen()),
  );
}

class _AppMenu extends StatelessWidget {
  final VoidCallback onAccount;
  final VoidCallback onCustomTrip;
  final VoidCallback onSignedOut;

  const _AppMenu({
    required this.onAccount,
    required this.onCustomTrip,
    required this.onSignedOut,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    return Drawer(
      backgroundColor: const Color(0xFFF8F3E9),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.navy, AppColors.deepNavy],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/images/logo.png', height: 58),
                  const SizedBox(height: 18),
                  Text(
                    user?.name.isNotEmpty == true
                        ? user!.name
                        : 'Egy Excursions',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email.isNotEmpty == true
                        ? user!.email
                        : 'Egypt, Personally Revealed',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: AppColors.gold),
              title: const Text(
                'Egy Trip Builder',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: const Text('Build your trip your way'),
              onTap: () {
                Navigator.pop(context);
                onCustomTrip();
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline, color: AppColors.navy),
              title: const Text(
                'About, contact & social media',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutContactScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline, color: AppColors.navy),
              title: const Text(
                'My account',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              onTap: () {
                Navigator.pop(context);
                onAccount();
              },
            ),
            if (user == null)
              ListTile(
                leading: const Icon(
                  Icons.badge_outlined,
                  color: AppColors.navy,
                ),
                title: const Text(
                  'Register as a tour guide',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GuideRegistrationScreen(),
                    ),
                  );
                },
              ),
            if (user == null)
              ListTile(
                leading: const Icon(
                  Icons.directions_car_outlined,
                  color: AppColors.navy,
                ),
                title: const Text(
                  'Register as a vehicle partner',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VehiclePartnerRegistrationScreen(),
                    ),
                  );
                },
              ),
            if (user?.role == 'egy_guide' || user?.role == 'guide')
              ListTile(
                leading: const Icon(
                  Icons.dashboard_outlined,
                  color: AppColors.gold,
                ),
                title: const Text(
                  'Guide dashboard',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GuideDashboardScreen(),
                    ),
                  );
                },
              ),
            if (user?.role == 'egy_vehicle_owner' ||
                user?.role == 'vehicle_owner')
              ListTile(
                leading: const Icon(
                  Icons.garage_outlined,
                  color: AppColors.gold,
                ),
                title: const Text(
                  'Vehicle partner dashboard',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VehiclePartnerDashboardScreen(),
                    ),
                  );
                },
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'FOLLOW US',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 12),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _DrawerSocial(
                      icon: Icons.facebook,
                      label: 'Facebook',
                      color: const Color(0xFF1877F2),
                      url: state.config.socialLinks['facebook'] ?? '',
                    ),
                    _DrawerSocial(
                      icon: Icons.camera_alt_rounded,
                      label: 'Instagram',
                      color: const Color(0xFFE1306C),
                      url: state.config.socialLinks['instagram'] ?? '',
                    ),
                    _DrawerSocial(
                      icon: Icons.play_arrow_rounded,
                      label: 'YouTube',
                      color: const Color(0xFFFF0000),
                      url: state.config.socialLinks['youtube'] ?? '',
                    ),
                    _DrawerSocial(
                      icon: Icons.music_note_rounded,
                      label: 'TikTok',
                      color: Colors.black,
                      url: state.config.socialLinks['tiktok'] ?? '',
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            if (user != null)
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text(
                  'Sign out',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  await context.read<AppState>().signOut();
                  onSignedOut();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Signed out successfully')),
                    );
                  }
                },
              ),
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Egy Excursions',
                style: TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSocial extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String url;
  const _DrawerSocial({
    required this.icon,
    required this.label,
    required this.color,
    required this.url,
  });
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: InkWell(
      onTap: () async {
        final uri = Uri.tryParse(url.trim());
        if (uri == null || url.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$label link is not configured yet.')),
          );
          return;
        }
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
            context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Could not open $label.')));
        }
      },
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 45,
        height: 45,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .25),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    ),
  );
}

class ExploreScreen extends StatefulWidget {
  final ValueChanged<Tour> onOpen;
  const ExploreScreen({super.key, required this.onOpen});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final controller = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Explore Egypt')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: controller,
              onSubmitted: (v) => state.search(search: v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search tours and destinations',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () => state.refreshCatalog(),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: (state.loading || state.catalogLoading)
                  ? const Center(child: CircularProgressIndicator())
                  : state.tours.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.travel_explore,
                            size: 48,
                            color: AppColors.gold,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.error ?? 'No journeys found.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => state.refreshCatalog(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reload journeys'),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: state.tours.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => TourListTile(
                        tour: state.tours[i],
                        onTap: () => widget.onOpen(state.tours[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class SavedScreen extends StatelessWidget {
  final ValueChanged<Tour> onOpen;
  const SavedScreen({super.key, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final saved = state.tours
        .where((t) => state.favorites.contains(t.id))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Saved journeys')),
      body: saved.isEmpty
          ? const Center(child: Text('Save tours you love and find them here.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: saved.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TourListTile(
                  tour: saved[i],
                  onTap: () => onOpen(saved[i]),
                ),
              ),
            ),
    );
  }
}

class TourListTile extends StatelessWidget {
  final Tour tour;
  final VoidCallback onTap;
  const TourListTile({super.key, required this.tour, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(22),
            ),
            child: tour.imageUrl.isEmpty
                ? Container(width: 120, height: 125, color: AppColors.navy)
                : Image.network(
                    tour.imageUrl,
                    width: 120,
                    height: 125,
                    fit: BoxFit.cover,
                  ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tour.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${tour.duration}  •  ★ ${tour.rating.toStringAsFixed(1)}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'From ${tour.displayPrice.toStringAsFixed(0)} USD',
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
