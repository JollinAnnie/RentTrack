import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/rent_data.dart';
import '../models/bill.dart';
import 'rent_repository.dart';

class FirestoreRentRepository implements RentRepository {
  FirestoreRentRepository(this.firestore, String houseCode, {this.boarderEmail})
    : house = firestore.collection('renttrackHouses').doc(houseCode);

  final FirebaseFirestore firestore;
  final DocumentReference<Map<String, dynamic>> house;
  final String? boarderEmail;
  int? _revision;

  DocumentReference<Map<String, dynamic>> get _ledger =>
      house.collection('state').doc('ledger');
  CollectionReference<Map<String, dynamic>> get _boarders =>
      house.collection('boarders');
  DocumentReference<Map<String, dynamic>> get _readDocument =>
      boarderEmail == null ? _ledger : _boarders.doc(boarderEmail);

  RentData _decode(Map<String, dynamic> data) => RentData.fromJson(
    jsonDecode(data['payload'] as String) as Map<String, dynamic>,
  );

  @override
  Future<RentData> load() async {
    final snap = await _readDocument.get(
      const GetOptions(source: Source.server),
    );
    final data = snap.data();
    if (boarderEmail == null) {
      _revision = data?['revision'] as int? ?? 0;
    } else if (data == null) {
      throw StateError(
        'Ask your landlord to link your email to your tenant record.',
      );
    }
    return data == null ? RentData(tenants: [], bills: []) : _decode(data);
  }

  Stream<RentData?> watchBoarder() => _readDocument
      .snapshots(includeMetadataChanges: true)
      .where(
        (snap) => !snap.metadata.isFromCache && !snap.metadata.hasPendingWrites,
      )
      .map((snap) => snap.data() == null ? null : _decode(snap.data()!));

  // A boarder receives only their own profile and invoices, never the ledger.
  Map<String, String> _projections(RentData data) {
    final bills = <String, List<Bill>>{};
    for (final bill in data.bills) {
      (bills[bill.tenantId] ??= []).add(bill);
    }
    return {
      for (final tenant in data.tenants)
        if (tenant.active)
          tenant.email.trim().toLowerCase(): jsonEncode(
            RentData(
              tenants: [tenant],
              bills: bills[tenant.id] ?? [],
              houses: data.houses
                  .where(
                    (house) =>
                        house.id == tenant.houseId ||
                        (bills[tenant.id]?.any(
                              (bill) => bill.houseId == house.id,
                            ) ??
                            false),
                  )
                  .toList(),
            ).toJson(),
          ),
    };
  }

  @override
  Future<void> save(RentData data) async {
    if (boarderEmail != null) {
      throw StateError('Boarder accounts are read-only.');
    }
    final revision = _revision;
    if (revision == null) throw StateError('Open the ledger before saving.');
    final projections = _projections(data);
    if (projections.keys.any(
      (email) =>
          email.isEmpty ||
          email.contains('/') ||
          email == '.' ||
          email == '..' ||
          utf8.encode(email).length > 254,
    )) {
      throw StateError(
        'Enter a valid cloud sign-in email for each active boarder.',
      );
    }
    final payload = jsonEncode(data.toJson());
    if (utf8.encode(payload).length >= 750000 ||
        projections.values.any(
          (value) => utf8.encode(value).length >= 750000,
        )) {
      throw StateError('The school ledger has reached its storage limit.');
    }

    await firestore.runTransaction((transaction) async {
      final previous = (await transaction.get(_ledger)).data();
      if ((previous?['revision'] ?? 0) != revision) {
        throw StateError(
          'The ledger changed on another device. Reopen it before saving.',
        );
      }
      final old = previous == null
          ? <String, String>{}
          : _projections(_decode(previous));
      final changes = {
        ...old.keys,
        ...projections.keys,
      }.where((email) => old[email] != projections[email]).toList();
      if (changes.length > 400) {
        throw StateError('This update has too many boarders for one save.');
      }
      transaction.set(_ledger, {'payload': payload, 'revision': revision + 1});
      for (final email in changes) {
        final projection = projections[email];
        final ref = _boarders.doc(email);
        if (projection == null) {
          transaction.delete(ref);
        } else {
          transaction.set(ref, {'payload': projection});
        }
      }
    });
    _revision = revision + 1;
  }
}
