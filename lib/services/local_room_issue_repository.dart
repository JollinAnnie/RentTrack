import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/room_issue.dart';
import 'room_issue_repository.dart';

class LocalRoomIssueRepository implements RoomIssueRepository {
  LocalRoomIssueRepository(this.preferences);
  final SharedPreferencesAsync preferences;
  final _changes = StreamController<void>.broadcast();
  static const _key = 'renttrack.roomIssues.v1';
  bool _saving = false;

  Future<List<RoomIssue>> _read() async {
    final records =
        jsonDecode(await preferences.getString(_key) ?? '[]') as List;
    return records
        .map((data) => RoomIssue.fromJson(Map<String, dynamic>.from(data)))
        .toList();
  }

  @override
  Stream<List<RoomIssue>> watch({
    required bool landlord,
    required String? email,
  }) async* {
    List<RoomIssue> visible(List<RoomIssue> issues) =>
        issues.where((issue) => landlord || issue.email == email).toList();
    yield visible(await _read());
    yield* _changes.stream.asyncMap((_) async => visible(await _read()));
  }

  Future<void> _save(List<RoomIssue> Function(List<RoomIssue>) change) async {
    if (_saving) throw StateError('Please wait for the current save.');
    _saving = true;
    try {
      final issues = change(await _read());
      await preferences.setString(
        _key,
        jsonEncode(issues.map((issue) => issue.toJson()).toList()),
      );
      if (!_changes.isClosed) _changes.add(null);
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> submit(RoomIssue issue) => _save((issues) => [issue, ...issues]);

  @override
  Future<void> update(String id, IssueStatus status, String reply) => _save(
    (issues) => issues
        .map(
          (issue) => issue.id == id
              ? RoomIssue.fromJson({
                  ...issue.toJson(),
                  'status': status.name,
                  'reply': reply,
                })
              : issue,
        )
        .toList(),
  );

  void dispose() => unawaited(_changes.close());
}
