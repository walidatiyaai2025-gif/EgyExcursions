import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';

class BookingMessage {
  static const number = '201012508034';
  static String tour(
    TourSelection item,
    String currency, {
    AppUser? traveler,
  }) => [
    item.tour.name,
    if (traveler != null && traveler.name.isNotEmpty)
      'Traveler: ${traveler.name}',
    'Date: ${item.toJson()['date']}',
    'Pickup: ${item.pickup}',
    'Adults: ${item.adults} • Children: ${item.children} • Infants: ${item.infants}',
    if (item.options.isNotEmpty)
      'Extras: ${item.options.map((o) => o.name).join(', ')}',
    'Estimated total: $currency ${item.total.toStringAsFixed(2)}',
    'Payment: Cash on arrival',
  ].join('\n');

  static String custom(
    Map<String, dynamic> request,
    Map<String, dynamic> quote,
  ) {
    final customer = request['customer'];
    final lines = (quote['lines'] as List? ?? []).whereType<Map>();
    final currency = quote['currency'] ?? 'USD';
    String stops(String key) {
      final entries = quote[key] as List? ?? [];
      if (entries.isNotEmpty) return entries.join(', ');
      return (request[key] as List? ?? [])
          .whereType<Map>()
          .map(
            (v) =>
                "${v['id']} (${v['hours'] ?? v['minutes']} ${key == 'visits' ? 'h' : 'min'})",
          )
          .join(', ');
    }

    return [
      'Custom trip: ${quote['destination_name'] ?? request['destination'] ?? 'Egypt'}',
      if (customer is Map && customer['name'] != null)
        'Traveler: ${customer['name']}',
      if (request['date'] != null) 'Date: ${request['date']}',
      if (request['pickup'] != null) 'Pickup: ${request['pickup']}',
      'Adults: ${request['adults'] ?? 1} • Children: ${request['children'] ?? 0}',
      if (stops('visits').isNotEmpty) 'Visits: ${stops('visits')}',
      if (stops('schools').isNotEmpty) 'Extra stops: ${stops('schools')}',
      if (quote['used_hours'] != null) 'Duration: ${quote['used_hours']} h',
      if (quote['vehicle_name'] != null || request['vehicle_id'] != null)
        'Vehicle: ${quote['vehicle_name'] ?? request['vehicle_id']}',
      if (quote['guide_name'] != null || request['guide_id'] != null)
        'Guide: ${quote['guide_name'] ?? request['guide_id']} ${quote['guide_language'] ?? request['guide_language'] ?? ''}',
      if (request['meal'] != null && !lines.any((v) => v['key'] == 'meal'))
        'Meal: ${request['meal']}',
      for (final row in lines) '${row['label']}: $currency ${row['amount']}',
      if (quote['total'] != null) 'Total: $currency ${quote['total']}',
      'Payment: Cash on arrival',
    ].join('\n');
  }

  static String previous(Booking b) => [
    'Status: ${b.status}',
    for (final item in b.items) ...[
      '${item.name} × ${item.quantity}',
      if (item.tourDate.isNotEmpty) 'Date: ${item.tourDate}',
      if (item.pickup.isNotEmpty) 'Pickup: ${item.pickup}',
      if (item.travelers.isNotEmpty) 'Travelers: ${item.travelers}',
      if (item.options.isNotEmpty) 'Extras: ${item.options}',
    ],
    'Total: ${b.currency} ${b.total.toStringAsFixed(2)}',
    if (b.paymentMethod == 'cod')
      'Payment method: Cash on arrival'
    else if (b.paymentMethodTitle.isNotEmpty)
      'Payment method: ${b.paymentMethodTitle}',
  ].join('\n');
  static String draft(String reference, String details) =>
      'Hello Egy Excursions, please check my booking #$reference.\n\n$details';
  static Uri url(String text, {bool web = false}) => Uri.parse(
    (web
            ? 'https://wa.me/$number?text='
            : 'whatsapp://send?phone=$number&text=') +
        Uri.encodeComponent(text),
  );
  static Future<void> open(
    BuildContext context,
    String reference,
    String details,
  ) async {
    final text = draft(reference, details);
    for (final web in [false, true]) {
      try {
        if (await launchUrl(
          url(text, web: web),
          mode: LaunchMode.externalApplication,
        )) {
          return;
        }
      } catch (_) {}
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Copy your booking details'),
        scrollable: true,
        content: SelectableText('WhatsApp +$number\n\n$text'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (dialog.mounted) Navigator.pop(dialog);
            },
            child: const Text('Copy message'),
          ),
        ],
      ),
    );
  }
}
