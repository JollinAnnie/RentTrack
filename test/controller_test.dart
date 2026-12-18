import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:appdev_finalproject/controllers/renttrack_controller.dart';
import 'package:appdev_finalproject/services/local_rent_repository.dart';
import 'package:appdev_finalproject/models/tenant.dart';
import 'package:appdev_finalproject/models/bill.dart';
import 'package:appdev_finalproject/models/payment.dart';
import 'package:appdev_finalproject/core/helpers.dart';

final class FailingDisk extends InMemorySharedPreferencesAsync {
  FailingDisk() : super.empty();
  bool fail = false;
  Completer<void>? hold;
  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (fail) throw StateError('Disk unavailable');
    await hold?.future;
    return super.setString(key, value, options);
  }
}

void main() {
  late RentTrackController controller;
  late FailingDisk disk;
  setUp(() async {
    disk = FailingDisk();
    SharedPreferencesAsyncPlatform.instance = disk;
    controller = RentTrackController(
      LocalRentRepository(SharedPreferencesAsync()),
    );
    await controller.load();
    controller.signIn('landlord');
  });
  tearDown(() {
    controller.dispose();
  });
  test('money uses exact cents and rejects invalid amounts', () {
    expect(parseMoney('3000.50'), 300050);
    for (final value in ['-1', '1.999', '', 'NaN', '1e3']) {
      expect(parseMoney(value), isNull);
    }
  });
  test('preview is unsaved and publication reuses its validation', () async {
    final originalCount = controller.bills.length;
    final draft = controller.createBillDraft(
      tenantId: 'ana',
      month: DateTime(2028, 1),
      due: DateTime(2028, 1, 10),
      charges: {'Rent': 300000, 'Electricity': 45000, 'Water': 15000},
    );
    expect(controller.bills.length, originalCount);
    expect(draft.total, 360000);
    expect(draft.tenantName, 'Ana Santos');
    await controller.publish(draft);
    expect(controller.bills.length, originalCount + 1);
    expect(
      () => controller.createBillDraft(
        tenantId: 'ana',
        month: DateTime(2028, 1),
        due: DateTime(2028, 1, 10),
        charges: {'Rent': 300000},
      ),
      throwsStateError,
    );
    expect(
      () => controller.createBillDraft(
        tenantId: 'ana',
        month: DateTime(2028, 2),
        due: DateTime(2028, 2, 10),
        charges: {'Rent': -100},
      ),
      throwsStateError,
    );
  });
  test(
    'dashboard queries and reminders follow payment and viewer changes',
    () async {
      expect(controller.activeTenantCount, 3);
      expect(controller.outstandingBalance, 570000);
      expect(controller.balanceForTenant('ana'), 160000);
      expect(controller.findBills(query: '101').single.tenantId, 'ana');
      expect(controller.findBills(status: 'Paid').single.tenantId, 'cora');
      expect(controller.reminderBills.map((b) => b.tenantId), contains('ana'));
      await controller.recordPayment(
        'bill-ana',
        Payment('finish', 160000, DateTime(2026, 1, 1)),
      );
      expect(
        controller.reminderBills.map((b) => b.tenantId),
        isNot(contains('ana')),
      );
      controller.signIn('ana');
      expect(controller.outstandingBalance, 0);
      expect(controller.findBills(query: 'Ben'), isEmpty);
      expect(controller.reminderBills, isEmpty);
      expect(controller.findTenants(), isEmpty);
    },
  );
  test('monthly cycle, duplicate period, retry and saved reload', () async {
    final month = DateTime(2027, 2);
    final bill = Bill(
      id: 'new',
      tenantId: 'ana',
      tenantName: 'Ana Santos',
      room: '101',
      month: month,
      due: DateTime(2027, 2, 10),
      charges: {'Rent': 300000, 'Electricity': 45000, 'Water': 15000},
    );
    await controller.publish(bill);
    expect(controller.bill('new').total, 360000);
    await expectLater(controller.publish(bill), throwsStateError);
    final p = Payment('P1', 200000, DateTime(2026, 1, 1));
    await controller.recordPayment('new', p);
    await controller.recordPayment('new', p);
    expect(controller.bill('new').balance, 160000);
    expect(controller.bill('new').payments.length, 1);
    expect(controller.bill('new').status, 'Partial');
    for (final amount in [0, -100, 160100]) {
      await expectLater(
        controller.recordPayment(
          'new',
          Payment('bad$amount', amount, DateTime(2026)),
        ),
        throwsStateError,
      );
    }
    await expectLater(
      controller.recordPayment(
        'new',
        Payment('future', 100, DateTime.now().add(const Duration(days: 1))),
      ),
      throwsStateError,
    );
    await controller.recordPayment(
      'new',
      Payment('P2', 160000, DateTime(2026, 1, 2)),
    );
    final reloaded = RentTrackController(
      LocalRentRepository(SharedPreferencesAsync()),
    );
    await reloaded.load();
    reloaded.signIn('ana');
    expect(reloaded.bill('new').balance, 0);
    expect(reloaded.bill('new').status, 'Paid');
    expect(reloaded.bill('new').overdue(DateTime(2028)), isFalse);
    reloaded.dispose();
  });
  test('inactive tenants preserve original bill and changed rates', () async {
    final old = controller.bill('bill-ana');
    await controller.saveTenant(
      const Tenant(
        id: 'ana',
        name: 'Ana Santos',
        room: '202',
        email: 'ana@example.test',
        rent: 320000,
        active: false,
      ),
    );
    expect(controller.bill('bill-ana').charges['Rent'], 300000);
    expect(controller.bill('bill-ana').room, '101');
    await expectLater(
      controller.publish(
        Bill(
          id: 'inactive',
          tenantId: 'ana',
          tenantName: 'Ana',
          room: '202',
          month: DateTime(2028),
          due: DateTime(2028),
          charges: {'Rent': 320000},
        ),
      ),
      throwsStateError,
    );
    expect(controller.bill(old.id).total, old.total);
  });
  test('boarder view exposes own bills and rejects writes', () async {
    controller.signIn('ana');
    expect(controller.bills.every((b) => b.tenantId == 'ana'), isTrue);
    expect(controller.tenants, isEmpty);
    expect(() => controller.bill('bill-ben'), throwsStateError);
    await expectLater(
      controller.recordPayment('bill-ana', Payment('x', 100, DateTime(2026))),
      throwsStateError,
    );
    await expectLater(
      controller.saveTenant(
        const Tenant(id: 'a', name: 'A', room: '1', email: 'a@a.test', rent: 1),
      ),
      throwsStateError,
    );
    controller.signOut();
    expect(controller.bills, isEmpty);
  });
  test(
    'failed disk write does not publish a payment; concurrent save rejected',
    () async {
      final before = controller.bill('bill-ana').balance;
      disk.fail = true;
      await expectLater(
        controller.recordPayment(
          'bill-ana',
          Payment('fail', 100, DateTime(2026)),
        ),
        throwsStateError,
      );
      expect(controller.bill('bill-ana').balance, before);
      expect(controller.busy, isFalse);
      disk.fail = false;
      disk.hold = Completer<void>();
      final first = controller.recordPayment(
        'bill-ana',
        Payment('first', 100, DateTime(2026)),
      );
      await expectLater(
        controller.recordPayment(
          'bill-ana',
          Payment('second', 100, DateTime(2026)),
        ),
        throwsStateError,
      );
      disk.hold!.complete();
      await first;
      expect(controller.bill('bill-ana').balance, before - 100);
    },
  );
  test('overdue starts after due day and clears when paid', () {
    final b = Bill(
      id: 'd',
      tenantId: 'ana',
      tenantName: 'Ana',
      room: '1',
      month: DateTime(2026, 11),
      due: DateTime(2026, 11, 30),
      charges: {'Rent': 100},
    );
    expect(b.overdue(DateTime(2026, 11, 30, 23)), isFalse);
    expect(b.overdue(DateTime(2026, 12, 1)), isTrue);
    expect(
      b
          .withPayment(Payment('x', 100, DateTime(2026)))
          .overdue(DateTime(2026, 12, 1)),
      isFalse,
    );
  });
}
