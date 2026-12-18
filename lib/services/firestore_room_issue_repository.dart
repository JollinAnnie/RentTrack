import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/room_issue.dart';
import 'room_issue_repository.dart';

class FirestoreRoomIssueRepository implements RoomIssueRepository {
  FirestoreRoomIssueRepository(
    DocumentReference<Map<String, dynamic>> workspace,
    this.userId,
  ) : _issues = workspace.collection('roomIssues');

  final String userId;
  final CollectionReference<Map<String, dynamic>> _issues;

  @override
  Stream<List<RoomIssue>> watch({
    required bool landlord,
    required String? email,
  }) {
    final query = landlord
        ? _issues
        : _issues.where('reporterUid', isEqualTo: userId);
    return query
        .snapshots(includeMetadataChanges: true)
        .where(
          (event) =>
              !event.metadata.isFromCache && !event.metadata.hasPendingWrites,
        )
        .map((event) {
          final issues = event.docs.map((doc) {
            final data = doc.data();
            return RoomIssue.fromJson({
              ...data,
              'id': doc.id,
              'createdAt': (data['createdAt'] as Timestamp)
                  .toDate()
                  .toIso8601String(),
            });
          }).toList();
          return issues..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        });
  }

  @override
  Future<void> submit(RoomIssue issue) {
    final data = issue.toJson()..remove('id');
    return _issues.doc(issue.id).set({
      ...data,
      'reporterUid': userId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> update(String id, IssueStatus status, String reply) =>
      _issues.doc(id).update({
        'status': status.name,
        'reply': reply,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
