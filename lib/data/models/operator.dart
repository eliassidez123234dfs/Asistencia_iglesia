import '../../core/dates.dart';

/// Hermano de recepción que puede registrar asistencia.
class Operator {
  const Operator({
    required this.id,
    required this.name,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
    this.isAdmin = false,
    this.revision = 1,
  });

  final String id;
  final String name;
  final bool active;
  final bool isAdmin;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;

  Operator copyWith({
    String? name,
    bool? active,
    bool? isAdmin,
    DateTime? updatedAt,
    int? revision,
  }) {
    return Operator(
      id: id,
      name: name ?? this.name,
      active: active ?? this.active,
      isAdmin: isAdmin ?? this.isAdmin,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'active': active ? 1 : 0,
        'is_admin': isAdmin ? 1 : 0,
        'created_at': isoDateTime(createdAt),
        'updated_at': isoDateTime(updatedAt),
        'revision': revision,
      };

  factory Operator.fromMap(Map<String, Object?> map) => Operator(
        id: map['id']! as String,
        name: map['name']! as String,
        active: (map['active'] as int? ?? 1) == 1,
        isAdmin: (map['is_admin'] as int? ?? 0) == 1,
        createdAt: parseIsoDateTime(map['created_at']! as String),
        updatedAt: parseIsoDateTime(map['updated_at']! as String),
        revision: map['revision'] as int? ?? 1,
      );
}
