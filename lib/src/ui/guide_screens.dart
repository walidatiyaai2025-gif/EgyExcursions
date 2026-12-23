import 'account_privacy.dart';

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'unavailable_dates_calendar.dart';

class GuideRegistrationScreen extends StatefulWidget {
  const GuideRegistrationScreen({super.key});
  @override
  State<GuideRegistrationScreen> createState() =>
      _GuideRegistrationScreenState();
}

class _GuideRegistrationScreenState extends State<GuideRegistrationScreen> {
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      experience = TextEditingController(),
      bio = TextEditingController();
  Map<String, dynamic>? options;
  final languages = <String>{}, destinations = <String>{}, dates = <String>{};
  List<XFile> photos = [], reviews = [];
  String? identity, license, message;
  bool busy = false, terms = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [name, email, password, confirm, experience, bio]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      options = await context.read<AppState>().api.guideOptions();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final langs = List<String>.from(options?['languages'] as List? ?? const []),
        dests = (options?['destinations'] as List? ?? const []).map(
          (e) => Map<String, dynamic>.from(e),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Join our guide team')),
      body: options == null && message == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'Your application, photos and identity documents are submitted to Egy Excursions for partner verification. Only upload material you have permission to share.',
                ),
                const PrivacyLink(),
                _hero(
                  'GUIDE APPLICATION',
                  'Build your professional guide profile',
                  'Your private documents are visible only to the administration.',
                ),
                _title('Account information'),
                _field(name, 'Full name'),
                _field(
                  email,
                  'Email address',
                  type: TextInputType.emailAddress,
                ),
                _field(password, 'Password (8+ characters)', secret: true),
                _field(confirm, 'Confirm password', secret: true),
                _field(
                  experience,
                  'Years of experience',
                  type: TextInputType.number,
                ),
                _field(bio, 'Professional biography', lines: 5),
                _title('Languages you speak'),
                _checks(langs, languages, (x) => x),
                _title('Destinations where you work'),
                _checks(
                  dests,
                  destinations,
                  (x) => '${x['id']}',
                  label: (x) => '${x['name']}',
                ),
                _title('Initial unavailable dates'),
                UnavailableDatesCalendar(
                  selectedDates: dates,
                  onChanged: (value) => setState(() {
                    dates
                      ..clear()
                      ..addAll(value);
                  }),
                ),
                _title('Photos and documents'),
                _picker(
                  'Personal and work photos *',
                  photos.length,
                  'Choose photos',
                  () => _pickImages(false),
                ),
                _picker(
                  'Customer review photos',
                  reviews.length,
                  'Choose review photos',
                  () => _pickImages(true),
                ),
                _picker(
                  'Identity document *',
                  identity == null ? 0 : 1,
                  'Choose ID document',
                  () => _pickDoc(true),
                ),
                _picker(
                  'Tour guide licence *',
                  license == null ? 0 : 1,
                  'Choose licence',
                  () => _pickDoc(false),
                ),
                CheckboxListTile(
                  value: terms,
                  onChanged: (value) => setState(() => terms = value ?? false),
                  title: const Text(
                    'I confirm the information is correct and accept the guide terms.',
                  ),
                ),
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      message!,
                      style: TextStyle(
                        color: message!.startsWith('Application')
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
                    child: Text(
                      busy ? 'Submitting…' : 'Submit guide application',
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool secret = false,
    int lines = 1,
    TextInputType? type,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      obscureText: secret,
      maxLines: secret ? 1 : lines,
      keyboardType: type,
      decoration: InputDecoration(labelText: label),
    ),
  );
  Widget _title(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: AppColors.navy,
      ),
    ),
  );
  Widget _checks(
    Iterable items,
    Set<String> selected,
    String Function(dynamic) value, {
    String Function(dynamic)? label,
  }) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: items.map((item) {
      final v = value(item);
      return FilterChip(
        label: Text(label?.call(item) ?? '$item'),
        selected: selected.contains(v),
        onSelected: (yes) =>
            setState(() => yes ? selected.add(v) : selected.remove(v)),
      );
    }).toList(),
  );
  Widget _picker(String title, int count, String action, VoidCallback tap) =>
      Card(
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: AppColors.navy,
            child: Icon(Icons.upload_file, color: AppColors.gold),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            count == 0 ? 'No file selected' : '$count file(s) selected',
          ),
          trailing: TextButton(onPressed: tap, child: Text(action)),
        ),
      );
  Future<void> _pickImages(bool review) async {
    final files = await ImagePicker().pickMultiImage(
      requestFullMetadata: false,
      imageQuality: 88,
      limit: 10,
    );
    if (mounted && files.isNotEmpty) {
      setState(() => review ? reviews = files : photos = files);
    }
  }

  Future<void> _pickDoc(bool id) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    final path = result?.files.single.path;
    if (mounted && path != null) {
      setState(() => id ? identity = path : license = path);
    }
  }

  Future<void> _submit() async {
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 8 ||
        password.text != confirm.text ||
        bio.text.trim().isEmpty ||
        languages.isEmpty ||
        destinations.isEmpty ||
        photos.isEmpty ||
        identity == null ||
        license == null ||
        !terms) {
      setState(
        () => message = 'Complete all required fields, terms, photos and private documents.',
      );
      return;
    }
    final state = context.read<AppState>();
    final guideEmail = email.text.trim();
    final guidePassword = password.text;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await state.api.registerGuide(
        {
          'full_name': name.text.trim(),
          'email': guideEmail,
          'password': guidePassword,
          'password_confirm': confirm.text,
          'experience': experience.text,
          'bio': bio.text.trim(),
          'languages': jsonEncode(languages.toList()),
          'destinations': jsonEncode(destinations.toList()),
          'unavailable_dates': jsonEncode(dates.toList()),
          'terms': '1',
          'website': '',
        },
        {
          'guide_photos': photos.map((x) => x.path).toList(),
          'guide_review_photos': reviews.map((x) => x.path).toList(),
          'identity_document': [identity!],
          'guide_license': [license!],
        },
      );
      await state.signOut();
      await state.signIn(guideEmail, guidePassword);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const GuideDashboardScreen()),
      );
    } catch (e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class GuideDashboardScreen extends StatefulWidget {
  const GuideDashboardScreen({super.key});
  @override
  State<GuideDashboardScreen> createState() => _GuideDashboardScreenState();
}

class _GuideDashboardScreenState extends State<GuideDashboardScreen> {
  Map<String, dynamic>? profile;
  final fullName = TextEditingController(),
      bio = TextEditingController(),
      languages = <String>{},
      destinations = <String>{},
      dates = <String>{},
      removeImages = <String>{},
      removeReviews = <String>{};
  List<XFile> newImages = [], newReviews = [];
  bool busy = false;
  String? message;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    fullName.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => busy = true);
    try {
      final p = await context.read<AppState>().api.guideProfile();
      profile = p;
      fullName.text = '${p['name'] ?? ''}';
      bio.text = '${p['bio'] ?? ''}';
      languages
        ..clear()
        ..addAll(List<String>.from(p['languages'] as List? ?? const []));
      destinations
        ..clear()
        ..addAll(List<String>.from(p['destinations'] as List? ?? const []));
      dates
        ..clear()
        ..addAll(
          List<String>.from(p['unavailable_dates'] as List? ?? const []),
        );
    } catch (e) {
      message = '$e';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Guide dashboard'),
          actions: const [PartnerAccountMenu()],
        ),
        body: Center(
          child: busy
              ? const CircularProgressIndicator()
              : Text(message ?? 'Guide profile was not found.'),
        ),
      );
    }
    final p = profile!,
        images = List<String>.from(p['images'] as List? ?? const []),
        reviews = List<String>.from(p['review_images'] as List? ?? const []),
        langs = List<String>.from(p['language_options'] as List? ?? const []),
        dests = (p['destination_options'] as List? ?? const []).map(
          (e) => Map<String, dynamic>.from(e),
        );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guide dashboard'),
        actions: [
          const PartnerAccountMenu(),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _hero(
            p['active'] == true ? 'ACTIVE GUIDE' : 'PENDING APPROVAL',
            'Welcome, ${p['name']}',
            p['active'] == true
                ? 'Manage your profile and select only the days when you cannot work.'
                : 'Your application is saved and waiting for administration approval.',
          ),
          _section('My profile'),
          TextField(
            controller: fullName,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: bio,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'About me and my experience',
            ),
          ),
          _section('Languages'),
          _chips(langs, languages, (x) => x),
          _section('Destinations'),
          _chips(
            dests,
            destinations,
            (x) => '${x['id']}',
            label: (x) => '${x['name']}',
          ),
          _gallery('My work photos', images, removeImages),
          _uploadButton(
            'Add work photos',
            () => _pick(false),
            newImages.length,
          ),
          _gallery('Customer review photos', reviews, removeReviews),
          _uploadButton(
            'Add review photos',
            () => _pick(true),
            newReviews.length,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: busy ? null : _saveProfile,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                busy ? 'Saving…' : 'Save profile, photos and reviews',
              ),
            ),
          ),
          _section('My unavailable dates'),
          UnavailableDatesCalendar(
            selectedDates: dates,
            onChanged: (value) => setState(() {
              dates
                ..clear()
                ..addAll(value);
            }),
          ),
          FilledButton.tonalIcon(
            onPressed: _saveDates,
            icon: const Icon(Icons.save),
            label: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Save unavailable dates'),
            ),
          ),
          _section('Account security'),
          OutlinedButton.icon(
            onPressed: _password,
            icon: const Icon(Icons.lock_reset),
            label: const Text('Change password'),
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                message!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: AppColors.navy,
      ),
    ),
  );
  Widget _chips(
    Iterable items,
    Set<String> selected,
    String Function(dynamic) value, {
    String Function(dynamic)? label,
  }) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: items.map((x) {
      final v = value(x);
      return FilterChip(
        label: Text(label?.call(x) ?? '$x'),
        selected: selected.contains(v),
        onSelected: (yes) =>
            setState(() => yes ? selected.add(v) : selected.remove(v)),
      );
    }).toList(),
  );
  Widget _gallery(String title, List<String> urls, Set<String> removed) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section(title),
          if (urls.isEmpty) const Text('No photos yet.'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: urls.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (_, i) => Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    urls[i],
                    fit: BoxFit.cover,
                    color: removed.contains(urls[i]) ? Colors.black54 : null,
                    colorBlendMode: BlendMode.darken,
                  ),
                ),
                Positioned(
                  right: 2,
                  top: 2,
                  child: IconButton.filledTonal(
                    onPressed: () => setState(
                      () => removed.contains(urls[i])
                          ? removed.remove(urls[i])
                          : removed.add(urls[i]),
                    ),
                    icon: Icon(
                      removed.contains(urls[i])
                          ? Icons.undo
                          : Icons.delete_outline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  Widget _uploadButton(String label, VoidCallback tap, int count) => Card(
    child: ListTile(
      onTap: tap,
      leading: const Icon(Icons.add_photo_alternate, color: AppColors.gold),
      title: Text(label),
      subtitle: count > 0 ? Text('$count new photo(s) ready to upload') : null,
      trailing: const Icon(Icons.chevron_right),
    ),
  );
  Future<void> _pick(bool review) async {
    final f = await ImagePicker().pickMultiImage(
      requestFullMetadata: false,
      imageQuality: 88,
      limit: 10,
    );
    if (mounted && f.isNotEmpty) {
      setState(() => review ? newReviews = f : newImages = f);
    }
  }

  Future<void> _saveProfile() async {
    if (fullName.text.trim().isEmpty ||
        languages.isEmpty ||
        destinations.isEmpty) {
      setState(
        () => message =
            'Enter your name and select at least one language and destination.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      profile = await context.read<AppState>().api.saveGuideProfile(
        {
          'full_name': fullName.text.trim(),
          'bio': bio.text.trim(),
          'languages': jsonEncode(languages.toList()),
          'destinations': jsonEncode(destinations.toList()),
          'remove_images': jsonEncode(removeImages.toList()),
          'remove_review_images': jsonEncode(removeReviews.toList()),
        },
        {
          'guide_photos': newImages.map((x) => x.path).toList(),
          'guide_review_photos': newReviews.map((x) => x.path).toList(),
        },
      );
      newImages = [];
      newReviews = [];
      removeImages.clear();
      removeReviews.clear();
      message = 'Profile updated successfully.';
    } catch (e) {
      message = '$e';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _saveDates() async {
    try {
      final saved = await context.read<AppState>().api.saveGuideAvailability(
        dates.toList(),
      );
      setState(() {
        dates
          ..clear()
          ..addAll(saved);
        message = 'Unavailable dates updated. Every other date is available.';
      });
    } catch (e) {
      setState(() => message = '$e');
    }
  }

  Future<void> _password() async {
    final current = TextEditingController(),
        next = TextEditingController(),
        confirm = TextEditingController();
    await showDialog(
      context: context,
      builder: (dialog) => AlertDialog(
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
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final result = await context
                    .read<AppState>()
                    .api
                    .changeGuidePassword(current.text, next.text, confirm.text);
                if (dialog.mounted) Navigator.pop(dialog);
                if (mounted) {
                  setState(() => message = result);
                  await context.read<AppState>().signOut();
                }
              } catch (e) {
                if (mounted) setState(() => message = '$e');
              }
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
    current.dispose();
    next.dispose();
    confirm.dispose();
  }
}

Widget _hero(String eyebrow, String title, String subtitle) => Container(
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
          letterSpacing: 1.4,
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
        style: const TextStyle(color: Colors.white70, height: 1.45),
      ),
    ],
  ),
);
