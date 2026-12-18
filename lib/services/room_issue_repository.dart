import '../models/room_issue.dart';

abstract interface class RoomIssueRepository {
  Stream<List<RoomIssue>> watch({
    required bool landlord,
    required String? email,
  });
  Future<void> submit(RoomIssue issue);
  Future<void> update(String id, IssueStatus status, String reply);
}
