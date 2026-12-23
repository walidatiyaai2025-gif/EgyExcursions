import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'auth_screens.dart';
import 'account_privacy.dart';
import 'bookings_screen.dart';
import 'about_contact_screen.dart';
import 'booking_review_screen.dart';
import 'guide_screens.dart';
import 'vehicle_partner_screens.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Your account')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.luggage, size: 80, color: AppColors.gold),
                const SizedBox(height: 16),
                const Text(
                  'Your journeys in one place',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Sign in to book and follow every trip.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  child: const Text('Sign in or register'),
                ),
                const PrivacyLink(),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GuideRegistrationScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.badge_outlined),
                  label: const Text('Register as a tour guide'),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AboutContactScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('About us & contact'),
                ),
                TextButton.icon(
                  onPressed: () => AboutContactScreen.openWhatsApp(context),
                  icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                  label: const Text('WhatsApp support'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final provider = user.role.startsWith('provider');
    final guide = user.role == 'egy_guide' || user.role == 'guide';
    final vehicleOwner =
        user.role == 'egy_vehicle_owner' || user.role == 'vehicle_owner';
    if (guide) {
      return const KeyedSubtree(
        key: ValueKey('guide-account-dashboard'),
        child: GuideDashboardScreen(),
      );
    }
    if (vehicleOwner) {
      return const KeyedSubtree(
        key: ValueKey('vehicle-partner-account-dashboard'),
        child: VehiclePartnerDashboardScreen(),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          guide
              ? 'Guide account'
              : provider
              ? 'Company dashboard'
              : 'My account',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.navy, AppColors.deepNavy],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.gold,
                  child: Icon(Icons.person, size: 36, color: AppColors.navy),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.company.isNotEmpty ? user.company : user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user.email,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      Text(
                        user.role.replaceAll('_', ' '),
                        style: const TextStyle(color: AppColors.gold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _item(
            Icons.confirmation_number_outlined,
            'My bookings',
            'View payment and trip status',
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookingsScreen()),
              );
            },
          ),
          const CashMethodCard(),
          if (provider)
            _item(
              Icons.dashboard_customize,
              'Provider operations',
              'Tours, bookings and earnings',
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProviderDashboardScreen(),
                  ),
                );
              },
            ),
          if (guide)
            _item(
              Icons.badge_outlined,
              'Guide dashboard',
              'Profile, photos, reviews and availability',
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const GuideDashboardScreen(),
                  ),
                );
              },
            ),
          if (vehicleOwner)
            _item(
              Icons.garage_outlined,
              'Vehicle partner dashboard',
              'Vehicles, photos and unavailable dates',
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VehiclePartnerDashboardScreen(),
                  ),
                );
              },
            ),
          _item(
            Icons.info_outline,
            'About us & social media',
            'Our story, channels and direct support',
            () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutContactScreen()),
              );
            },
          ),
          _item(
            Icons.privacy_tip_outlined,
            'Privacy Policy',
            'How your information is used',
            () => showPrivacyPolicy(context),
          ),
          _item(
            Icons.policy_outlined,
            'Cancellation & refund policy',
            'Read booking and refund conditions',
            () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: .72,
                  builder: (_, controller) => ListView(
                    controller: controller,
                    padding: const EdgeInsets.all(22),
                    children: [
                      const Text(
                        'Cancellation & Refund Policy',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        state.config.refundPolicy.isEmpty
                            ? 'Cancellation and refund eligibility depends on the selected tour terms and booking status. Approved refunds are returned to the original payment method.'
                            : state.config.refundPolicy,
                        style: const TextStyle(height: 1.6),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          _item(
            Icons.chat_outlined,
            'WhatsApp support',
            'Chat with Egy Excursions directly',
            () => AboutContactScreen.openWhatsApp(context),
          ),
          _item(
            Icons.delete_forever_outlined,
            'Delete account and data',
            'Send a verified deletion request',
            () => requestDeletion(context, state),
          ),
          _item(
            Icons.logout,
            'Sign out',
            'Securely end this session',
            state.signOut,
          ),
        ],
      ),
    );
  }

  Widget _item(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback tap,
  ) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.all(14),
      leading: CircleAvatar(
        backgroundColor: AppColors.navy,
        child: Icon(icon, color: AppColors.gold),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: tap,
    ),
  );
}

class ProviderDashboardScreen extends StatelessWidget {
  const ProviderDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Company operations')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Provider Center',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        ),
        const Text(
          'Manage inventory, bookings, earnings and cash bookings.',
          style: TextStyle(color: AppColors.muted),
        ),
        const SizedBox(height: 22),
        const Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric('Tours', '—', Icons.map),
            _Metric('Bookings', '—', Icons.receipt_long),
            _Metric('Net earnings', '—', Icons.payments),
          ],
        ),
        const SizedBox(height: 22),
        const CashMethodCard(),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  const _Metric(this.title, this.value, this.icon);

  @override
  Widget build(BuildContext context) => Container(
    width: (MediaQuery.sizeOf(context).width - 44) / 2,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.gold),
        const SizedBox(height: 20),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(title, style: const TextStyle(color: Colors.white70)),
      ],
    ),
  );
}
