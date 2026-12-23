import 'account_privacy.dart';

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'unavailable_dates_calendar.dart';

class VehiclePartnerRegistrationScreen extends StatefulWidget {
  const VehiclePartnerRegistrationScreen({super.key});
  @override
  State<VehiclePartnerRegistrationScreen> createState() =>
      _VehiclePartnerRegistrationScreenState();
}

class _VehiclePartnerRegistrationScreenState
    extends State<VehiclePartnerRegistrationScreen> {
  final name = TextEditingController(),
      business = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  String? identity, message;
  bool terms = false, busy = false;
  @override
  void dispose() {
    for (final c in [name, business, email, password, confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Vehicle partner registration')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Your application, photos and identity documents are submitted to Egy Excursions for partner verification. Only upload material you have permission to share.',
        ),
        const PrivacyLink(),
        _partnerHero(
          'VEHICLE PARTNERS',
          'Work with Egy Excursions',
          'Create one secure account and add multiple vehicles. The administration sets all customer prices.',
        ),
        const SizedBox(height: 20),
        _field(name, 'Full name *'),
        _field(business, 'Business name (optional)'),
        _field(email, 'Email address *', type: TextInputType.emailAddress),
        _field(password, 'Password (8+ characters) *', secret: true),
        _field(confirm, 'Confirm password *', secret: true),
        Card(
          child: ListTile(
            onTap: _pickDocument,
            leading: const Icon(Icons.badge_outlined, color: AppColors.gold),
            title: const Text('Identity document *'),
            subtitle: Text(
              identity == null
                  ? 'JPG, PNG, WebP or PDF — up to 5 MB'
                  : 'Document selected',
            ),
            trailing: const Icon(Icons.upload_file),
          ),
        ),
        CheckboxListTile(
          value: terms,
          onChanged: (v) => setState(() => terms = v ?? false),
          title: const Text(
            'I confirm the information is correct and accept the partner terms.',
          ),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              message!,
              style: TextStyle(
                color: message!.startsWith('Partner')
                    ? Colors.green
                    : Colors.red,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        FilledButton.icon(
          onPressed: busy ? null : _submit,
          icon: const Icon(Icons.send),
          label: Padding(
            padding: const EdgeInsets.all(15),
            child: Text(busy ? 'Submitting…' : 'Create partner account'),
          ),
        ),
      ],
    ),
  );
  Widget _field(
    TextEditingController c,
    String label, {
    bool secret = false,
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      obscureText: secret,
      keyboardType: type,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Future<void> _pickDocument() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (mounted && r?.files.single.path != null) {
      setState(() => identity = r!.files.single.path);
    }
  }

  Future<void> _submit() async {
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 8 ||
        password.text != confirm.text ||
        identity == null ||
        !terms) {
      setState(
        () => message = 'Complete the required fields, document and terms.',
      );
      return;
    }
    final state = context.read<AppState>();
    final partnerEmail = email.text.trim();
    final partnerPassword = password.text;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await state.api.registerVehiclePartner({
        'name': name.text.trim(),
        'business': business.text.trim(),
        'email': partnerEmail,
        'password': partnerPassword,
        'password_confirm': confirm.text,
        'terms': '1',
        'website': '',
      }, identity!);
      await state.signOut();
      await state.signIn(partnerEmail, partnerPassword);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const VehiclePartnerDashboardScreen(),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class VehiclePartnerDashboardScreen extends StatefulWidget {
  const VehiclePartnerDashboardScreen({super.key});
  @override
  State<VehiclePartnerDashboardScreen> createState() =>
      _VehiclePartnerDashboardScreenState();
}

class _VehiclePartnerDashboardScreenState
    extends State<VehiclePartnerDashboardScreen> {
  Map<String, dynamic>? profile;
  bool busy = false;
  String? message;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => busy = true);
    try {
      profile = await context.read<AppState>().api.vehiclePartnerProfile();
      message = null;
    } catch (e) {
      message = '$e';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = (profile?['vehicles'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    return Scaffold(
      key: const ValueKey('vehicle-partner-dashboard-scaffold'),
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: const Text('Vehicle partner dashboard'),
        actions: [
          const PartnerAccountMenu(),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: profile == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Add vehicle'),
            ),
      body: busy && profile == null
          ? const Center(child: CircularProgressIndicator())
          : profile == null
          ? Center(child: Text(message ?? 'Unable to load dashboard.'))
          : ListView(
              key: const ValueKey('vehicle-partner-dashboard-list'),
              padding: const EdgeInsets.all(18),
              children: [
                _partnerHero(
                  (profile!['status'] ?? 'pending').toString().toUpperCase(),
                  'Welcome, ${profile!['name']}',
                  'Manage your vehicle photos and availability. Prices remain private and are controlled by administration.',
                ),
                const SizedBox(height: 18),
                if (vehicles.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Text(
                        'No vehicles yet. Tap “Add vehicle” to submit your first one.',
                      ),
                    ),
                  ),
                for (final vehicle in vehicles) _vehicleCard(vehicle),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _changePassword,
                  icon: const Icon(Icons.lock_reset),
                  label: const Text('Change password'),
                ),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      message!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
    );
  }

  Widget _vehicleCard(Map<String, dynamic> v) {
    final images = List<String>.from(v['images'] as List? ?? const []),
        dates = List<String>.from(v['unavailable_dates'] as List? ?? const []);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _vehicleGallery(images),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${v['name']}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(v['active'] == true ? 'Approved' : 'Pending'),
                    ),
                  ],
                ),
                Text(
                  '${(v['type'] ?? '').toString().toUpperCase()} • up to ${v['capacity']} travelers • ${images.length} photos',
                ),
                const SizedBox(height: 6),
                Text(
                  dates.isEmpty
                      ? 'Available every day'
                      : '${dates.length} unavailable day${dates.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    TextButton.icon(
                      onPressed: () => _edit(v),
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                    TextButton.icon(
                      onPressed: () => _availability(v),
                      icon: const Icon(Icons.event_busy),
                      label: const Text('Unavailable days'),
                    ),
                    TextButton.icon(
                      onPressed: () => _delete(v),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _vehicleGallery(List<String> images) {
    if (images.isEmpty) return _vehicleImagePlaceholder('No vehicle photos');
    return SizedBox(
      height: 190,
      child: PageView.builder(
        itemCount: images.length,
        itemBuilder: (context, index) => Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              images[index],
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const ColoredBox(
                      color: Color(0xFFE9E2D5),
                      child: Center(child: CircularProgressIndicator()),
                    ),
              errorBuilder: (context, error, stack) =>
                  _vehicleImagePlaceholder('Photo unavailable'),
            ),
            if (images.length > 1)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${index + 1}/${images.length}',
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
  }

  Widget _vehicleImagePlaceholder(String label) => ColoredBox(
    color: const Color(0xFFE9E2D5),
    child: SizedBox(
      height: 190,
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.directions_car_filled,
            size: 58,
            color: AppColors.navy,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
  Future<void> _edit([Map<String, dynamic>? vehicle]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VehicleEditorScreen(
          vehicle: vehicle,
          types: (profile?['types'] as List? ?? const [])
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _availability(Map<String, dynamic> v) async {
    final dates = Set<String>.from(v['unavailable_dates'] as List? ?? const []);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (page) => StatefulBuilder(
          builder: (context, setLocal) => Scaffold(
            appBar: AppBar(title: Text('${v['name']} unavailable days')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                UnavailableDatesCalendar(
                  selectedDates: dates,
                  onChanged: (value) => setLocal(() {
                    dates
                      ..clear()
                      ..addAll(value);
                  }),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    try {
                      await context
                          .read<AppState>()
                          .api
                          .saveVehicleAvailability(
                            '${v['id']}',
                            dates.toList(),
                          );
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      if (mounted) setState(() => message = '$e');
                    }
                  },
                  icon: const Icon(Icons.save),
                  label: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('Save unavailable dates'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _delete(Map<String, dynamic> v) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete vehicle?'),
        content: Text('Delete ${v['name']} permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (yes == true) {
      try {
        message = await context.read<AppState>().api.deleteVehicle(
          '${v['id']}',
        );
        await _load();
      } catch (e) {
        setState(() => message = '$e');
      }
    }
  }

  Future<void> _changePassword() async {
    final current = TextEditingController(),
        next = TextEditingController(),
        confirm = TextEditingController();
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Change password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: current,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
            TextField(
              controller: next,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
            ),
            TextField(
              controller: confirm,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm password'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                message = await context
                    .read<AppState>()
                    .api
                    .changeVehiclePassword(
                      current.text,
                      next.text,
                      confirm.text,
                    );
                if (d.mounted) Navigator.pop(d);
                if (!mounted) return;
                await context.read<AppState>().signOut();
              } catch (e) {
                if (mounted) setState(() => message = '$e');
              }
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

class VehicleEditorScreen extends StatefulWidget {
  final Map<String, dynamic>? vehicle;
  final List<Map<String, dynamic>> types;
  const VehicleEditorScreen({super.key, this.vehicle, required this.types});
  @override
  State<VehicleEditorScreen> createState() => _VehicleEditorScreenState();
}

class _VehicleEditorScreenState extends State<VehicleEditorScreen> {
  final name = TextEditingController(),
      capacity = TextEditingController(),
      year = TextEditingController(),
      plate = TextEditingController(),
      description = TextEditingController();
  String type = 'sedan';
  final dates = <String>{}, removed = <String>{};
  List<XFile> photos = [];
  bool busy = false;
  String? message;
  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    if (v != null) {
      name.text = '${v['name'] ?? ''}';
      capacity.text = '${v['capacity'] ?? ''}';
      year.text = '${v['year'] ?? ''}';
      plate.text = '${v['plate_number'] ?? ''}';
      description.text = '${v['description'] ?? ''}';
      type = '${v['type'] ?? 'sedan'}';
      dates.addAll(
        List<String>.from(v['unavailable_dates'] as List? ?? const []),
      );
    }
  }

  @override
  void dispose() {
    for (final c in [name, capacity, year, plate, description]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = List<String>.from(
      widget.vehicle?['images'] as List? ?? const [],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vehicle == null ? 'Add vehicle' : 'Edit vehicle'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _field(name, 'Vehicle name / model *'),
          DropdownButtonFormField(
            initialValue: type,
            items: widget.types
                .map(
                  (t) => DropdownMenuItem(
                    value: '${t['id']}',
                    child: Text('${t['name']}'),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => type = v ?? 'sedan'),
            decoration: const InputDecoration(labelText: 'Vehicle category'),
          ),
          const SizedBox(height: 12),
          _field(capacity, 'Passenger capacity *', number: true),
          _field(year, 'Model year', number: true),
          _field(plate, 'Plate number'),
          _field(description, 'Vehicle description', lines: 4),
          const Text(
            'Vehicle photos',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          if (existing.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: existing
                  .map(
                    (url) => Stack(
                      children: [
                        Image.network(
                          url,
                          width: 92,
                          height: 76,
                          fit: BoxFit.cover,
                          color: removed.contains(url) ? Colors.black54 : null,
                          colorBlendMode: BlendMode.darken,
                        ),
                        Positioned(
                          right: 0,
                          child: IconButton.filledTonal(
                            onPressed: () => setState(
                              () => removed.contains(url)
                                  ? removed.remove(url)
                                  : removed.add(url),
                            ),
                            icon: Icon(
                              removed.contains(url)
                                  ? Icons.undo
                                  : Icons.delete_outline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          if (photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: photos
                    .asMap()
                    .entries
                    .map(
                      (entry) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(entry.value.path),
                              width: 92,
                              height: 76,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: IconButton.filledTonal(
                              onPressed: () =>
                                  setState(() => photos.removeAt(entry.key)),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          Card(
            child: ListTile(
              onTap: _pickPhotos,
              leading: const Icon(
                Icons.add_photo_alternate,
                color: AppColors.gold,
              ),
              title: const Text('Add multiple photos'),
              subtitle: Text(
                photos.isEmpty
                    ? 'JPG or PNG — the app will optimize large photos'
                    : '${photos.length} new photo(s) ready to upload',
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Unavailable dates',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          UnavailableDatesCalendar(
            selectedDates: dates,
            onChanged: (value) => setState(() {
              dates
                ..clear()
                ..addAll(value);
            }),
          ),
          const SizedBox(height: 16),
          if (message != null)
            Text(message!, style: const TextStyle(color: Colors.red)),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Text(busy ? 'Saving…' : 'Save and send for approval'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool number = false,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      maxLines: lines,
      keyboardType: number ? TextInputType.number : null,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(
      requestFullMetadata: false,
      imageQuality: 75,
      maxWidth: 1600,
      maxHeight: 1600,
      limit: 12,
    );
    if (mounted && picked.isNotEmpty) {
      setState(() {
        photos = picked;
        message = null;
      });
    }
  }

  Future<void> _save() async {
    if (name.text.trim().isEmpty ||
        int.tryParse(capacity.text) == null ||
        ((widget.vehicle?['images'] as List? ?? const []).length -
                removed.length +
                photos.length) <
            1) {
      setState(() => message = 'Add vehicle details and at least one photo.');
      return;
    }
    setState(() => busy = true);
    try {
      await context.read<AppState>().api.saveVehicle({
        'id': '${widget.vehicle?['id'] ?? ''}',
        'name': name.text.trim(),
        'type': type,
        'capacity': capacity.text,
        'year': year.text,
        'plate_number': plate.text.trim(),
        'description': description.text.trim(),
        'unavailable_dates': jsonEncode(dates.toList()),
        'remove_images': jsonEncode(removed.toList()),
      }, photos.map((x) => x.path).toList());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

Widget _partnerHero(String eyebrow, String title, String subtitle) => Container(
  padding: const EdgeInsets.all(22),
  decoration: BoxDecoration(
    gradient: const LinearGradient(
      colors: [AppColors.navy, AppColors.deepNavy],
    ),
    borderRadius: BorderRadius.circular(24),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: const TextStyle(
          color: AppColors.gold,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 25,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: const TextStyle(color: Colors.white70, height: 1.4),
      ),
    ],
  ),
);
