import 'package:flutter/foundation.dart';

import '../core/helpers.dart';
import '../models/tenant.dart';
import '../models/bill.dart';
import '../models/boarding_house.dart';
import '../models/landlord_plan.dart';
import '../models/payment.dart';
import '../models/rent_data.dart';
import '../models/room_issue.dart';
import '../models/shared_water.dart';
import '../models/utility_meter.dart';
import '../services/rent_repository.dart';
import '../services/room_issue_repository.dart';

class RentTrackController extends ChangeNotifier {
  final RentRepository repository;
  final RoomIssueRepository? roomIssueRepository;
  RentTrackController(this.repository, {this.roomIssueRepository});
  RentData _data = RentData(tenants: [], bills: []);
  List<Tenant> get _tenants => _data.tenants;
  List<Bill> get _bills => _data.bills;
  bool _busy = false;
  String? _viewer;
  bool get busy => _busy;
  String? get viewer => _viewer;
  bool get landlord => viewer == 'landlord';
  bool get signedIn => viewer != null;
  Tenant? get currentBoarder =>
      _tenants.where((t) => t.id == viewer).firstOrNull;
  List<BoardingHouse> get boardingHouses => landlord ? _data.houses : const [];
  String houseName(String id) =>
      _data.houses.where((house) => house.id == id).firstOrNull?.name ??
      BoardingHouse.main.name;

  Stream<List<RoomIssue>> watchRoomIssues() => roomIssueRepository!.watch(
    landlord: landlord,
    email: currentBoarder?.email.trim().toLowerCase(),
  );

  Future<void> submitRoomIssue(String subject, String description) async {
    final tenant = currentBoarder;
    if (tenant == null || !tenant.active || landlord) {
      throw StateError('Sign in as an active boarder to submit a report.');
    }
    subject = subject.trim();
    description = description.trim();
    if (subject.isEmpty ||
        subject.length > 80 ||
        description.isEmpty ||
        description.length > 1200) {
      throw StateError('Check the subject and description.');
    }
    await roomIssueRepository!.submit(
      RoomIssue(
        id: uid(),
        email: tenant.email.trim().toLowerCase(),
        boarder: tenant.name,
        houseId: tenant.houseId,
        house: houseName(tenant.houseId),
        room: tenant.room,
        subject: subject,
        description: description,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> updateRoomIssue(
    String id,
    IssueStatus status,
    String reply,
  ) async {
    if (!landlord) throw StateError('Landlord access required.');
    if (reply.trim().length > 1200) throw StateError('Shorten the reply.');
    await roomIssueRepository!.update(id, status, reply.trim());
  }

  Future<void> saveBoardingHouse({String? id, required String name}) async {
    final value = name.trim();
    if (value.isEmpty || value.length > 60) {
      throw StateError('Enter a boarding house name.');
    }
    final houses = [..._data.houses];
    if (houses.any(
      (house) =>
          house.id != id && house.name.toLowerCase() == value.toLowerCase(),
    )) {
      throw StateError('That boarding house name is already in use.');
    }
    final index = houses.indexWhere((house) => house.id == id);
    final house = BoardingHouse(id: id ?? uid(), name: value);
    if (id == null) {
      houses.add(house);
    } else if (index >= 0) {
      houses[index] = house;
    } else {
      throw StateError('Boarding house unavailable.');
    }
    await _commit(_data.copyWith(houses: houses));
  }

  bool get hasPro => landlord && _data.landlordPlan == LandlordPlan.pro;
  Map<Utility, int> get utilityRates => hasPro ? _data.utilityRates : const {};
  bool get hasUtilityRates => Utility.values.every(
    (utility) => Utility.validRate(utilityRates[utility]),
  );
  List<Tenant> get tenants => landlord ? List.unmodifiable(_tenants) : const [];
  List<Bill> get bills =>
      List.unmodifiable(_bills.where((b) => landlord || b.tenantId == viewer));
  Bill bill(String id) => bills.firstWhere((b) => b.id == id);
  String get displayName =>
      landlord ? 'Landlord' : _tenants.firstWhere((t) => t.id == viewer).name;
  List<Tenant> get demoAccounts =>
      List.unmodifiable(_tenants.where((t) => t.active));

  Future<void> load() async {
    final saved = await repository.load();
    final snapshot = saved ?? RentData.sample(DateTime.now());
    if (saved == null) await repository.save(snapshot);
    _data = snapshot;
    notifyListeners();
  }

  void signIn(String account) {
    if (account != 'landlord' &&
        !_tenants.any((t) => t.id == account && t.active)) {
      throw StateError('Account unavailable.');
    }
    _viewer = account;
    notifyListeners();
  }

  void signOut() {
    _viewer = null;
    notifyListeners();
  }

  void applyBoarderSnapshot(RentData data) {
    if (landlord || data.tenants.length != 1) {
      throw StateError('Invalid boarder record.');
    }
    _data = data;
    _viewer = data.tenants.single.id;
    notifyListeners();
  }

  bool get canLoadSamples => landlord && _tenants.isEmpty && _bills.isEmpty;

  Future<void> loadClassroomSamples() async {
    if (!canLoadSamples) {
      throw StateError('Sample data requires an empty ledger.');
    }
    final samples = RentData.sample(DateTime.now());
    await _commit(
      _data.copyWith(tenants: samples.tenants, bills: samples.bills),
    );
  }

  Future<void> _commit(RentData snapshot) async {
    if (!landlord) throw StateError('Landlord access required.');
    if (busy) throw StateError('Please wait for the current save.');
    _busy = true;
    notifyListeners();
    try {
      await repository.save(snapshot);
      _data = snapshot;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> selectDemoPlan(LandlordPlan plan) =>
      _commit(_data.copyWith(landlordPlan: plan));

  Future<void> saveUtilityRates(Map<Utility, int> rates) async {
    if (!hasPro) throw StateError('A Pro landlord account is required.');
    if (!Utility.values.every((utility) => Utility.validRate(rates[utility]))) {
      throw StateError('Enter a valid rate for each utility.');
    }
    await _commit(_data.copyWith(utilityRates: rates));
  }

  static String _monthKey(DateTime month, String houseId) {
    final period = '${month.year}-${month.month}';
    return houseId == BoardingHouse.main.id ? period : '$houseId/$period';
  }

  static bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  SharedWaterMonth? sharedWaterMonth(
    DateTime month, {
    String houseId = 'main',
  }) => hasPro ? _data.sharedWaterMonths[_monthKey(month, houseId)] : null;

  bool sharedWaterLocked(DateTime month, {String houseId = 'main'}) =>
      _bills.any(
        (bill) =>
            bill.houseId == houseId &&
            bill.sharedWater != null &&
            _sameMonth(bill.month, month),
      );

  List<Tenant> availableWaterBoarders(
    DateTime month, {
    String houseId = 'main',
  }) {
    final billed = {
      for (final bill in _bills)
        if (_sameMonth(bill.month, month)) bill.tenantId,
    };
    return activeTenants
        .where(
          (tenant) => tenant.houseId == houseId && !billed.contains(tenant.id),
        )
        .toList();
  }

  Future<void> saveSharedWater({
    required DateTime month,
    required MeterReadings readings,
    required Set<String> boarderIds,
    String houseId = 'main',
  }) async {
    if (!hasPro) throw StateError('Shared water billing requires Pro.');
    if (sharedWaterLocked(month, houseId: houseId)) {
      throw StateError('A bill already uses this month’s water split.');
    }
    final rate = utilityRates[Utility.water];
    if (!Utility.validRate(rate)) throw StateError('Set the water rate first.');
    if (!readings.isValid) throw StateError('Check the water meter readings.');
    final eligible = availableWaterBoarders(
      month,
      houseId: houseId,
    ).map((tenant) => tenant.id).toSet();
    if (boarderIds.isEmpty || !eligible.containsAll(boarderIds)) {
      throw StateError(
        'Select active boarders who do not have a bill for this month.',
      );
    }
    final water = SharedWaterMonth.split(
      MeterCharge(readings: readings, rate: rate!),
      boarderIds,
    );
    await _commit(
      _data.copyWith(
        sharedWaterMonths: {
          ..._data.sharedWaterMonths,
          _monthKey(month, houseId): water,
        },
      ),
    );
  }

  MeterCharge? previousMonthElectricity(Tenant tenant, DateTime month) {
    if (!hasPro) return null;
    final previous = DateTime(month.year, month.month - 1);
    final bill = _bills
        .where(
          (bill) =>
              bill.tenantId == tenant.id &&
              bill.houseId == tenant.houseId &&
              bill.room == tenant.room &&
              bill.month.year == previous.year &&
              bill.month.month == previous.month,
        )
        .firstOrNull;
    return bill?.meterCharges[Utility.electricity];
  }

  ({int billed, int paid, int balance}) monthlyReport(DateTime month) {
    if (!hasPro) throw StateError('A Pro landlord account is required.');
    var billed = 0;
    var paid = 0;
    for (final bill in findBills(month: month)) {
      billed += bill.total;
      paid += bill.paid;
    }
    return (billed: billed, paid: paid, balance: billed - paid);
  }

  Future<void> saveTenant(Tenant tenant) async {
    if (!_data.houses.any((house) => house.id == tenant.houseId)) {
      throw StateError('Choose a boarding house.');
    }
    if (tenant.name.trim().isEmpty ||
        tenant.room.trim().isEmpty ||
        tenant.rent < 0) {
      throw StateError('Check the tenant details.');
    }
    if (_tenants.any(
      (t) =>
          t.id == tenant.id &&
          t.active &&
          (!tenant.active || t.houseId != tenant.houseId),
    )) {
      final billedMonths = {
        for (final bill in _bills)
          if (bill.tenantId == tenant.id) _monthKey(bill.month, bill.houseId),
      };
      final unfinishedMonth = _bills.any((bill) {
        final key = _monthKey(bill.month, bill.houseId);
        return bill.sharedWater != null &&
            !billedMonths.contains(key) &&
            (_data.sharedWaterMonths[key]?.shares.containsKey(tenant.id) ??
                false);
      });
      if (unfinishedMonth) {
        throw StateError(
          'Publish this boarder’s remaining shared water bills before moving or deactivating them.',
        );
      }
    }
    if (_tenants.any(
      (t) =>
          t.id != tenant.id &&
          t.email.toLowerCase() == tenant.email.toLowerCase(),
    )) {
      throw StateError('That email is already linked to a tenant.');
    }
    final updated = [..._tenants];
    final index = updated.indexWhere((t) => t.id == tenant.id);
    if (index < 0) {
      updated.add(tenant);
    } else {
      updated[index] = tenant;
    }
    await _commit(_data.copyWith(tenants: updated));
  }

  Bill createBillDraft({
    required String tenantId,
    required DateTime month,
    required DateTime due,
    required Map<String, int> charges,
    MeterReadings? electricityReadings,
  }) {
    final tenant = _tenants
        .where((t) => t.id == tenantId && t.active)
        .firstOrNull;
    if (tenant == null) throw StateError('Choose an active tenant.');
    MeterCharge? electricity;
    if (electricityReadings != null) {
      if (!hasPro) throw StateError('Metered billing requires Pro.');
      final rate = utilityRates[Utility.electricity];
      if (!Utility.validRate(rate)) {
        throw StateError('Set the electricity rate first.');
      }
      if (!electricityReadings.isValid) {
        throw StateError('Check the electricity meter readings.');
      }
      electricity = MeterCharge(readings: electricityReadings, rate: rate!);
    }
    final water = sharedWaterMonth(
      month,
      houseId: tenant.houseId,
    )?.shareFor(tenantId);
    final draft = Bill(
      id: uid(),
      tenantId: tenant.id,
      tenantName: tenant.name,
      room: tenant.room,
      houseId: tenant.houseId,
      month: month,
      due: due,
      charges: {
        ...charges,
        if (electricity != null) Utility.electricity.label: electricity.amount,
        if (water != null) Utility.water.label: water.amount,
      },
      meterCharges: {Utility.electricity: ?electricity},
      sharedWater: water,
    );
    _validateBill(draft);
    return draft;
  }

  void _validateBill(Bill bill) {
    if (!landlord) throw StateError('Landlord access required.');
    final waterMonth =
        _data.sharedWaterMonths[_monthKey(bill.month, bill.houseId)];
    final expectedWater = waterMonth?.shareFor(bill.tenantId);
    if (expectedWater != null || bill.sharedWater != null) {
      if (!hasPro) throw StateError('Shared water billing requires Pro.');
      final quoted = bill.sharedWater;
      if (quoted == null ||
          expectedWater == null ||
          !quoted.matches(expectedWater) ||
          bill.charges[Utility.water.label] != quoted.amount ||
          bill.meterCharges.containsKey(Utility.water)) {
        throw StateError('The water split changed. Review the bill again.');
      }
      if (!sharedWaterLocked(bill.month, houseId: bill.houseId)) {
        final eligible = availableWaterBoarders(
          bill.month,
          houseId: bill.houseId,
        ).map((t) => t.id).toSet();
        if (!eligible.containsAll(waterMonth!.shares.keys)) {
          throw StateError('Update the shared water split before publishing.');
        }
      }
    }
    if (bill.meterCharges.isNotEmpty) {
      if (!hasPro) throw StateError('Metered billing requires Pro.');
      for (final entry in bill.meterCharges.entries) {
        final meter = entry.value;
        if (!meter.readings.isValid ||
            !Utility.validRate(meter.rate) ||
            bill.charges[entry.key.label] != meter.amount) {
          throw StateError('Check the calculated utility charges.');
        }
      }
    }

    if (!_tenants.any(
      (t) => t.id == bill.tenantId && t.active && t.houseId == bill.houseId,
    )) {
      throw StateError('Review the active tenant and their boarding house.');
    }
    if (bill.total <= 0 || bill.charges.values.any((a) => a < 0)) {
      throw StateError('Check the bill amounts.');
    }
    if (_bills.any(
      (b) =>
          b.tenantId == bill.tenantId &&
          b.month.year == bill.month.year &&
          b.month.month == bill.month.month,
    )) {
      throw StateError('This tenant already has a bill for this month.');
    }
  }

  Future<void> publish(Bill bill) async {
    _validateBill(bill);
    await _commit(_data.copyWith(bills: [..._bills, bill]));
  }

  Future<void> recordPayment(String billId, Payment payment) async {
    if (!landlord) throw StateError('Landlord access required.');
    final current = bill(billId);
    if (current.payments.any((p) => p.id == payment.id)) return;
    if (payment.amount <= 0 || payment.amount > current.balance) {
      throw StateError('Enter an amount within the balance.');
    }
    if (day(payment.date).isAfter(day(DateTime.now()))) {
      throw StateError('Payment date cannot be in the future.');
    }
    await _commit(
      _data.copyWith(
        bills: _bills
            .map((b) => b.id == billId ? b.withPayment(payment) : b)
            .toList(),
      ),
    );
  }

  List<Tenant> get activeTenants => tenants.where((t) => t.active).toList();
  int get activeTenantCount => activeTenants.length;
  int get outstandingBalance =>
      bills.fold(0, (sum, bill) => sum + bill.balance);
  int get overdueCount => bills.where((b) => b.overdue(DateTime.now())).length;
  List<Bill> get unpaidBills =>
      bills.where((b) => b.balance > 0).toList()
        ..sort((a, b) => a.due.compareTo(b.due));
  List<({Bill bill, Payment payment})> get recordedPayments => [
    for (final bill in bills)
      for (final payment in bill.payments) (bill: bill, payment: payment),
  ]..sort((a, b) => b.payment.date.compareTo(a.payment.date));

  int get collectedThisMonth {
    final now = DateTime.now();
    return bills
        .expand((b) => b.payments)
        .where((p) => p.date.month == now.month && p.date.year == now.year)
        .fold(0, (sum, p) => sum + p.amount);
  }

  int balanceForTenant(String id) =>
      bills.where((b) => b.tenantId == id).fold(0, (sum, b) => sum + b.balance);
  List<DateTime> get billingMonths =>
      <DateTime>{...bills.map((b) => DateTime(b.month.year, b.month.month))}
          .toList()
        ..sort((a, b) => b.compareTo(a));
  List<Bill> findBills({
    String query = '',
    String status = 'All',
    DateTime? month,
    String? houseId,
  }) =>
      bills
          .where(
            (b) =>
                (houseId == null || b.houseId == houseId) &&
                (month == null ||
                    (month.year == b.month.year &&
                        month.month == b.month.month)) &&
                '${b.tenantName} ${b.room} ${monthLabel(b.month)} ${houseName(b.houseId)}'
                    .toLowerCase()
                    .contains(query.toLowerCase()) &&
                (status == 'All' ||
                    status == b.status ||
                    (status == 'Overdue' && b.overdue(DateTime.now()))),
          )
          .toList()
        ..sort((a, b) => b.month.compareTo(a.month));
  List<Tenant> findTenants({
    String query = '',
    bool includeInactive = false,
    String? houseId,
  }) => tenants
      .where(
        (t) =>
            (includeInactive || t.active) &&
            (houseId == null || t.houseId == houseId) &&
            '${t.name} ${t.room} ${houseName(t.houseId)}'
                .toLowerCase()
                .contains(query.toLowerCase()),
      )
      .toList();
  List<Bill> get reminderBills {
    final today = day(DateTime.now());
    return bills
        .where((b) => b.balance > 0 && day(b.due).difference(today).inDays <= 3)
        .toList()
      ..sort((a, b) => a.due.compareTo(b.due));
  }
}
