const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String formatDate(Object? raw, {bool withTime = false}) {
  final text = (raw ?? '').toString().trim();
  if (text.isEmpty) return '';

  final parsed = DateTime.tryParse(text.replaceFirst(' ', 'T'));
  if (parsed == null) {
    return withTime ? text : text.split(' ').first;
  }

  final day = parsed.day.toString().padLeft(2, '0');
  final month = _months[parsed.month - 1];
  final date = '$day $month ${parsed.year}';
  if (!withTime) return date;

  final hour = parsed.hour.toString().padLeft(2, '0');
  final minute = parsed.minute.toString().padLeft(2, '0');
  return '$date, $hour:$minute';
}
