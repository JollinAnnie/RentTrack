import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/rent_data.dart';
import 'rent_repository.dart';

class LocalRentRepository implements RentRepository {
  static const storageKey = 'renttrack.data.v1';
  final SharedPreferencesAsync preferences;
  LocalRentRepository(this.preferences);

  @override
  Future<RentData?> load() async {
    final saved = await preferences.getString(storageKey);
    if (saved == null) return null;
    return RentData.fromJson(jsonDecode(saved) as Map<String, dynamic>);
  }

  @override
  Future<void> save(RentData data) =>
      preferences.setString(storageKey, jsonEncode(data.toJson()));
}
