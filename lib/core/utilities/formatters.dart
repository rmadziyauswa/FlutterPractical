const _months = [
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

const _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatLongDate(DateTime date) =>
    '${_months[date.month - 1]} ${date.day}, ${date.year}';

String formatMediumDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

String formatShortDate(DateTime date) =>
    '${_monthsShort[date.month - 1]} ${date.day}';

String formatTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String formatDateTime(DateTime date) =>
    '${formatShortDate(date)}, ${formatTime(date)}';

String formatDayHeading(DateTime date, DateTime now) {
  final day = DateTime(date.year, date.month, date.day);
  final today = DateTime(now.year, now.month, now.day);
  final difference = today.difference(day).inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  return formatLongDate(date);
}

String formatPercent(double fraction) {
  if (fraction.isNaN || fraction.isInfinite) return '0%';
  return '${(fraction * 100).round()}%';
}

String maskedCardNumber(String last4) => '•••• •••• •••• $last4';

String formatExpiry(int month, int year) {
  final mm = month.toString().padLeft(2, '0');
  final yy = (year % 100).toString().padLeft(2, '0');
  return '$mm/$yy';
}
