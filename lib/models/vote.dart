// Represents a single vote record.
class Vote {
  // Creates a Vote object.
  const Vote({
    this.id,
    required this.voterName,
    required this.team,
    required this.createdAt,
  });

  // Unique identifier for the vote.
  // This may be null before the vote is saved in the database.
  final int? id;

  // Name of the person who cast the vote.
  final String voterName;

  // Team selected by the voter.
  final String team;

  // Date and time when the vote was created.
  final DateTime createdAt;

  // Creates a copy of the current Vote object,
  // allowing selected fields to be changed.
  Vote copyWith({
    int? id,
    String? voterName,
    String? team,
    DateTime? createdAt,
  }) {
    return Vote(
      id: id ?? this.id,
      voterName: voterName ?? this.voterName,
      team: team ?? this.team,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Converts the Vote object into a Map.
  // This is useful when saving the vote to a database.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'voter_name': voterName,
      'team': team,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Creates a Vote object from a Map.
  // This is useful when reading vote data from a database.
  factory Vote.fromMap(Map<String, Object?> map) {
    return Vote(
      id: map['id'] as int,
      voterName: map['voter_name'] as String,
      team: map['team'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}