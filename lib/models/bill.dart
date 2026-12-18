import '../core/helpers.dart';
import 'payment.dart';
import 'boarding_house.dart';
import 'shared_water.dart';
import 'utility_meter.dart';

class Bill {
  final String id, tenantId, tenantName, room;
  final DateTime month, due;
  final Map<String, int> charges;
  final List<Payment> payments;
  final Map<Utility, MeterCharge> meterCharges;
  final WaterShare? sharedWater;
  final String houseId;
  Bill({
    required this.id,
    required this.tenantId,
    required this.tenantName,
    required this.room,
    required this.month,
    required this.due,
    required Map<String, int> charges,
    List<Payment> payments = const [],
    Map<Utility, MeterCharge> meterCharges = const {},
    this.sharedWater,
    this.houseId = 'main',
  }) : charges = Map.unmodifiable(charges),
       payments = List.unmodifiable(payments),
       meterCharges = Map.unmodifiable(meterCharges);
  int get total => charges.values.fold(0, (a, b) => a + b);
  int get paid => payments.fold(0, (a, b) => a + b.amount);
  int get balance => total - paid;
  bool overdue(DateTime now) => balance > 0 && day(due).isBefore(day(now));
  String get status => balance == 0
      ? 'Paid'
      : paid > 0
      ? 'Partial'
      : 'Unpaid';
  Bill withPayment(Payment payment) => Bill(
    id: id,
    tenantId: tenantId,
    tenantName: tenantName,
    room: room,
    month: month,
    due: due,
    charges: charges,
    payments: [...payments, payment],
    meterCharges: meterCharges,
    sharedWater: sharedWater,
    houseId: houseId,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'tenantName': tenantName,
    'room': room,
    'houseId': houseId,
    'month': month.toIso8601String(),
    'due': due.toIso8601String(),
    'charges': charges,
    'payments': payments.map((p) => p.toJson()).toList(),
    if (sharedWater != null) 'sharedWater': sharedWater!.toJson(),
    'meterCharges': meterCharges.map(
      (utility, charge) => MapEntry(utility.name, charge.toJson()),
    ),
  };
  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
    id: j['id'],
    tenantId: j['tenantId'],
    tenantName: j['tenantName'],
    room: j['room'],
    houseId: j['houseId'] ?? BoardingHouse.main.id,
    month: DateTime.parse(j['month']),
    due: DateTime.parse(j['due']),
    charges: Map<String, int>.from(j['charges']),
    payments: (j['payments'] as List)
        .map((p) => Payment.fromJson(Map<String, dynamic>.from(p)))
        .toList(),
    meterCharges: {
      for (final utility in Utility.values)
        if ((j['meterCharges'] as Map?)?[utility.name]
            case final Map<String, dynamic> charge)
          utility: MeterCharge.fromJson(charge),
    },
    sharedWater: j['sharedWater'] is Map<String, dynamic>
        ? WaterShare.fromJson(j['sharedWater'])
        : null,
  );
}
