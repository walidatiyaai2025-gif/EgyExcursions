import 'package:flutter/material.dart';

import '../theme.dart';

class UnavailableDatesCalendar extends StatefulWidget {
  final Set<String> selectedDates;
  final ValueChanged<Set<String>> onChanged;
  final int months;

  const UnavailableDatesCalendar({
    super.key,
    required this.selectedDates,
    required this.onChanged,
    this.months = 12,
  });

  @override
  State<UnavailableDatesCalendar> createState() =>
      _UnavailableDatesCalendarState();
}

class _UnavailableDatesCalendarState extends State<UnavailableDatesCalendar> {
  late Set<String> selected;
  int expandedMonth = 0;

  @override
  void initState() {
    super.initState();
    selected = {...widget.selectedDates};
  }

  @override
  void didUpdateWidget(covariant UnavailableDatesCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDates != widget.selectedDates) {
      selected = {...widget.selectedDates};
    }
  }

  String keyFor(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void toggle(DateTime date) {
    final key = keyFor(date);
    setState(
      () => selected.contains(key) ? selected.remove(key) : selected.add(key),
    );
    widget.onChanged({...selected});
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.navy.withValues(alpha: .06),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Select every day you cannot work. Unselected days remain available automatically.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(selected.clear);
                  widget.onChanged(<String>{});
                },
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < widget.months; index++)
          _month(DateTime(first.year, first.month + index, 1), index, now),
      ],
    );
  }

  Widget _month(DateTime month, int index, DateTime now) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = month.weekday - 1;
    final selectedCount = selected
        .where(
          (d) => d.startsWith(
            '${month.year}-${month.month.toString().padLeft(2, '0')}-',
          ),
        )
        .length;
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ExpansionTile(
        initiallyExpanded: index == expandedMonth,
        onExpansionChanged: (open) {
          if (open) setState(() => expandedMonth = index);
        },
        title: Text(
          '${names[month.month - 1]} ${month.year}',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        trailing: selectedCount == 0
            ? const Icon(Icons.expand_more)
            : Badge(
                label: Text('$selectedCount'),
                child: const Icon(Icons.event_busy),
              ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 5),
            child: Row(
              children: [
                for (final day in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                  Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
            ),
            itemCount: offset + days,
            itemBuilder: (_, cell) {
              if (cell < offset) return const SizedBox.shrink();
              final date = DateTime(month.year, month.month, cell - offset + 1);
              final past = date.isBefore(
                DateTime(now.year, now.month, now.day),
              );
              final active = selected.contains(keyFor(date));
              return InkWell(
                onTap: past ? null : () => toggle(date),
                borderRadius: BorderRadius.circular(9),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFF9F3030)
                        : past
                        ? Colors.grey.shade100
                        : Colors.white,
                    border: Border.all(
                      color: active
                          ? const Color(0xFF9F3030)
                          : Colors.grey.shade300,
                    ),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      color: active
                          ? Colors.white
                          : past
                          ? Colors.grey
                          : AppColors.navy,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
