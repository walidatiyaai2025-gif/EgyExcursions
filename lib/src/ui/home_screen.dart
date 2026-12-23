import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'tour_detail_screen.dart';

import 'reviews_screen.dart';
import 'about_contact_screen.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onExplore;
  final VoidCallback? onCustomTrip;
  final VoidCallback? onMenu;
  const HomeScreen({super.key, this.onExplore, this.onCustomTrip, this.onMenu});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _HeroWithTrust(
                onExplore: onExplore ?? () => _openExplore(context),
                onMenu: onMenu ?? () {},
              ),
            ),
            SliverToBoxAdapter(
              child: _SocialBar(links: state.config.socialLinks),
            ),
            SliverToBoxAdapter(
              child: _CustomTripBanner(onTap: onCustomTrip ?? () {}),
            ),
            SliverToBoxAdapter(
              child: _SectionHeader(
                kicker: 'DISCOVER THE LAND',
                title: 'Popular destinations',
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 156,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: state.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _CategoryCard(
                    category: state.categories[i],
                    onTap: () {
                      state.search(category: state.categories[i].slug);
                      onExplore?.call();
                    },
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _SectionHeader(
                kicker: 'CURATED FOR YOU',
                title: 'Extraordinary ways to experience Egypt',
              ),
            ),
            if (state.homeTours.isEmpty)
              SliverToBoxAdapter(
                child: _CatalogEmpty(
                  loading: state.catalogLoading,
                  message: state.error,
                  onRetry: () => state.refreshCatalog(),
                ),
              )
            else
              SliverList.builder(
                itemCount: state.homeTours.take(5).length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: _TourCard(
                    tour: state.homeTours[i],
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            TourDetailScreen(tour: state.homeTours[i]),
                      ),
                    ),
                  ),
                ),
              ),
            if (state.homeTours.length > 5)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton.icon(
                    onPressed: onExplore,
                    icon: const Icon(Icons.travel_explore),
                    label: const Text('View all experiences'),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: _SectionHeader(
                kicker: 'REAL STORIES',
                title: 'What travelers say',
              ),
            ),
            SliverToBoxAdapter(
              child: _ReviewPlatforms(platforms: state.config.reviewPlatforms),
            ),
            SliverToBoxAdapter(
              child: _HomeReviews(
                reviews: state.reviews,
                onViewAll: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReviewsScreen()),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _SectionHeader(
                kicker: 'MEMORIES ACROSS EGYPT',
                title: 'Our experience in photos',
              ),
            ),
            SliverToBoxAdapter(
              child: _ExperienceGallery(
                photos: state.experiencePhotos,
                tours: state.homeTours,
              ),
            ),
            const SliverToBoxAdapter(child: _CompanyPartnershipContact()),
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
        const Positioned(
          right: 16,
          bottom: 18,
          child: WhatsAppFloatingButton(),
        ),
      ],
    );
  }

  void _openExplore(BuildContext context) {
    final root = context.findAncestorStateOfType<State>();
    if (root != null) {}
  }
}

class _CustomTripBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _CustomTripBanner({required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B3946), AppColors.navy],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: .18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.gold,
            child: Icon(Icons.route_rounded, color: AppColors.navy, size: 29),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EGY TRIP BUILDER',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Build your trip your way',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Choose places, hours, vehicle, guide and meals.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: AppColors.gold),
            onPressed: onTap,
            icon: const Icon(Icons.arrow_forward, color: AppColors.navy),
          ),
        ],
      ),
    ),
  );
}

class _CatalogEmpty extends StatelessWidget {
  final bool loading;
  final String? message;
  final VoidCallback onRetry;
  const _CatalogEmpty({
    required this.loading,
    required this.message,
    required this.onRetry,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    child: Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
      ),
      child: Column(
        children: [
          Icon(
            loading ? Icons.sync : Icons.travel_explore,
            color: AppColors.gold,
            size: 42,
          ),
          const SizedBox(height: 10),
          Text(
            loading ? 'Loading journeys…' : 'Journeys could not be loaded',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 18,
              color: AppColors.navy,
            ),
          ),
          if (!loading) ...[
            const SizedBox(height: 7),
            Text(
              message ?? 'Check your internet connection and try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}

class _SocialBar extends StatelessWidget {
  final Map<String, String> links;
  const _SocialBar({required this.links});
  Future<void> _open(BuildContext context, String key) async {
    final value = links[key]?.trim() ?? '';
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$key link is not configured yet.')),
      );
      return;
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this social page.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.deepNavy],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: .22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FOLLOW OUR JOURNEY',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Stay connected',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          _SocialCircle(
            icon: Icons.facebook,
            label: 'Facebook',
            color: const Color(0xFF1877F2),
            onTap: () => _open(context, 'facebook'),
          ),
          _SocialCircle(
            icon: Icons.camera_alt_rounded,
            label: 'Instagram',
            color: const Color(0xFFE1306C),
            onTap: () => _open(context, 'instagram'),
          ),
          _SocialCircle(
            icon: Icons.play_arrow_rounded,
            label: 'YouTube',
            color: const Color(0xFFFF0000),
            onTap: () => _open(context, 'youtube'),
          ),
          _SocialCircle(
            icon: Icons.music_note_rounded,
            label: 'TikTok',
            color: Colors.black,
            onTap: () => _open(context, 'tiktok'),
          ),
        ],
      ),
    ),
  );
}

class _SocialCircle extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SocialCircle({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: Padding(
      padding: const EdgeInsets.only(left: 7),
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      ),
    ),
  );
}

class _HeroWithTrust extends StatelessWidget {
  final VoidCallback onExplore, onMenu;

  const _HeroWithTrust({required this.onExplore, required this.onMenu});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 636,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: _Hero(onExplore: onExplore, onMenu: onMenu),
        ),
        const Positioned(left: 0, right: 0, top: 556, child: _TrustStrip()),
      ],
    ),
  );
}

class _Hero extends StatelessWidget {
  final VoidCallback onExplore, onMenu;

  const _Hero({required this.onExplore, required this.onMenu});
  @override
  Widget build(BuildContext context) {
    final safeTop = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 590,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/hero.png', fit: BoxFit.cover),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black26, Color(0x33061E27), Color(0xF0061E27)],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(22, safeTop + 8, 22, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black45,
                          ),
                          onPressed: onMenu,
                          icon: const Icon(Icons.menu, color: Colors.white),
                        ),
                        const SizedBox(width: 9),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 65,
                            height: 44,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.gold),
                            borderRadius: BorderRadius.circular(22),
                            color: Colors.black38,
                          ),
                          child: const Text(
                            '24/7',
                            style: TextStyle(
                              color: AppColors.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                const Text(
                  'PRIVATE JOURNEYS • TIMELESS CONNECTIONS',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Egypt, Personally\nRevealed',
                  style: TextStyle(
                    color: Colors.white,
                    height: .95,
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Private tours and authentic stories, designed by\ntrusted local experts.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.deepNavy,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                    onPressed: onExplore,
                    label: const Text(
                      'Find Your Journey',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    icon: const Icon(Icons.arrow_forward, size: 19),
                    iconAlignment: IconAlignment.end,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyPartnershipContact extends StatelessWidget {
  const _CompanyPartnershipContact();
  Future<void> _email(BuildContext context, String address) async {
    final uri = Uri(
      scheme: 'mailto',
      path: address,
      queryParameters: {'subject': 'Egy Excursions partnership enquiry'},
    );
    if (!await launchUrl(uri) && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open your email app. Contact $address'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.deepNavy],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: .2),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.handshake_outlined, color: AppColors.gold, size: 30),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PARTNER WITH US',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Business & contracts',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Tour operators, hotels and travel companies can contact our team directly.',
            style: TextStyle(color: Colors.white70, height: 1.45),
          ),
          const SizedBox(height: 16),
          _EmailContact(
            label: 'General enquiries',
            address: 'info@egyexcursions.com',
            onTap: () => _email(context, 'info@egyexcursions.com'),
          ),
          _EmailContact(
            label: 'Bookings',
            address: 'booking@egyexcursions.com',
            onTap: () => _email(context, 'booking@egyexcursions.com'),
          ),
          _EmailContact(
            label: 'Contracts & B2B',
            address: 'contract@egyexcursions.com',
            onTap: () => _email(context, 'contract@egyexcursions.com'),
          ),
        ],
      ),
    ),
  );
}

class _EmailContact extends StatelessWidget {
  final String label, address;
  final VoidCallback onTap;
  const _EmailContact({
    required this.label,
    required this.address,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Material(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(
                Icons.mail_outline_rounded,
                color: AppColors.gold,
                size: 21,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_outward_rounded,
                color: Colors.white54,
                size: 19,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ReviewPlatforms extends StatelessWidget {
  final List<ReviewPlatform> platforms;
  const _ReviewPlatforms({required this.platforms});
  @override
  Widget build(BuildContext context) {
    if (platforms.isEmpty) return const SizedBox.shrink();
    final items = platforms;
    return SizedBox(
      height: 112,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final p = items[i];
          return InkWell(
            onTap: p.url.isEmpty
                ? null
                : () => launchUrl(
                    Uri.parse(p.url),
                    mode: LaunchMode.externalApplication,
                  ),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 150,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: .35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AppColors.navy,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '★ ${p.rating.toStringAsFixed(1)}',
                    style: const TextStyle(
                      color: Color(0xFFB47D12),
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                  Text(
                    '${p.reviews} verified reviews',
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      children: const [
        Expanded(
          child: _Trust(value: 'Egypt', label: 'Local tours'),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _Trust(value: '24/7', label: 'Assistance'),
        ),
        SizedBox(width: 8),
        Expanded(
          child: _Trust(value: '100%', label: 'Local experts'),
        ),
      ],
    ),
  );
}

class _Trust extends StatelessWidget {
  final String value, label;
  const _Trust({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .15),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
      ],
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  final String kicker, title;
  const _SectionHeader({required this.kicker, required this.title});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          kicker,
          style: const TextStyle(
            color: Color(0xFFB47D12),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
}

class _CategoryCard extends StatelessWidget {
  final TourCategory category;
  final VoidCallback onTap;
  const _CategoryCard({required this.category, required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 132,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: AppColors.navy,
        image: category.image.isEmpty
            ? null
            : DecorationImage(
                image: CachedNetworkImageProvider(category.image),
                fit: BoxFit.cover,
                colorFilter: const ColorFilter.mode(
                  Color(0x77000000),
                  BlendMode.darken,
                ),
              ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            category.name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          Text(
            '${category.count} experiences',
            style: const TextStyle(color: AppColors.gold, fontSize: 10),
          ),
        ],
      ),
    ),
  );
}

class _TourCard extends StatelessWidget {
  final Tour tour;
  final VoidCallback onTap;
  const _TourCard({required this.tour, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                tour.imageUrl.isEmpty
                    ? Container(height: 225, color: AppColors.navy)
                    : CachedNetworkImage(
                        imageUrl: tour.imageUrl,
                        height: 225,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xB0000000)],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Text(
                    tour.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 12,
                  child: IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: Colors.white),
                    onPressed: () => state.toggleFavorite(tour.id),
                    icon: Icon(
                      state.favorites.contains(tour.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '★ ${tour.rating.toStringAsFixed(1)}  VERIFIED',
                          style: const TextStyle(
                            color: Color(0xFFB47D12),
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tour.duration.isEmpty
                              ? 'Private experience'
                              : tour.duration,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'FROM',
                        style: TextStyle(fontSize: 9, color: AppColors.muted),
                      ),
                      Text(
                        '\$${tour.displayPrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeReviews extends StatelessWidget {
  final List<TourReview> reviews;
  final VoidCallback onViewAll;
  const _HomeReviews({required this.reviews, required this.onViewAll});
  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(Icons.star_rounded, color: AppColors.gold, size: 38),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Read traveler experiences',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(onPressed: onViewAll, child: const Text('View all')),
              ],
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: 240,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: reviews.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 285,
              child: SingleChildScrollView(
                child: ReviewCard(review: reviews[i], compact: true),
              ),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onViewAll,
          icon: const Icon(Icons.arrow_forward),
          label: const Text('View all traveler reviews'),
        ),
      ],
    );
  }
}

class _ExperienceGallery extends StatelessWidget {
  final List<ExperiencePhoto> photos;
  final List<Tour> tours;
  const _ExperienceGallery({required this.photos, required this.tours});
  @override
  Widget build(BuildContext context) {
    final gallery = photos.isNotEmpty
        ? photos
        : tours
              .where((t) => t.imageUrl.isNotEmpty)
              .map(
                (t) => ExperiencePhoto(
                  tourId: t.id,
                  url: t.imageUrl,
                  title: t.name,
                  destination: t.categories.isEmpty
                      ? 'Egypt'
                      : t.categories.first.name,
                ),
              )
              .toList();
    if (gallery.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 245,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        scrollDirection: Axis.horizontal,
        itemCount: gallery.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final item = gallery[i];
          return InkWell(
            onTap: () => showDialog(
              context: context,
              builder: (_) => Dialog(
                backgroundColor: Colors.black,
                child: Stack(
                  children: [
                    InteractiveViewer(
                      child: CachedNetworkImage(
                        imageUrl: item.url,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 6,
                      child: IconButton.filled(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              width: 185,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                image: DecorationImage(
                  image: CachedNetworkImageProvider(item.url),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(14),
                alignment: Alignment.bottomLeft,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC061E27)],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.destination.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      item.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
