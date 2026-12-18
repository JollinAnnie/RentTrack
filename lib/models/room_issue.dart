enum IssueStatus {
  submitted('Submitted'),
  inProgress('In progress'),
  resolved('Resolved');

  const IssueStatus(this.label);
  final String label;
}

class RoomIssue {
  const RoomIssue({
    required this.id,
    required this.email,
    required this.boarder,
    required this.houseId,
    required this.house,
    required this.room,
    required this.subject,
    required this.description,
    required this.createdAt,
    this.status = IssueStatus.submitted,
    this.reply = '',
  });

  final String id,
      email,
      boarder,
      houseId,
      house,
      room,
      subject,
      description,
      reply;
  final DateTime createdAt;
  final IssueStatus status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'boarder': boarder,
    'houseId': houseId,
    'house': house,
    'room': room,
    'subject': subject,
    'description': description,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'reply': reply,
  };

  factory RoomIssue.fromJson(Map<String, dynamic> json) => RoomIssue(
    id: json['id'],
    email: json['email'],
    boarder: json['boarder'],
    houseId: json['houseId'],
    house: json['house'],
    room: json['room'],
    subject: json['subject'],
    description: json['description'],
    createdAt: DateTime.parse(json['createdAt']),
    status: IssueStatus.values.byName(json['status']),
    reply: json['reply'],
  );
}
