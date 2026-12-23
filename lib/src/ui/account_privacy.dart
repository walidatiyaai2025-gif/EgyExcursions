import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/app_state.dart';

const policyUrl = 'https://egyexcursions.com/privacy-policy/';
Future<void> showPrivacyPolicy(BuildContext context) async {
  try {
    if (await launchUrl(
      Uri.parse(policyUrl),
      mode: LaunchMode.externalApplication,
    )) {
      return;
    }
  } catch (_) {}
  if (context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SelectableText(policyUrl),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class PrivacyLink extends StatelessWidget {
  const PrivacyLink({super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => showPrivacyPolicy(context),
    icon: const Icon(Icons.privacy_tip_outlined),
    label: const Text('Privacy Policy'),
  );
}

class PartnerAccountMenu extends StatelessWidget {
  const PartnerAccountMenu({super.key});
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: 'Account settings',
    onSelected: (selection) async {
      final state = context.read<AppState>();
      if (selection == 'privacy') {
        await showPrivacyPolicy(context);
      } else if (selection == 'delete') {
        await requestDeletion(context, state);
      } else if (selection == 'logout') {
        await state.signOut();
        if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      }
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'privacy', child: Text('Privacy Policy')),
      PopupMenuItem(value: 'delete', child: Text('Delete account and data')),
      PopupMenuItem(value: 'logout', child: Text('Sign out')),
    ],
  );
}

Future<void> requestDeletion(BuildContext context, AppState state) async {
  var reason = '';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      title: const Text('Request account deletion'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Send a request to permanently delete your account and associated personal data. The team will process your request. Booking records required by law may be retained for the required period.',
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => reason = value,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Reason (optional)'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Send request'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    try {
      final result = await state.api.requestAccountDeletion(reason.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(result)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }
}
