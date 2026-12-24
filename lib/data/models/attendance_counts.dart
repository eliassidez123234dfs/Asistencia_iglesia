/// Desglose de asistentes de una ocurrencia (RF-05, RF-06).
class AttendanceCounts {
  const AttendanceCounts({
    this.children = 0,
    this.teens = 0,
    this.brothers = 0,
    this.sisters = 0,
    this.visitors = 0,
    this.facebook = 0,
    this.youtube = 0,
  });

  static const AttendanceCounts zero = AttendanceCounts();

  static const List<String> columns = [
    'children',
    'teens',
    'brothers',
    'sisters',
    'visitors',
    'facebook',
    'youtube',
  ];

  final int children;
  final int teens;
  final int brothers;
  final int sisters;
  final int visitors;
  final int facebook;
  final int youtube;

  int get total =>
      children +
      teens +
      brothers +
      sisters +
      visitors +
      facebook +
      youtube;

  List<int> get values => [
        children,
        teens,
        brothers,
        sisters,
        visitors,
        facebook,
        youtube,
      ];

  bool get hasNegative => values.any((value) => value < 0);

  AttendanceCounts copyWith({
    int? children,
    int? teens,
    int? brothers,
    int? sisters,
    int? visitors,
    int? facebook,
    int? youtube,
  }) {
    return AttendanceCounts(
      children: children ?? this.children,
      teens: teens ?? this.teens,
      brothers: brothers ?? this.brothers,
      sisters: sisters ?? this.sisters,
      visitors: visitors ?? this.visitors,
      facebook: facebook ?? this.facebook,
      youtube: youtube ?? this.youtube,
    );
  }

  static AttendanceCounts? fromColumns(Map<String, Object?> map) {
    if (columns.every((column) => map[column] == null)) return null;
    return AttendanceCounts(
      children: (map['children'] as int?) ?? 0,
      teens: (map['teens'] as int?) ?? 0,
      brothers: (map['brothers'] as int?) ?? 0,
      sisters: (map['sisters'] as int?) ?? 0,
      visitors: (map['visitors'] as int?) ?? 0,
      facebook: (map['facebook'] as int?) ?? 0,
      youtube: (map['youtube'] as int?) ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AttendanceCounts &&
        other.children == children &&
        other.teens == teens &&
        other.brothers == brothers &&
        other.sisters == sisters &&
        other.visitors == visitors &&
        other.facebook == facebook &&
        other.youtube == youtube;
  }

  @override
  int get hashCode => Object.hash(
        children,
        teens,
        brothers,
        sisters,
        visitors,
        facebook,
        youtube,
      );
}
