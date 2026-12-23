import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../state/app_state.dart';
import '../models/models.dart';
import '../theme.dart';

class AboutContactScreen extends StatelessWidget {
  const AboutContactScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppState>().config;
    final state = context.watch<AppState>();
    final gallery = config.aboutImages.isNotEmpty
        ? config.aboutImages
              .take(5)
              .map(
                (url) => ExperiencePhoto(
                  url: url,
                  title: 'Egy Excursions',
                  destination: 'Egypt',
                ),
              )
              .toList()
        : (state.experiencePhotos.isNotEmpty
                  ? state.experiencePhotos
                  : state.homeTours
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
                        .toList())
              .take(5)
              .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('About Egy Excursions')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            height: 235,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.navy, AppColors.deepNavy],
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 62,
                  fit: BoxFit.contain,
                ),
                const Spacer(),
                const Text(
                  'Egypt, Personally Revealed',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Private journeys • trusted local experts • 24/7 assistance',
                  style: TextStyle(color: AppColors.gold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Our story',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Text(
            config.aboutUs.isEmpty
                ? 'Egy Excursions creates carefully curated private journeys across Egypt. We connect travelers with trusted local experts, authentic stories and personal assistance from the first idea until the journey home.'
                : config.aboutUs,
            style: const TextStyle(height: 1.65, fontSize: 15),
          ),
          const SizedBox(height: 22),
          const Row(
            children: [
              Expanded(
                child: _Value(
                  icon: Icons.verified_user_outlined,
                  value: 'Trusted',
                  label: 'Local experts',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _Value(
                  icon: Icons.support_agent,
                  value: '24/7',
                  label: 'Assistance',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _Value(
                  icon: Icons.star_rounded,
                  value: '4.9/5',
                  label: 'Travelers',
                ),
              ),
            ],
          ),
          if (gallery.isNotEmpty) ...[
            const SizedBox(height: 26),
            const Text(
              'Our experience',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 205,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: gallery.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: CachedNetworkImage(
                    imageUrl: gallery[i].url,
                    width: 165,
                    height: 205,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 26),
          const Text(
            'Follow our journeys',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (config.socialLinks['facebook']?.isNotEmpty == true)
                _social(
                  context,
                  Icons.facebook,
                  'Facebook',
                  config.socialLinks['facebook']!,
                ),
              if (config.socialLinks['instagram']?.isNotEmpty == true)
                _social(
                  context,
                  Icons.camera_alt_outlined,
                  'Instagram',
                  config.socialLinks['instagram']!,
                ),
              if (config.socialLinks['youtube']?.isNotEmpty == true)
                _social(
                  context,
                  Icons.play_circle_outline,
                  'YouTube',
                  config.socialLinks['youtube']!,
                ),
              if (config.socialLinks['tiktok']?.isNotEmpty == true)
                _social(
                  context,
                  Icons.music_note,
                  'TikTok',
                  config.socialLinks['tiktok']!,
                ),
              if (config.socialLinks.values.where((e) => e.isNotEmpty).isEmpty)
                const Text(
                  'Social links can be managed from the website app settings.',
                  style: TextStyle(color: AppColors.muted),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(17),
            ),
            onPressed: () => openWhatsApp(context),
            icon: const Icon(Icons.chat),
            label: const Text(
              'Chat directly on WhatsApp',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _social(
    BuildContext context,
    IconData icon,
    String title,
    String url,
  ) => OutlinedButton.icon(
    onPressed: () =>
        launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
    icon: Icon(icon),
    label: Text(title),
  );

  static Future<void> openWhatsApp(
    BuildContext context, {
    String? tourName,
    String? bookingNumber,
  }) async {
    const number = '201012508034';
    final details = tourName != null
        ? ' about $tourName'
        : bookingNumber != null
        ? ' about booking #$bookingNumber'
        : '';
    final message = Uri.encodeComponent(
      'Hello Egy Excursions, I need assistance$details.',
    );
    final appUri = Uri.parse('whatsapp://send?phone=$number&text=$message');
    final webUri = Uri.parse('https://wa.me/$number?text=$message');
    var opened = false;
    try {
      opened = await launchUrl(appUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) {
      try {
        opened = await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp could not be opened.')),
      );
    }
  }
}

class _Value extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Value({required this.icon, required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 12)],
    ),
    child: Column(
      children: [
        Icon(icon, color: AppColors.gold),
        const SizedBox(height: 7),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            color: AppColors.navy,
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

class WhatsAppFloatingButton extends StatelessWidget {
  final String? tourName;
  const WhatsAppFloatingButton({super.key, this.tourName});
  @override
  Widget build(BuildContext context) => FloatingActionButton.small(
    heroTag: tourName == null ? 'whatsapp-global' : 'whatsapp-$tourName',
    backgroundColor: const Color(0xFF25D366),
    foregroundColor: Colors.white,
    onPressed: () =>
        AboutContactScreen.openWhatsApp(context, tourName: tourName),
    child: const Icon(Icons.chat),
  );
}
