import 'utility_meter.dart';

class WaterShare {
  const WaterShare({
    required this.meter,
    required this.boarderCount,
    required this.amount,
  });

  final MeterCharge meter;
  final int boarderCount;
  final int amount;

  bool matches(WaterShare other) =>
      amount == other.amount &&
      boarderCount == other.boarderCount &&
      meter.rate == other.meter.rate &&
      meter.readings.previous == other.meter.readings.previous &&
      meter.readings.current == other.meter.readings.current;

  Map<String, dynamic> toJson() => {
    'meter': meter.toJson(),
    'boarderCount': boarderCount,
    'amount': amount,
  };

  factory WaterShare.fromJson(Map<String, dynamic> json) => WaterShare(
    meter: MeterCharge.fromJson(json['meter']),
    boarderCount: json['boarderCount'],
    amount: json['amount'],
  );
}

class SharedWaterMonth {
  SharedWaterMonth({required this.meter, required Map<String, int> shares})
    : shares = Map.unmodifiable(shares);

  final MeterCharge meter;
  final Map<String, int> shares;

  factory SharedWaterMonth.split(MeterCharge meter, Set<String> boarderIds) {
    final ids = boarderIds.toList()..sort();
    final each = meter.amount ~/ ids.length;
    final remainder = meter.amount % ids.length;
    return SharedWaterMonth(
      meter: meter,
      shares: {
        // Distribute leftover centavos in a stable order so the shares add up.
        for (var i = 0; i < ids.length; i++)
          ids[i]: each + (i < remainder ? 1 : 0),
      },
    );
  }

  WaterShare? shareFor(String? id) {
    final amount = shares[id];
    if (amount == null) return null;
    return WaterShare(
      meter: meter,
      boarderCount: shares.length,
      amount: amount,
    );
  }

  Map<String, dynamic> toJson() => {'meter': meter.toJson(), 'shares': shares};

  factory SharedWaterMonth.fromJson(Map<String, dynamic> json) =>
      SharedWaterMonth(
        meter: MeterCharge.fromJson(json['meter']),
        shares: Map<String, int>.from(json['shares']),
      );
}
