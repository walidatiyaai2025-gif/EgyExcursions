import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'booking_message.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My bookings')),
    body: FutureBuilder<List<Booking>>(
      future: ApiService().bookings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const Center(child: Text('No bookings yet.'));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final booking = items[index];
            return Card(
              child: ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingDetailsScreen(booking: booking),
                  ),
                ),
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.navy,
                  child: Icon(Icons.confirmation_number, color: AppColors.gold),
                ),
                title: Text(
                  'Booking #${booking.number}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${booking.status.toUpperCase()} • ${booking.date.split('T').first}',
                ),
                trailing: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${booking.total.toStringAsFixed(2)} ${booking.currency}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 15,
                      color: AppColors.gold,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

class BookingDetailsScreen extends StatelessWidget {
  final Booking booking;
  const BookingDetailsScreen({super.key, required this.booking});

  Color get _statusColor => switch (booking.status.toLowerCase()) {
    'completed' => AppColors.success,
    'processing' => const Color(0xFF246BCE),
    'pending' || 'on-hold' => const Color(0xFFC78310),
    'cancelled' || 'failed' || 'refunded' => const Color(0xFFB23A3A),
    _ => AppColors.muted,
  };

  String get _statusLabel => switch (booking.status.toLowerCase()) {
    'pending' =>
      booking.paymentMethod == 'cod'
          ? 'Pending • Cash on arrival'
          : 'Pending payment',
    'on-hold' => 'On hold',
    'processing' => 'Confirmed — processing',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    'refunded' => 'Refunded',
    'failed' => 'Payment failed',
    _ => booking.status,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Booking #${booking.number}')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.deepNavy, AppColors.navy],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.confirmation_number_rounded,
                    color: AppColors.gold,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'BOOKING #${booking.number}',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                _statusLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Created ${_date(booking.date)}',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(color: Colors.white70)),
                  Text(
                    '${booking.total.toStringAsFixed(2)} ${booking.currency}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _section('Status & payment', [
          _row(Icons.circle, 'Status', _statusLabel, iconColor: _statusColor),
          _row(
            Icons.payments_outlined,
            'Payment method',
            booking.paymentMethod == 'cod'
                ? 'Cash on arrival'
                : booking.paymentMethodTitle.isNotEmpty
                ? booking.paymentMethodTitle
                : (booking.paymentMethod.isNotEmpty
                      ? booking.paymentMethod
                      : 'Not provided'),
          ),
          if (booking.paidDate.isNotEmpty)
            _row(Icons.verified_outlined, 'Paid on', _date(booking.paidDate)),
        ]),
        const SizedBox(height: 18),
        ...booking.items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _tripCard(item),
          ),
        ),
        if (booking.customerNote.isNotEmpty) ...[
          _section('Customer note', [
            Text(
              booking.customerNote,
              style: const TextStyle(height: 1.5, color: AppColors.ink),
            ),
          ]),
          const SizedBox(height: 18),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.support_agent, color: AppColors.navy),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Need to change or cancel this booking? Contact Egy Excursions support and include your booking number.',
                  style: TextStyle(height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => BookingMessage.open(
            context,
            booking.number,
            BookingMessage.previous(booking),
          ),
          icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
          label: const Text('Chat about this booking'),
        ),
        if (!{
          'cancelled',
          'refunded',
          'failed',
        }.contains(booking.status.toLowerCase())) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _requestRefund(context),
            icon: const Icon(Icons.currency_exchange),
            label: const Text('Request cancellation or refund'),
          ),
        ],
      ],
    ),
  );

  Future<void> _requestRefund(BuildContext context) async {
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancellation / refund request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your request will be reviewed according to the tour policy.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reason,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Send request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      reason.dispose();
      return;
    }
    try {
      final message = await ApiService().requestRefund(
        booking.id,
        reason.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      reason.dispose();
    }
  }

  Widget _tripCard(BookingItem item) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.image.isNotEmpty)
          CachedNetworkImage(
            imageUrl: item.image,
            height: 170,
            width: double.infinity,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const SizedBox.shrink(),
          ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'YOUR EXPERIENCE',
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 15),
              if (item.tourDate.isNotEmpty)
                _row(Icons.calendar_today_outlined, 'Tour date', item.tourDate),
              if (item.pickup.isNotEmpty)
                _row(Icons.location_on_outlined, 'Pickup', item.pickup),
              if (item.travelers.isNotEmpty)
                _row(Icons.people_outline, 'Travelers', item.travelers),
              if (item.options.isNotEmpty)
                _row(Icons.add_circle_outline, 'Optional extras', item.options),
              _row(
                Icons.sell_outlined,
                'Experience total',
                '${item.total.toStringAsFixed(2)} ${booking.currency}',
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _section(String title, List<Widget> children) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 13),
          ...children,
        ],
      ),
    ),
  );

  Widget _row(IconData icon, String label, String value, {Color? iconColor}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: iconColor ?? AppColors.gold),
            const SizedBox(width: 11),
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      );

  static String _date(String value) {
    if (value.isEmpty) return '—';
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    return '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
  }
}
