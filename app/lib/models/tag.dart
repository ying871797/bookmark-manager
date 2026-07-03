class Tag {
  final String id;
  final String name;
  final String color;
  final String? description;
  final DateTime createdAt;

  Tag({
    required this.id,
    required this.name,
    this.color = '#2196F3',
    this.description,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Tag.fromMap(Map<String, dynamic> map) {
    return Tag(
      id: map['id'],
      name: map['name'],
      color: map['color'] ?? '#2196F3',
      description: map['description'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  Tag copyWith({
    String? name,
    String? color,
    String? description,
  }) {
    return Tag(
      id: id,
      name: name ?? this.name,
      color: color ?? this.color,
      description: description ?? this.description,
      createdAt: createdAt,
    );
  }
}
