DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);

int? parseMoney(String value) {
  final match = RegExp(r'^([0-9]{1,9})(?:\.([0-9]{1,2}))?$')
      .firstMatch(value.trim());
  if (match == null) return null;
  return int.parse(match[1]!) * 100 +
      int.parse((match[2] ?? '').padRight(2, '0'));
}

String money(int cents) {
  final whole = (cents.abs() ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  final remainder = cents.abs() % 100;
  return '${cents < 0 ? '-' : ''}₱$whole${remainder == 0 ? '' : '.${remainder.toString().padLeft(2, '0')}'}';
}

String amountInput(int cents) =>
    (cents / 100).toStringAsFixed(cents % 100 == 0 ? 0 : 2);
const months = [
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
String monthLabel(DateTime d) => '${months[d.month - 1]} ${d.year}';
String dateLabel(DateTime d) => '${months[d.month - 1]} ${d.day}, ${d.year}';
String uid() => DateTime.now().microsecondsSinceEpoch.toString();
