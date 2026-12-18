class Payment {
  final String id;
  final int amount;
  final DateTime date;
  const Payment(this.id, this.amount, this.date);
  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'date': date.toIso8601String(),
  };
  factory Payment.fromJson(Map<String, dynamic> j) =>
      Payment(j['id'], j['amount'], DateTime.parse(j['date']));
}
