// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'auth_screens.dart';
import 'booking_message.dart';

class BookingReviewScreen extends StatefulWidget {
  final TourSelection selection;
  const BookingReviewScreen({super.key, required this.selection});
  @override
  State<BookingReviewScreen> createState() => _BookingReviewScreenState();
}

class _BookingReviewScreenState extends State<BookingReviewScreen> {
  bool accepted = false;
  bool busy = false;
  String? error;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Review booking')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              BookingMessage.tour(widget.selection, state.config.currency),
              style: const TextStyle(
                color: Colors.white,
                height: 1.5,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Payment method',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          const CashMethodCard(),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: accepted,
            onChanged: (value) => setState(() => accepted = value == true),
            title: const Text('I agree to the Cancellation & Refund Policy'),
            subtitle: TextButton(
              onPressed: () => _showPolicy(context, state.config.refundPolicy),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text('Read policy'),
              ),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.navy,
              padding: const EdgeInsets.all(17),
            ),
            onPressed: busy ? null : _pay,
            icon: const Icon(Icons.payments_outlined),
            label: Text(
              busy ? 'Submitting booking...' : 'Book now • Pay cash on arrival',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shield_outlined, size: 17, color: AppColors.success),
              SizedBox(width: 5),
              Text(
                'No online charge',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showPolicy(BuildContext context, String policy) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .72,
      maxChildSize: .92,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(22),
        children: [
          const Text(
            'Cancellation & Refund Policy',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          Text(
            policy.isEmpty
                ? 'Cancellation and refund eligibility depends on the tour terms, booking date and supplier confirmation. Approved refunds are returned to the original payment method. Contact support for assistance.'
                : policy,
            style: const TextStyle(height: 1.6),
          ),
        ],
      ),
    ),
  );

  Future<void> _pay() async {
    if (busy) return;
    final state = context.read<AppState>();
    if (state.user == null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || context.read<AppState>().user == null) return;
    }
    if (!accepted) {
      setState(() => error = 'Please accept the Cancellation & Refund Policy.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final details = BookingMessage.tour(
        widget.selection,
        state.config.currency,
        traveler: state.user,
      );
      final session = await state.api.bookTour(
        widget.selection,
        acceptedPolicy: accepted,
      );
      if (!mounted) return;
      await Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => CashBookingResult(
            bookingNumber: session.bookingNumber,
            details: details,
          ),
        ),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class CashMethodCard extends StatelessWidget {
  const CashMethodCard({super.key});
  @override
  Widget build(BuildContext context) => const Card(
    child: ListTile(
      leading: Icon(Icons.payments_outlined, color: AppColors.navy),
      title: Text(
        'Cash on arrival',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        'Pay in cash when you meet the tour team. No card or online payment is required.',
      ),
    ),
  );
}

class CashBookingResult extends StatelessWidget {
  final String bookingNumber;
  final String details;
  const CashBookingResult({
    super.key,
    required this.bookingNumber,
    required this.details,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Booking received'),
      automaticallyImplyLeading: false,
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 76,
              ),
              const SizedBox(height: 18),
              SelectableText(
                'Booking #$bookingNumber',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 25,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SelectableText(
                    details,
                    style: const TextStyle(height: 1.45),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff08694e),
                  foregroundColor: Colors.white,
                ),
                onPressed: () =>
                    BookingMessage.open(context, bookingNumber, details),
                icon: const Icon(Icons.chat_outlined),
                label: const Text('Share booking on WhatsApp'),
              ),
              const Text(
                'Review the message in WhatsApp before sending.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'Your booking request was received. No payment has been taken. Keep your reference for confirmation and pickup details.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () =>
                    Navigator.popUntil(context, (route) => route.isFirst),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
