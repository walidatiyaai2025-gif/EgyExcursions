import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'auth_screens.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

class ReviewsScreen extends StatefulWidget {
  final Tour? tour;
  const ReviewsScreen({super.key, this.tour});
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  List<TourReview>? data;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await context.read<AppState>().api.reviews(
      tourId: widget.tour?.id,
      perPage: 40,
    );
    if (mounted) {
      setState(() {
        data = items;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = data ?? const <TourReview>[];
    final rating =
        widget.tour?.rating ??
        (items.isEmpty
            ? 0
            : items.fold<double>(0, (sum, item) => sum + item.rating) /
                  items.length);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tour == null ? 'Traveler reviews' : 'Reviews'),
      ),
      floatingActionButton: widget.tour == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.navy,
              onPressed: _writeReview,
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Write a review'),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  _RatingSummary(
                    rating: rating,
                    count: widget.tour?.reviews ?? items.length,
                  ),
                  const SizedBox(height: 18),
                  if (items.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(22),
                        child: Text(
                          'No reviews yet. Be the first verified traveler to share an experience.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ...items.map((item) => ReviewCard(review: item)),
                ],
              ),
            ),
    );
  }

  Future<void> _writeReview() async {
    final state = context.read<AppState>();
    if (state.user == null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      if (!mounted || context.read<AppState>().user == null) return;
    }
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReviewComposer(tour: widget.tour!),
    );
    if (sent == true) await _load();
  }
}

class _RatingSummary extends StatelessWidget {
  final double rating;
  final int count;
  const _RatingSummary({required this.rating, required this.count});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.navy, AppColors.deepNavy],
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Text(
          rating.toStringAsFixed(1),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 48,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StarDisplay(rating: rating, size: 22),
              const SizedBox(height: 6),
              Text(
                '$count verified traveler reviews',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class StarDisplay extends StatelessWidget {
  final double rating;
  final double size;
  const StarDisplay({super.key, required this.rating, this.size = 18});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      5,
      (index) => Icon(
        index + 1 <= rating.round()
            ? Icons.star_rounded
            : Icons.star_border_rounded,
        color: AppColors.gold,
        size: size,
      ),
    ),
  );
}

class ReviewCard extends StatelessWidget {
  final TourReview review;
  final bool compact;
  const ReviewCard({super.key, required this.review, this.compact = false});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
    valueListenable: ReviewSafety.blocked,
    builder: (context, blocked, _) {
      if (blocked.contains(ReviewSafety.keyFor(review))) {
        return Card(
          child: ListTile(
            title: const Text('Reviewer blocked'),
            trailing: TextButton(
              onPressed: () => ReviewSafety.toggle(review),
              child: const Text('Unblock'),
            ),
          ),
        );
      }
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.navy,
                    foregroundColor: AppColors.gold,
                    child: Text(
                      review.author.isEmpty
                          ? 'T'
                          : review.author[0].toUpperCase(),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        if (review.source.isNotEmpty)
                          InkWell(
                            onTap: review.sourceUrl.isEmpty
                                ? null
                                : () => launchUrl(
                                    Uri.parse(review.sourceUrl),
                                    mode: LaunchMode.externalApplication,
                                  ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.open_in_new,
                                  size: 13,
                                  color: AppColors.success,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Posted on ${review.source}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (review.verified)
                          const Row(
                            children: [
                              Icon(
                                Icons.verified,
                                size: 14,
                                color: AppColors.success,
                              ),
                              SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Verified booking',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Review options',
                    onSelected: (v) {
                      if (v == 'block') {
                        ReviewSafety.toggle(review);
                      } else {
                        ReviewSafety.report(context, review);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: Text('Report review'),
                      ),
                      PopupMenuItem(
                        value: 'block',
                        child: Text('Block reviewer'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StarDisplay(rating: review.rating),
                  if (review.date.isNotEmpty)
                    Text(
                      review.date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                ],
              ),
              if (review.comment.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Text(
                    review.comment,
                    maxLines: compact ? 3 : null,
                    overflow: compact ? TextOverflow.ellipsis : null,
                    style: const TextStyle(height: 1.45),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class ReviewComposer extends StatefulWidget {
  final Tour tour;
  const ReviewComposer({super.key, required this.tour});
  @override
  State<ReviewComposer> createState() => _ReviewComposerState();
}

class _ReviewComposerState extends State<ReviewComposer> {
  int rating = 5;
  final comment = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      22,
      8,
      22,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Share your experience',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 5),
        Text(widget.tour.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            5,
            (index) => IconButton(
              onPressed: () => setState(() => rating = index + 1),
              icon: Icon(
                index < rating ? Icons.star_rounded : Icons.star_border_rounded,
                color: AppColors.gold,
                size: 38,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: comment,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Tell travelers what made it special',
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error!, style: const TextStyle(color: Colors.red)),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.navy,
              padding: const EdgeInsets.all(16),
            ),
            child: Text(
              busy ? 'Publishing…' : 'Submit review',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    ),
  );
  Future<void> _submit() async {
    if (RegExp(
      r'https?://|www\.|\b(kill yourself|nigger|faggot)\b',
      caseSensitive: false,
    ).hasMatch(comment.text)) {
      setState(
        () => error = 'Remove links or abusive language before submitting.',
      );
      return;
    }
    if (comment.text.trim().length < 5) {
      setState(() => error = 'Please add a short comment.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await context.read<AppState>().api.submitReview(
        tourId: widget.tour.id,
        rating: rating,
        comment: comment.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class ReviewSafety {
  static final blocked = ValueNotifier<Set<String>>({});
  static const storageKey = 'blocked_reviewers_v1';
  static String keyFor(TourReview r) =>
      '${r.source.trim().toLowerCase()}|${r.author.trim().toLowerCase()}';
  static Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    blocked.value = (prefs.getStringList(storageKey) ?? []).toSet();
  }

  static Future<void> toggle(TourReview r) async {
    final updated = {...blocked.value};
    final key = keyFor(r);
    if (!updated.remove(key)) updated.add(key);
    blocked.value = updated;
    await (await SharedPreferences.getInstance()).setStringList(
      storageKey,
      updated.toList(),
    );
  }

  static Future<void> report(BuildContext context, TourReview r) async {
    final details =
        'Review #${r.id} / Tour #${r.tourId}\nSource: ${r.source}\nAuthor: ${r.author}\nDate: ${r.date}\n${r.comment.characters.take(220)}\n\nReason for reporting: ';
    const email = 'info@egyexcursions.com';
    final url = Uri.parse(
      'mailto:$email?subject=Review%20report&body=${Uri.encodeComponent(details)}',
    );
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: const Text('Report review'),
        content: SelectableText(
          'Send the details below to $email with the reason for your report.\n\n$details',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: '$email\n$details'));
              Navigator.pop(d);
            },
            child: const Text('Copy details'),
          ),
        ],
      ),
    );
  }
}
