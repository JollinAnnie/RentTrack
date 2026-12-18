import '../core/helpers.dart';
import 'tenant.dart';
import 'bill.dart';
import 'boarding_house.dart';
import 'landlord_plan.dart';
import 'payment.dart';
import 'shared_water.dart';
import 'utility_meter.dart';

class RentData {
  final List<Tenant> tenants;
  final List<Bill> bills;
  final List<BoardingHouse> houses;
  final LandlordPlan landlordPlan;
  final Map<Utility, int> utilityRates;
  final Map<String, SharedWaterMonth> sharedWaterMonths;
  RentData({
    required List<Tenant> tenants,
    required List<Bill> bills,
    List<BoardingHouse> houses = const [BoardingHouse.main],
    this.landlordPlan = LandlordPlan.basic,
    Map<Utility, int> utilityRates = const {},
    Map<String, SharedWaterMonth> sharedWaterMonths = const {},
  }) : tenants = List.unmodifiable(tenants),
       bills = List.unmodifiable(bills),
       houses = List.unmodifiable(houses),
       utilityRates = Map.unmodifiable(utilityRates),
       sharedWaterMonths = Map.unmodifiable(sharedWaterMonths);

  RentData copyWith({
    List<Tenant>? tenants,
    List<Bill>? bills,
    List<BoardingHouse>? houses,
    LandlordPlan? landlordPlan,
    Map<Utility, int>? utilityRates,
    Map<String, SharedWaterMonth>? sharedWaterMonths,
  }) => RentData(
    tenants: tenants ?? this.tenants,
    bills: bills ?? this.bills,
    houses: houses ?? this.houses,
    landlordPlan: landlordPlan ?? this.landlordPlan,
    utilityRates: utilityRates ?? this.utilityRates,
    sharedWaterMonths: sharedWaterMonths ?? this.sharedWaterMonths,
  );

  Map<String, dynamic> toJson() => {
    'tenants': tenants.map((t) => t.toJson()).toList(),
    'bills': bills.map((b) => b.toJson()).toList(),
    'houses': houses.map((house) => house.toJson()).toList(),
    'landlordPlan': landlordPlan.name,
    'utilityRates': utilityRates.map(
      (utility, rate) => MapEntry(utility.name, rate),
    ),
    'sharedWaterMonths': sharedWaterMonths.map(
      (month, water) => MapEntry(month, water.toJson()),
    ),
  };
  factory RentData.fromJson(Map<String, dynamic> json) => RentData(
    tenants: (json['tenants'] as List)
        .map((t) => Tenant.fromJson(Map<String, dynamic>.from(t)))
        .toList(),
    bills: (json['bills'] as List)
        .map((b) => Bill.fromJson(Map<String, dynamic>.from(b)))
        .toList(),
    houses:
        (json['houses'] as List?)
            ?.map(
              (value) =>
                  BoardingHouse.fromJson(Map<String, dynamic>.from(value)),
            )
            .toList() ??
        const [BoardingHouse.main],
    landlordPlan: json['landlordPlan'] == LandlordPlan.pro.name
        ? LandlordPlan.pro
        : LandlordPlan.basic,
    utilityRates: {
      for (final utility in Utility.values)
        if ((json['utilityRates'] as Map?)?[utility.name] case final int rate)
          utility: rate,
    },
    sharedWaterMonths:
        (json['sharedWaterMonths'] as Map<String, dynamic>? ?? {}).map(
          (month, water) => MapEntry(month, SharedWaterMonth.fromJson(water)),
        ),
  );

  factory RentData.sample(DateTime now) {
    final tenants = [
      const Tenant(
        id: 'ana',
        name: 'Ana Santos',
        room: '101',
        email: 'ana@example.test',
        rent: 300000,
      ),
      const Tenant(
        id: 'ben',
        name: 'Ben Cruz',
        room: '102',
        email: 'ben@example.test',
        rent: 350000,
      ),
      const Tenant(
        id: 'cora',
        name: 'Cora Reyes',
        room: '103',
        email: 'cora@example.test',
        rent: 300000,
      ),
    ];
    final today = day(now);
    final bills = tenants
        .map(
          (t) => Bill(
            id: 'bill-${t.id}',
            tenantId: t.id,
            tenantName: t.name,
            room: t.room,
            month: DateTime(today.year, today.month),
            due: t.id == 'ben'
                ? today.subtract(const Duration(days: 3))
                : today.add(const Duration(days: 3)),
            charges: {
              'Rent': t.rent,
              'Electricity': t.id == 'cora' ? 0 : 45000,
              'Water': 15000,
            },
            payments: t.id == 'ana'
                ? [
                    Payment(
                      'seed-ana',
                      200000,
                      today.subtract(const Duration(days: 2)),
                    ),
                  ]
                : t.id == 'cora'
                ? [Payment('seed-cora', 315000, today)]
                : [],
          ),
        )
        .toList();

    return RentData(tenants: tenants, bills: bills);
  }
}
