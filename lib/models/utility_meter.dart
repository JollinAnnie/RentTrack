enum Utility {
  electricity('Electricity', 'kWh'),
  water('Water', 'm³');

  const Utility(this.label, this.unit);

  final String label;
  final String unit;

  // Rates are stored in centavos per unit.
  static const maxRate = 999999;

  static bool validRate(int? rate) =>
      rate != null && rate > 0 && rate <= maxRate;
}

class MeterReadings {
  const MeterReadings({required this.previous, required this.current});

  // Readings use thousandths of a unit so browser arithmetic stays exact.
  static const maxReading = 999999999;
  final int previous;
  final int current;

  bool get isValid =>
      previous >= 0 && current >= previous && current <= maxReading;
  int get usage => current - previous;

  static int? parse(String input) {
    final match = RegExp(r'^([0-9]{1,6})(?:\.([0-9]{1,3}))?$')
        .firstMatch(input.trim());
    if (match == null) return null;
    return int.parse(match[1]!) * 1000 +
        int.parse((match[2] ?? '').padRight(3, '0'));
  }

  static String format(int reading) {
    final whole = reading ~/ 1000;
    final fraction = (reading % 1000)
        .toString()
        .padLeft(3, '0')
        .replaceFirst(RegExp(r'0+$'), '');
    return fraction.isEmpty ? '$whole' : '$whole.$fraction';
  }
}

class MeterCharge {
  const MeterCharge({required this.readings, required this.rate});

  final MeterReadings readings;
  final int rate;

  // Round each utility charge to the nearest centavo, with halves rounded up.
  int get amount => (readings.usage * rate + 500) ~/ 1000;

  Map<String, int> toJson() => {
    'previous': readings.previous,
    'current': readings.current,
    'rate': rate,
  };

  factory MeterCharge.fromJson(Map<String, dynamic> json) => MeterCharge(
    readings: MeterReadings(
      previous: json['previous'],
      current: json['current'],
    ),
    rate: json['rate'],
  );
}
