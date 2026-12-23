// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'booking_review_screen.dart';
import 'booking_message.dart';

class CustomTripScreen extends StatefulWidget {
  const CustomTripScreen({super.key});
  @override
  State<CustomTripScreen> createState() => _CustomTripScreenState();
}

class _CustomTripScreenState extends State<CustomTripScreen> {
  Map<String, dynamic> config = _fallback;
  String destination = 'cairo',
      guide = 'none',
      guideLanguage = '',
      meal = 'none',
      selectedVehicle = '';
  int adults = 1, children = 0;
  DateTime? date;
  final pickup = TextEditingController();
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController();
  final Map<String, int> visits = {};
  final Map<String, int> schools = {};
  bool loading = true, busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    pickup.dispose();
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    if (state.user != null) {
      name.text = state.user!.name;
      email.text = state.user!.email;
      phone.text = state.user!.phone;
    }
    try {
      config = await state.api.customTripConfig();
    } catch (_) {
      config = _fallback;
    }
    final loaded = destinations;
    if (loaded.isNotEmpty && !loaded.any((d) => '${d['id']}' == destination)) {
      destination = '${loaded.first['id']}';
    }
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>> get destinations =>
      (config['destinations'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
  Map<String, dynamic> get selectedDestination => destinations.firstWhere(
    (e) => e['id'] == destination,
    orElse: () => destinations.first,
  );
  List<Map<String, dynamic>> get attractions =>
      (selectedDestination['attractions'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
  List<Map<String, dynamic>> get availableSchools {
    final all = (config['schools'] as List? ?? const []).map(
      (e) => Map<String, dynamic>.from(e),
    );
    final chosen = visits.keys.toSet();
    return all.where((s) {
      final triggers = Set<String>.from(
        (s['triggers'] as List? ?? const []).map((e) => '$e'),
      );
      return triggers.intersection(chosen).isNotEmpty;
    }).toList();
  }

  String get vehicleType {
    final count = adults + children;
    final caps = Map<String, dynamic>.from(
      config['vehicle_capacity'] as Map? ??
          const {
            'sedan': 2,
            'suv': 3,
            'h1': 6,
            'hiace': 9,
            'coaster': 15,
            'bus': 30,
          },
    );
    for (final key in ['sedan', 'suv', 'h1', 'hiace', 'coaster', 'bus']) {
      if (count <= (int.tryParse('${caps[key]}') ?? 30)) return key;
    }
    return 'bus';
  }

  List<Map<String, dynamic>> get vehicles =>
      (config['vehicles_catalog'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e))
          .where((v) {
            if (v['active'] == false ||
                '${v['type']}' != vehicleType ||
                (int.tryParse('${v['capacity']}') ?? 99) < adults + children) {
              return false;
            }
            if (date == null || v['availability_managed'] != true) return true;
            final dates = (v['unavailable_dates'] as List? ?? const [])
                .map((e) => '$e')
                .toList();
            return !dates.contains(_date(date!));
          })
          .toList();
  String get vehicleId => vehicles.any((v) => '${v['id']}' == selectedVehicle)
      ? selectedVehicle
      : (vehicles.isEmpty ? vehicleType : '${vehicles.first['id']}');
  List<Map<String, dynamic>> get allGuides =>
      (config['guides_catalog'] as List? ?? const [])
          .map((e) => Map<String, dynamic>.from(e))
          .where((g) => g['active'] != false)
          .toList();
  List<String> get guideLanguages =>
      allGuides
          .expand((g) => '${g['languages'] ?? ''}'.split(RegExp(r'[,;]')))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
  List<Map<String, dynamic>> get availableGuides => allGuides.where((g) {
    final languages = '${g['languages'] ?? ''}'
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim())
        .toList();
    final cities = (g['destinations'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final dates = (g['unavailable_dates'] as List? ?? const [])
        .map((e) => '$e')
        .toList();
    final selectedDate = date == null ? '' : _date(date!);
    return (guideLanguage.isEmpty || languages.contains(guideLanguage)) &&
        (cities.isEmpty || cities.contains(destination)) &&
        (selectedDate.isEmpty || !dates.contains(selectedDate));
  }).toList();
  double get dayHours => double.tryParse('${config['day_hours'] ?? 8}') ?? 8;
  double get transferHours =>
      double.tryParse('${selectedDestination['transfer_hours'] ?? 1}') ?? 1;
  double get usedHours =>
      transferHours +
      visits.values.fold<double>(0, (a, b) => a + b) +
      schools.values.fold<double>(0, (a, b) => a + b / 60);
  Map<String, dynamic> get request => {
    'destination': destination,
    'date': date == null ? '' : _date(date!),
    'pickup': pickup.text.trim(),
    'adults': adults,
    'children': children,
    'vehicle_id': vehicleId,
    'guide_id': guide,
    'guide': guide,
    'guide_language': guideLanguage,
    'meal': meal,
    'visits': visits.entries
        .map((e) => {'id': e.key, 'hours': e.value})
        .toList(),
    'schools': schools.entries
        .map((e) => {'id': e.key, 'minutes': e.value})
        .toList(),
    'customer': {
      'name': name.text.trim(),
      'email': email.text.trim(),
      'phone': phone.text.trim(),
    },
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Egy Trip Builder')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              _intro(),
              _title('1', 'Destination & date'),
              DropdownButtonFormField<String>(
                initialValue: destination,
                decoration: const InputDecoration(
                  labelText: 'Destination',
                  prefixIcon: Icon(Icons.location_city),
                ),
                items: destinations
                    .map(
                      (d) => DropdownMenuItem(
                        value: '${d['id']}',
                        child: Text('${d['name']}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() {
                  destination = v!;
                  visits.clear();
                  schools.clear();
                  meal = 'none';
                }),
              ),
              const SizedBox(height: 10),
              ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const Icon(
                  Icons.calendar_month,
                  color: AppColors.gold,
                ),
                title: Text(
                  date == null
                      ? 'Choose travel date'
                      : '${date!.day}/${date!.month}/${date!.year}',
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pickup,
                decoration: const InputDecoration(
                  labelText: 'Hotel or pickup point',
                  prefixIcon: Icon(Icons.pin_drop_outlined),
                ),
              ),
              _title('2', 'Travelers & vehicle'),
              _counter('Adults', adults, (v) => setState(() => adults = v), 1),
              _counter(
                'Children',
                children,
                (v) => setState(() => children = v),
                0,
              ),
              _vehicleChoices(),
              _title('3', 'Places and visit duration'),
              Text(
                'A private day is ${dayHours.toStringAsFixed(dayHours % 1 == 0 ? 0 : 1)} hours including transfers. Choose 1–4 hours for every place.',
                style: const TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              ...attractions.map(_attraction),
              _timeCard(),
              if (availableSchools.isNotEmpty) ...[
                _title('4', 'Optional workshops (10–20 min)'),
                ...availableSchools.map(_school),
              ],
              _title('5', 'Licensed guide'),
              DropdownButtonFormField<String>(
                key: ValueKey(guideLanguage),
                initialValue: guideLanguage.isEmpty ? null : guideLanguage,
                decoration: const InputDecoration(
                  labelText: 'Guide language',
                  prefixIcon: Icon(Icons.translate),
                ),
                hint: const Text('Choose language first'),
                items: guideLanguages.map((language) {
                  final price = _guideLanguagePrice(language);
                  return DropdownMenuItem(
                    value: language,
                    child: Text(
                      '$language — \$${price.toStringAsFixed(0)} / group',
                    ),
                  );
                }).toList(),
                onChanged: (value) => setState(() {
                  guideLanguage = value ?? '';
                  guide = 'none';
                }),
              ),
              const SizedBox(height: 10),
              _choice('none', 'No guide', 'Continue without a guide'),
              if (guideLanguage.isNotEmpty && availableGuides.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'No guide is available for this language, destination and date.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              if (guideLanguage.isNotEmpty) ...availableGuides.map(_guideCard),
              _title('6', 'Restaurant'),
              ..._meals().map((m) => _mealChoice(m)),
              _title('7', 'Lead traveler'),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone / WhatsApp',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.navy,
                  padding: const EdgeInsets.all(17),
                ),
                onPressed: busy ? null : _quote,
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(
                  busy ? 'Calculating…' : 'Review trip & price',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
  );

  Widget _intro() => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.navy, AppColors.deepNavy],
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'YOUR DAY. YOUR WAY.',
          style: TextStyle(
            color: AppColors.gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: 7),
        Text(
          'Create a private journey around Egypt',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 7),
        Text(
          'Choose from the suitable vehicles for your group. Vehicle and guide prices are per group; meals and tickets are per person.',
          style: TextStyle(color: Colors.white70, height: 1.45),
        ),
      ],
    ),
  );
  Widget _title(String n, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 24, 2, 12),
    child: Row(
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.gold,
          child: Text(
            n,
            style: const TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppColors.navy,
          ),
        ),
      ],
    ),
  );
  Widget _counter(
    String label,
    int value,
    ValueChanged<int> change,
    int min,
  ) => Card(
    child: ListTile(
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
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
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          IconButton.outlined(
            onPressed: adults + children < 30 ? () => change(value + 1) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    ),
  );
  Widget _vehicleChoices() {
    final names = {
      'sedan': 'Sedan',
      'suv': 'SUV',
      'h1': 'H1',
      'hiace': 'HiAce',
      'coaster': 'Coaster',
      'bus': 'Bus',
    };
    if (vehicles.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          date == null
              ? 'No active ${names[vehicleType]} vehicle is configured for this group.'
              : 'No ${names[vehicleType]} vehicle is available on the selected date. Choose another date.',
          style: const TextStyle(color: Colors.white),
        ),
      );
    }
    return Column(
      children: vehicles.map((item) => _vehicleCard(item, names)).toList(),
    );
  }

  Widget _vehicleCard(Map<String, dynamic> item, Map<String, String> names) {
    final images = _images(item);
    final id = '${item['id']}',
        selected = vehicleId == id,
        special = destination == 'alexandria' || destination == 'fayoum',
        price =
            double.tryParse(
              '${special ? item['special_price'] : item['standard_price']}',
            ) ??
            0,
        dates = (item['unavailable_dates'] as List? ?? const [])
            .map((e) => '$e')
            .toList();
    return InkWell(
      onTap: () => setState(() => selectedVehicle = id),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.gold : Colors.transparent,
            width: 3,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: images.isEmpty
                  ? const SizedBox(
                      width: 92,
                      height: 78,
                      child: ColoredBox(
                        color: Color(0xFF164653),
                        child: Icon(
                          Icons.directions_car,
                          color: AppColors.gold,
                          size: 38,
                        ),
                      ),
                    )
                  : Image.network(
                      images.first,
                      width: 92,
                      height: 78,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        width: 92,
                        height: 78,
                        child: Icon(
                          Icons.directions_car,
                          color: AppColors.gold,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item['name'] ?? names[vehicleType]}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Up to ${item['capacity']} travelers • ${names[vehicleType]}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (date != null)
                    const Text(
                      'Available on selected date',
                      style: TextStyle(
                        color: Color(0xFF8EE0A8),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  if (date == null && dates.isNotEmpty)
                    Text(
                      '${dates.length} unavailable date${dates.length == 1 ? '' : 's'}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  Text(
                    '\$${price.toStringAsFixed(0)} / group',
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showDetails(item, isGuide: false),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                    ),
                    child: Text('View ${images.length} photos & details'),
                  ),
                ],
              ),
            ),
            Radio<String>(
              value: id,
              groupValue: vehicleId,
              onChanged: (v) => setState(() => selectedVehicle = v!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _attraction(Map<String, dynamic> a) {
    final id = '${a['id']}', checked = visits.containsKey(id);
    return Card(
      child: Column(
        children: [
          CheckboxListTile(
            value: checked,
            title: Text(
              '${a['name']}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              'Ticket: ${double.tryParse('${a['ticket_price'] ?? 0}') == 0 ? 'Set by administration' : '\$${a['ticket_price']} per person'}',
            ),
            onChanged: (v) {
              if (v == true && visits.length >= 3) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('You can choose a maximum of 3 places.'),
                  ),
                );
                return;
              }
              setState(() {
                if (v == true) {
                  visits[id] = 1;
                } else {
                  visits.remove(id);
                }
              });
            },
          ),
          if (checked)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: DropdownButtonFormField<int>(
                initialValue: visits[id],
                decoration: const InputDecoration(labelText: 'Visit duration'),
                items: [1, 2, 3, 4]
                    .map(
                      (h) => DropdownMenuItem(
                        value: h,
                        child: Text('$h hour${h == 1 ? '' : 's'}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => visits[id] = v!),
              ),
            ),
        ],
      ),
    );
  }

  Widget _timeCard() => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: usedHours > dayHours
          ? Colors.red.shade50
          : const Color(0xFFFFF5D9),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Icon(
          usedHours > dayHours ? Icons.error_outline : Icons.schedule,
          color: usedHours > dayHours ? Colors.red : AppColors.gold,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${usedHours.toStringAsFixed(1)} of ${dayHours.toStringAsFixed(1)} hours used (${transferHours.toStringAsFixed(1)}h reserved for transfers)${usedHours > dayHours ? ' — reduce visit duration.' : ''}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: usedHours > dayHours ? Colors.red : AppColors.navy,
            ),
          ),
        ),
      ],
    ),
  );
  Widget _school(Map<String, dynamic> s) {
    final id = '${s['id']}', checked = schools.containsKey(id);
    return Card(
      child: Column(
        children: [
          CheckboxListTile(
            value: checked,
            title: Text(
              '${s['name']}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Choose 10, 15 or 20 minutes'),
            onChanged: (v) => setState(() {
              if (v == true) {
                schools[id] = 10;
              } else {
                schools.remove(id);
              }
            }),
          ),
          if (checked)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: DropdownButtonFormField<int>(
                initialValue: schools[id],
                decoration: const InputDecoration(
                  labelText: 'Workshop duration',
                ),
                items: [10, 15, 20]
                    .map(
                      (m) =>
                          DropdownMenuItem(value: m, child: Text('$m minutes')),
                    )
                    .toList(),
                onChanged: (v) => setState(() => schools[id] = v!),
              ),
            ),
        ],
      ),
    );
  }

  Widget _choice(String value, String title, String subtitle) => Card(
    color: guide == value ? AppColors.gold.withValues(alpha: .13) : null,
    child: RadioListTile<String>(
      value: value,
      groupValue: guide,
      onChanged: (v) => setState(() => guide = v!),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      activeColor: AppColors.gold,
    ),
  );
  Widget _guideCard(Map<String, dynamic> item) {
    final id = '${item['id']}',
        images = _images(item),
        price =
            double.tryParse(
              '${item['price'] ?? _guideLanguagePrice(guideLanguage)}',
            ) ??
            0;
    return Card(
      color: guide == id ? AppColors.gold.withValues(alpha: .13) : null,
      child: InkWell(
        onTap: () => _showDetails(item, isGuide: true),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: images.isEmpty
                    ? const SizedBox(
                        width: 76,
                        height: 76,
                        child: ColoredBox(
                          color: Color(0xFFE8ECEC),
                          child: Icon(
                            Icons.person,
                            color: AppColors.navy,
                            size: 36,
                          ),
                        ),
                      )
                    : Image.network(
                        images.first,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox(
                          width: 76,
                          height: 76,
                          child: Icon(Icons.person),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item['name']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          '\$${price.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Color(0xFF9B6A00),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${item['languages'] ?? ''}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'View profile, photos & reviews',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Radio<String>(
                value: id,
                groupValue: guide,
                onChanged: (v) => setState(() => guide = v!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _guideLanguagePrice(String language) {
    for (final row in (config['guide_language_prices'] as List? ?? const [])) {
      final item = Map<String, dynamic>.from(row);
      if (item['active'] != false &&
          '${item['language']}'.toLowerCase() == language.toLowerCase()) {
        return double.tryParse('${item['price']}') ?? 0;
      }
    }
    return 0;
  }

  List<String> _images(Map<String, dynamic>? item) {
    if (item == null) return const [];
    final gallery = item['images'];
    final raw = gallery is List
        ? gallery
        : (item['image'] == null
              ? const <dynamic>[]
              : <dynamic>[item['image']]);
    return raw.map((e) => '$e').where((e) => e.isNotEmpty).toList();
  }

  Future<void> _showDetails(
    Map<String, dynamic> item, {
    required bool isGuide,
  }) async {
    final images = _images(item),
        reviews = (item['review_images'] as List? ?? const [])
            .map((e) => '$e')
            .where((e) => e.isNotEmpty)
            .toList();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFAF6ED),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .86,
        maxChildSize: .96,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${item['name'] ?? ''}',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                color: AppColors.navy,
              ),
            ),
            if (images.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 230,
                child: PageView.builder(
                  itemCount: images.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.network(
                        images[i],
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(
                          color: Color(0xFFE8ECEC),
                          child: Icon(Icons.image_not_supported),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if ('${item['bio'] ?? item['description'] ?? ''}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 15),
                child: Text(
                  '${item['bio'] ?? item['description']}',
                  style: const TextStyle(height: 1.5),
                ),
              ),
            if (isGuide) ...[
              const SizedBox(height: 12),
              Text(
                'Languages: ${item['languages'] ?? ''}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if ((int.tryParse('${item['experience']}') ?? 0) > 0)
                Text('Experience: ${item['experience']} years'),
            ],
            if (reviews.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                'Customer reviews (${reviews.length})',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: reviews.length,
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    reviews[i],
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const ColoredBox(
                      color: Colors.white,
                      child: Icon(Icons.broken_image),
                    ),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: FilledButton(
                onPressed: () {
                  setState(() {
                    if (isGuide) {
                      guide = '${item['id']}';
                    } else {
                      selectedVehicle = '${item['id']}';
                    }
                  });
                  Navigator.pop(sheetContext);
                },
                child: Text(
                  isGuide ? 'Select this guide' : 'Select this vehicle',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _meals() {
    final all = (config['meals'] as List? ?? const []).map(
      (e) => Map<String, dynamic>.from(e),
    );
    return all.where((m) {
      final places = List<String>.from(m['destinations'] as List? ?? const []);
      return places.isEmpty || places.contains(destination);
    }).toList();
  }

  Widget _mealChoice(Map<String, dynamic> m) {
    final id = '${m['id']}', price = double.tryParse('${m['price']}') ?? 0;
    return Card(
      color: meal == id ? AppColors.gold.withValues(alpha: .13) : null,
      child: RadioListTile<String>(
        value: id,
        groupValue: meal,
        onChanged: (v) => setState(() => meal = v!),
        title: Text(
          '${m['name']}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          price == 0
              ? 'Not included'
              : '\$${price.toStringAsFixed(0)} per person • Drinks not included',
        ),
        activeColor: AppColors.gold,
      ),
    );
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      initialDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d != null) {
      setState(() {
        date = d;
        guide = 'none';
        selectedVehicle = '';
      });
    }
  }

  Future<void> _quote() async {
    if (date == null ||
        pickup.text.trim().isEmpty ||
        visits.isEmpty ||
        name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        phone.text.trim().isEmpty) {
      setState(
        () => error = 'Complete the date, pickup, at least one place and traveler details.',
      );
      return;
    }
    if (vehicles.isEmpty) {
      setState(
        () => error = 'No suitable vehicle is available on the selected date. Choose another date.',
      );
      return;
    }
    if (usedHours > dayHours) {
      setState(
        () => error = 'The selected visits exceed the private-day duration.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final selectedTrip = request;
      final quote = await context.read<AppState>().api.customTripQuote(
        selectedTrip,
      );
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                CustomTripReviewScreen(request: selectedTrip, quote: quote),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error =
              'Install/update the Custom Trip Builder plugin, then try again.\n$e',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class CustomTripReviewScreen extends StatefulWidget {
  final Map<String, dynamic> request, quote;
  const CustomTripReviewScreen({
    super.key,
    required this.request,
    required this.quote,
  });
  @override
  State<CustomTripReviewScreen> createState() => _CustomTripReviewScreenState();
}

class _CustomTripReviewScreenState extends State<CustomTripReviewScreen> {
  String? error;
  bool accepted = false, busy = false;
  @override
  Widget build(BuildContext context) {
    final lines = (widget.quote['lines'] as List? ?? const []).map(
      (e) => Map<String, dynamic>.from(e),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Review your custom trip')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.quote['destination_name'] ?? ''}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${widget.quote['vehicle_name'] ?? ''} • ${widget.request['adults']} adults • ${widget.request['children']} children',
                  style: const TextStyle(color: Colors.white70),
                ),
                const Divider(color: Colors.white24, height: 26),
                ...lines.map(
                  (l) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l['label']}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                        Text(
                          '\$${l['amount']}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(color: Colors.white24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'TOTAL',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '\$${widget.quote['total']}',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Payment method',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const CashMethodCard(),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: accepted,
            onChanged: (v) => setState(() => accepted = v == true),
            title: const Text('I agree to the Cancellation & Refund Policy'),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 10),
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
        ],
      ),
    );
  }

  Future<void> _pay() async {
    if (busy) return;
    if (!accepted) {
      setState(() => error = 'Accept the refund policy first.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final payload = Map<String, dynamic>.from(widget.request)
        ..addAll({'accepted_refund_policy': true});
      final session = await context.read<AppState>().api.customTripCheckout(
        payload,
      );
      if (!mounted) return;
      await Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => CashBookingResult(
            bookingNumber: session.bookingNumber,
            details: BookingMessage.custom(widget.request, widget.quote),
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

const Map<String, dynamic> _fallback = {
  'destinations': [
    {
      'id': 'cairo',
      'name': 'Cairo & Giza',
      'attractions': [
        {'id': 'pyramids', 'name': 'Giza Pyramids & Sphinx', 'ticket_price': 0},
        {'id': 'gem', 'name': 'Grand Egyptian Museum', 'ticket_price': 0},
        {'id': 'egyptian_museum', 'name': 'Egyptian Museum', 'ticket_price': 0},
        {
          'id': 'nmec',
          'name': 'National Museum of Egyptian Civilization',
          'ticket_price': 0,
        },
        {'id': 'saqqara', 'name': 'Saqqara', 'ticket_price': 0},
        {'id': 'memphis', 'name': 'Memphis', 'ticket_price': 0},
        {'id': 'dahshur', 'name': 'Dahshur', 'ticket_price': 0},
        {'id': 'citadel', 'name': 'Cairo Citadel', 'ticket_price': 0},
        {'id': 'islamic_cairo', 'name': 'Islamic Cairo', 'ticket_price': 0},
        {'id': 'coptic_cairo', 'name': 'Coptic Cairo', 'ticket_price': 0},
        {'id': 'khan_khalili', 'name': 'Khan El Khalili', 'ticket_price': 0},
        {'id': 'felucca_cairo', 'name': 'Nile Felucca', 'ticket_price': 0},
      ],
    },
    {
      'id': 'luxor',
      'name': 'Luxor',
      'attractions': [
        {'id': 'karnak', 'name': 'Karnak Temple', 'ticket_price': 0},
        {'id': 'luxor_temple', 'name': 'Luxor Temple', 'ticket_price': 0},
        {
          'id': 'valley_kings',
          'name': 'Valley of the Kings',
          'ticket_price': 0,
        },
        {'id': 'hatshepsut', 'name': 'Hatshepsut Temple', 'ticket_price': 0},
        {'id': 'colossi', 'name': 'Colossi of Memnon', 'ticket_price': 0},
        {
          'id': 'valley_queens',
          'name': 'Valley of the Queens',
          'ticket_price': 0,
        },
        {'id': 'medinet_habu', 'name': 'Medinet Habu', 'ticket_price': 0},
      ],
    },
    {
      'id': 'aswan',
      'name': 'Aswan',
      'attractions': [
        {'id': 'philae', 'name': 'Philae Temple', 'ticket_price': 0},
        {'id': 'high_dam', 'name': 'Aswan High Dam', 'ticket_price': 0},
        {
          'id': 'unfinished_obelisk',
          'name': 'Unfinished Obelisk',
          'ticket_price': 0,
        },
        {'id': 'nubian_village', 'name': 'Nubian Village', 'ticket_price': 0},
        {'id': 'felucca_aswan', 'name': 'Aswan Felucca', 'ticket_price': 0},
        {
          'id': 'botanical_garden',
          'name': 'Botanical Garden',
          'ticket_price': 0,
        },
        {'id': 'kalabsha', 'name': 'Kalabsha Temple', 'ticket_price': 0},
      ],
    },
    {
      'id': 'abu_simbel',
      'name': 'Abu Simbel',
      'attractions': [
        {
          'id': 'abu_simbel_temples',
          'name': 'Abu Simbel Temples',
          'ticket_price': 0,
        },
      ],
    },
    {
      'id': 'alexandria',
      'name': 'Alexandria',
      'attractions': [
        {'id': 'citadel_alex', 'name': 'Qaitbay Citadel', 'ticket_price': 0},
        {
          'id': 'library_alex',
          'name': 'Bibliotheca Alexandrina',
          'ticket_price': 0,
        },
        {
          'id': 'catacombs',
          'name': 'Catacombs of Kom El Shoqafa',
          'ticket_price': 0,
        },
        {'id': 'pompey', 'name': 'Pompey’s Pillar', 'ticket_price': 0},
        {'id': 'montaza', 'name': 'Montaza Gardens', 'ticket_price': 0},
        {'id': 'roman_theatre', 'name': 'Roman Theatre', 'ticket_price': 0},
        {
          'id': 'morsi_abulabbas',
          'name': 'Abu al-Abbas al-Mursi Mosque',
          'ticket_price': 0,
        },
      ],
    },
    {
      'id': 'fayoum',
      'name': 'Fayoum',
      'attractions': [
        {'id': 'wadi_rayan', 'name': 'Wadi El Rayan', 'ticket_price': 0},
        {'id': 'wadi_hitan', 'name': 'Wadi El Hitan', 'ticket_price': 0},
        {'id': 'tunis_village', 'name': 'Tunis Village', 'ticket_price': 0},
        {'id': 'qarun_lake', 'name': 'Lake Qarun', 'ticket_price': 0},
        {'id': 'magic_lake', 'name': 'Magic Lake', 'ticket_price': 0},
        {'id': 'mudawara', 'name': 'Mudawara Mountain', 'ticket_price': 0},
        {'id': 'pottery', 'name': 'Tunis Pottery Workshops', 'ticket_price': 0},
      ],
    },
  ],
  'schools': [
    {
      'id': 'carpet',
      'name': 'Carpet School',
      'triggers': ['saqqara'],
    },
    {
      'id': 'papyrus',
      'name': 'Papyrus School',
      'triggers': [
        'pyramids',
        'citadel',
        'karnak',
        'luxor_temple',
        'valley_kings',
        'hatshepsut',
        'colossi',
        'valley_queens',
        'medinet_habu',
      ],
    },
    {
      'id': 'perfume',
      'name': 'Perfume School',
      'triggers': ['pyramids', 'citadel'],
    },
    {
      'id': 'cotton',
      'name': 'Cotton School',
      'triggers': [
        'pyramids',
        'citadel',
        'karnak',
        'luxor_temple',
        'valley_kings',
        'hatshepsut',
        'colossi',
        'valley_queens',
        'medinet_habu',
      ],
    },
    {
      'id': 'spices',
      'name': 'Spice School',
      'triggers': [
        'pyramids',
        'citadel',
        'philae',
        'high_dam',
        'unfinished_obelisk',
        'nubian_village',
        'felucca_aswan',
        'botanical_garden',
        'kalabsha',
      ],
    },
    {
      'id': 'alabaster',
      'name': 'Alabaster Factory',
      'triggers': [
        'pyramids',
        'karnak',
        'luxor_temple',
        'valley_kings',
        'hatshepsut',
        'colossi',
        'valley_queens',
        'medinet_habu',
      ],
    },
  ],
  'meals': [
    {'id': 'none', 'name': 'No meal', 'price': 0, 'destinations': []},
    {'id': 'buffet', 'name': 'Open buffet', 'price': 15, 'destinations': []},
    {'id': 'koshary', 'name': 'Koshary', 'price': 15, 'destinations': []},
    {'id': 'set_menu', 'name': 'Set menu', 'price': 15, 'destinations': []},
    {'id': 'hawawshi', 'name': 'Hawawshi', 'price': 15, 'destinations': []},
    {'id': 'shawarma', 'name': 'Shawarma', 'price': 15, 'destinations': []},
    {
      'id': 'rural',
      'name': 'Egyptian rural lunch',
      'price': 25,
      'destinations': [],
    },
    {
      'id': 'fish',
      'name': 'Alexandria fish restaurant',
      'price': 15,
      'destinations': ['alexandria'],
    },
    {
      'id': 'bedouin',
      'name': 'Bedouin breakfast & lunch',
      'price': 25,
      'destinations': ['fayoum'],
    },
  ],
};
