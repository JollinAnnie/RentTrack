import 'boarding_house.dart';

class Tenant {
  final String id, name, room, email;
  final int rent;
  final bool active;
  final String houseId;
  const Tenant({
    required this.id,
    required this.name,
    required this.room,
    required this.email,
    required this.rent,
    this.active = true,
    this.houseId = 'main',
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'room': room,
    'email': email,
    'rent': rent,
    'active': active,
    'houseId': houseId,
  };
  factory Tenant.fromJson(Map<String, dynamic> j) => Tenant(
    id: j['id'],
    name: j['name'],
    room: j['room'],
    email: j['email'],
    rent: j['rent'],
    active: j['active'] ?? true,
    houseId: j['houseId'] ?? BoardingHouse.main.id,
  );
}
