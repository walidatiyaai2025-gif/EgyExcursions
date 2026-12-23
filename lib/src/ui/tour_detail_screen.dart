import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'about_contact_screen.dart';
import 'booking_review_screen.dart';
import 'reviews_screen.dart';

class TourDetailScreen extends StatefulWidget {
  final Tour tour;
  const TourDetailScreen({super.key, required this.tour});
  @override
  State<TourDetailScreen> createState() => _TourDetailScreenState();
}

class _TourDetailScreenState extends State<TourDetailScreen> {
  final PageController galleryController = PageController();
  int activeImage = 0;
  late Tour tour;
  bool loadingDetails = true;
  String? detailsError;

  @override
  void initState() {
    super.initState();
    tour = widget.tour;
    _loadFullDetails();
  }

  Future<void> _loadFullDetails() async {
    try {
      final full = await context.read<AppState>().api.tour(widget.tour.id);
      if (mounted) {
        setState(() {
          tour = full;
          loadingDetails = false;
          detailsError = null;
          activeImage = 0;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          loadingDetails = false;
          detailsError = '$error';
        });
      }
    }
  }

  @override
  void dispose() {
    galleryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 360,
          pinned: true,
          foregroundColor: Colors.white,
          backgroundColor: AppColors.navy,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                tour.images.isEmpty
                    ? Container(color: AppColors.navy)
                    : PageView.builder(
                        controller: galleryController,
                        itemCount: tour.images.length,
                        onPageChanged: (value) =>
                            setState(() => activeImage = value),
                        itemBuilder: (context, index) => GestureDetector(
                          onTap: () => _openGallery(context, index),
                          child: CachedNetworkImage(
                            imageUrl: tour.images[index].url,
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: AppColors.navy),
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.navy,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white54,
                                size: 48,
                              ),
                            ),
                          ),
                        ),
                      ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black12,
                        Colors.transparent,
                        Color(0xD0061E27),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tour.categories.isEmpty
                            ? 'PRIVATE EXPERIENCE'
                            : tour.categories.first.name.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tour.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                if (tour.images.length > 1)
                  Positioned(
                    top: 74,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.photo_library_outlined,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${activeImage + 1}/${tour.images.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (tour.images.length > 1)
                  Positioned(
                    bottom: 108,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        tour.images.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: index == activeImage ? 22 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: index == activeImage
                                ? AppColors.gold
                                : Colors.white60,
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (loadingDetails) ...[
                  const LinearProgressIndicator(
                    color: AppColors.gold,
                    backgroundColor: Color(0x1F061E27),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Loading complete journey details…',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (detailsError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.orange),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'Showing the saved details. Pull the latest information from the website again.',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() => loadingDetails = true);
                            _loadFullDetails();
                          },
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (tour.images.length > 1) ...[
                  SizedBox(
                    height: 76,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: tour.images.length,
                      padding: const EdgeInsets.only(bottom: 10),
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) => InkWell(
                        onTap: () {
                          galleryController.animateToPage(
                            index,
                            duration: const Duration(milliseconds: 320),
                            curve: Curves.easeOut,
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 82,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: index == activeImage
                                  ? AppColors.gold
                                  : Colors.transparent,
                              width: 3,
                            ),
                            image: DecorationImage(
                              image: CachedNetworkImageProvider(
                                tour.images[index].url,
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    _chip(
                      Icons.schedule,
                      tour.duration.isEmpty ? 'Flexible' : tour.duration,
                    ),
                    _chip(Icons.language, tour.language),
                    _chip(Icons.people_outline, 'Max ${tour.maxTravelers}'),
                  ],
                ),
                const SizedBox(height: 18),
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReviewsScreen(tour: tour),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        StarDisplay(rating: tour.rating, size: 21),
                        const SizedBox(width: 10),
                        Text(
                          '${tour.rating.toStringAsFixed(1)}  (${tour.reviews} reviews)',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const Spacer(),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _title('Overview'),
                if (tour.shortDescription.isNotEmpty)
                  Text(
                    tour.shortDescription,
                    style: const TextStyle(
                      height: 1.6,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (tour.shortDescription.isNotEmpty &&
                    tour.description.isNotEmpty &&
                    tour.description != tour.shortDescription)
                  const SizedBox(height: 14),
                if (tour.description.isNotEmpty &&
                    tour.description != tour.shortDescription)
                  _LongDescription(text: tour.description),
                if (tour.description.isEmpty && tour.shortDescription.isEmpty)
                  const Text(
                    'Complete details will be added soon.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                const SizedBox(height: 24),
                _title('Journey details'),
                _DetailsCard(tour: tour),
                if (tour.attributes.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _title('More information'),
                  _AttributeCard(attributes: tour.attributes),
                ],
                if (tour.itinerary.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _title('Your itinerary'),
                  ...tour.itinerary.asMap().entries.map(
                    (entry) => _line('${entry.key + 1}', entry.value),
                  ),
                ],
                if (tour.included.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _title('What’s included'),
                  ...tour.included.map((item) => _line('✓', item)),
                ],
                if (tour.excluded.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _title('Not included'),
                  ...tour.excluded.map((item) => _line('–', item)),
                ],
                if (tour.options.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _title('Optional extras'),
                  ...tour.options.map(
                    (option) => _line(
                      '+',
                      '${option.name} — \$${option.price.toStringAsFixed(2)}${option.pricing == 'per_person' ? ' per person' : ''}',
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _title('Prices'),
                _PriceCard(tour: tour),
                if (tour.cancellation.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _title('Cancellation policy'),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: .30),
                      ),
                    ),
                    child: Text(
                      tour.cancellation,
                      style: const TextStyle(height: 1.55, fontSize: 15),
                    ),
                  ),
                ],
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 14)],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FROM',
                    style: TextStyle(fontSize: 10, color: AppColors.muted),
                  ),
                  Text(
                    '\$${tour.displayPrice.toStringAsFixed(0)} per adult',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.navy,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => BookingScreen(tour: tour)),
              ),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text(
                'Book now',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    ),
    floatingActionButton: WhatsAppFloatingButton(tourName: tour.name),
  );

  void _openGallery(BuildContext context, int initial) => showDialog(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: PageController(initialPage: initial),
            itemCount: tour.images.length,
            itemBuilder: (_, index) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: tour.images[index].url,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 14,
            child: IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext),
              icon: const Icon(Icons.close),
            ),
          ),
          Positioned(
            left: 18,
            bottom: 28,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${tour.images.length} photos',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _chip(IconData icon, String text) => Expanded(
    child: Column(
      children: [
        Icon(icon, color: AppColors.gold),
        const SizedBox(height: 5),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w900,
        color: AppColors.ink,
      ),
    ),
  );
  Widget _line(String marker, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: AppColors.navy,
          child: Text(
            marker,
            style: const TextStyle(color: AppColors.gold, fontSize: 11),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
      ],
    ),
  );
}

class _LongDescription extends StatefulWidget {
  final String text;
  const _LongDescription({required this.text});
  @override
  State<_LongDescription> createState() => _LongDescriptionState();
}

class _LongDescriptionState extends State<_LongDescription> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final long = widget.text.length > 520;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          child: Text(
            widget.text,
            maxLines: long && !expanded ? 9 : null,
            overflow: long && !expanded ? TextOverflow.fade : null,
            style: const TextStyle(height: 1.65, fontSize: 16),
          ),
        ),
        if (long)
          TextButton.icon(
            onPressed: () => setState(() => expanded = !expanded),
            icon: Icon(
              expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            ),
            label: Text(expanded ? 'Show less' : 'Read full description'),
          ),
      ],
    );
  }
}

class _DetailsCard extends StatelessWidget {
  final Tour tour;
  const _DetailsCard({required this.tour});
  @override
  Widget build(BuildContext context) {
    final rows = <({IconData icon, String label, String value})>[
      (
        icon: Icons.schedule_outlined,
        label: 'Duration',
        value: tour.duration.isEmpty ? 'Flexible' : tour.duration,
      ),
      (
        icon: Icons.tour_outlined,
        label: 'Tour type',
        value: tour.tripType.isEmpty ? 'Private' : tour.tripType,
      ),
      (
        icon: Icons.translate,
        label: 'Language',
        value: tour.language.isEmpty ? 'English' : tour.language,
      ),
      (
        icon: Icons.groups_outlined,
        label: 'Maximum travelers',
        value: tour.maxTravelers > 0 ? '${tour.maxTravelers}' : 'Flexible',
      ),
      if (tour.meeting.isNotEmpty)
        (
          icon: Icons.location_on_outlined,
          label: 'Meeting / pickup',
          value: tour.meeting,
        ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final row = entry.value;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: .14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(row.icon, color: AppColors.navy, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.label,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            row.value,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (entry.key < rows.length - 1)
                const Divider(height: 1, indent: 65),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _AttributeCard extends StatelessWidget {
  final List<TourAttribute> attributes;
  const _AttributeCard({required this.attributes});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F3E9),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: attributes
          .asMap()
          .entries
          .map(
            (entry) => Padding(
              padding: EdgeInsets.only(
                bottom: entry.key == attributes.length - 1 ? 0 : 14,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      entry.value.name,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      entry.value.value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    ),
  );
}

class _PriceCard extends StatelessWidget {
  final Tour tour;
  const _PriceCard({required this.tour});
  @override
  Widget build(BuildContext context) {
    final prices = <({String label, double price})>[
      (label: 'Adult', price: tour.displayPrice),
      if (tour.childPrice > 0) (label: 'Child', price: tour.childPrice),
      if (tour.infantPrice > 0) (label: 'Infant', price: tour.infantPrice),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.deepNavy],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: prices
            .map(
              (item) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '\$${item.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class BookingScreen extends StatefulWidget {
  final Tour tour;
  const BookingScreen({super.key, required this.tour});
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime? date;
  final pickup = TextEditingController();
  int adults = 1;
  int children = 0;
  int infants = 0;
  final selected = <String>{};
  bool busy = false;
  String? error;

  double get total {
    var value =
        adults * widget.tour.displayPrice +
        children * widget.tour.childPrice +
        infants * widget.tour.infantPrice;
    for (final option in widget.tour.options.where(
      (item) => selected.contains(item.id),
    )) {
      value +=
          option.price *
          (option.pricing == 'per_person' ? adults + children : 1);
    }
    return value;
  }

  @override
  void dispose() {
    pickup.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complete your booking')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            widget.tour.name,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 20),
          _section('1. Journey details'),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            leading: const Icon(Icons.calendar_month, color: AppColors.gold),
            title: Text(
              date == null
                  ? 'Choose travel date'
                  : '${date!.day}/${date!.month}/${date!.year}',
            ),
            onTap: pickDate,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: pickup,
            decoration: const InputDecoration(
              labelText: 'Hotel or pickup point',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
          ),
          const SizedBox(height: 22),
          _section('2. Travelers'),
          _counter(
            'Adults (12+)',
            adults,
            (value) => setState(() => adults = value),
            min: 1,
          ),
          _counter(
            'Children (3–11)',
            children,
            (value) => setState(() => children = value),
          ),
          _counter(
            'Infants (0–2)',
            infants,
            (value) => setState(() => infants = value),
          ),
          if (widget.tour.options.isNotEmpty) ...[
            const SizedBox(height: 22),
            _section('3. Optional extras'),
            ...widget.tour.options.map(
              (option) => CheckboxListTile(
                value: selected.contains(option.id),
                onChanged: (checked) => setState(
                  () => checked == true
                      ? selected.add(option.id)
                      : selected.remove(option.id),
                ),
                title: Text(option.name),
                subtitle: Text(
                  '+\$${option.price.toStringAsFixed(2)} ${option.pricing == 'per_person' ? 'per person' : ''}',
                ),
              ),
            ),
          ],
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Estimated total',
                  style: TextStyle(color: Colors.white70),
                ),
                Text(
                  '\$${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.navy,
            ),
            onPressed: busy ? null : submit,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                busy ? 'Preparing…' : 'Review booking',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
    ),
  );
  Widget _counter(
    String title,
    int value,
    ValueChanged<int> change, {
    int min = 0,
  }) => ListTile(
    title: Text(title),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          onPressed: value > min ? () => change(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        IconButton.outlined(
          onPressed: () => change(value + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    ),
  );

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      initialDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => date = picked);
  }

  Future<void> submit() async {
    if (date == null || pickup.text.trim().isEmpty) {
      setState(() => error = 'Choose a date and pickup point.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final selection = TourSelection(
        tour: widget.tour,
        date: date!,
        pickup: pickup.text.trim(),
        adults: adults,
        children: children,
        infants: infants,
        options: widget.tour.options
            .where((item) => selected.contains(item.id))
            .toList(),
      );
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingReviewScreen(selection: selection),
          ),
        );
      }
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
