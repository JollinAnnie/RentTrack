import '../models/rent_data.dart';

abstract interface class RentRepository {
  Future<RentData?> load();
  Future<void> save(RentData data);
}
