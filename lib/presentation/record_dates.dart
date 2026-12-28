import 'package:intl/intl.dart';
import 'common.dart';

class RecordDates {
  const RecordDates({this.from, this.to});
  final DateTime? from, to;
  bool get active => from != null || to != null;

  bool includes(DateTime timestamp) {
    final day = DateUtils.dateOnly(timestamp.toLocal());
    return (from == null || !day.isBefore(from!)) &&
        (to == null || !day.isAfter(to!));
  }
}

class DateFilters extends StatelessWidget {
  const DateFilters({
    super.key,
    required this.dates,
    required this.onChanged,
    this.caption = 'Last updated',
  });
  final RecordDates dates;
  final ValueChanged<RecordDates> onChanged;
  final String caption;

  Future<void> pick(BuildContext context, bool start) async {
    final first = start ? DateTime(1900) : dates.from ?? DateTime(1900);
    final last = start
        ? dates.to ?? DateTime(2100, 12, 31)
        : DateTime(2100, 12, 31);
    final initial =
        (start ? dates.from : dates.to) ?? DateUtils.dateOnly(DateTime.now());
    final chosen = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDate: initial.isBefore(first)
          ? first
          : initial.isAfter(last)
          ? last
          : initial,
      helpText: start ? 'From date' : 'To date',
    );
    if (chosen != null && context.mounted) {
      onChanged(
        RecordDates(
          from: start ? chosen : dates.from,
          to: start ? dates.to : chosen,
        ),
      );
    }
  }

  Widget field(BuildContext context, bool start) {
    final date = start ? dates.from : dates.to;
    final title = start ? 'From' : 'To';
    return OutlinedButton(
      onPressed: () => pick(context, start),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.calendarDays, size: 17, color: blue),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: muted, fontSize: 12)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    date == null ? 'Any date' : DateFormat.yMMMd().format(date),
                    style: labelStyle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  caption,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 13,
                    fontWeight: semi,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  final today = DateUtils.dateOnly(DateTime.now());
                  onChanged(RecordDates(from: today, to: today));
                },
                child: const Text('Today'),
              ),
              TextButton(
                onPressed: dates.active
                    ? () => onChanged(const RecordDates())
                    : null,
                child: const Text('Reset'),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: field(context, true)),
              const SizedBox(width: 10),
              Expanded(child: field(context, false)),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  );
}
