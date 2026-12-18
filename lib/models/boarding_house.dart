class BoardingHouse {
  const BoardingHouse({required this.id, required this.name});

  static const main = BoardingHouse(id: 'main', name: 'Main Boarding House');
  final String id;
  final String name;

  Map<String, String> toJson() => {'id': id, 'name': name};

  factory BoardingHouse.fromJson(Map<String, dynamic> json) =>
      BoardingHouse(id: json['id'], name: json['name']);
}
