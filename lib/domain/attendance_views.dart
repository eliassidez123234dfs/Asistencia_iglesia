import '../data/models/attendance_record.dart';
import '../data/models/attendance_revision.dart';
import '../data/models/church_service.dart';
import '../data/models/occurrence.dart';
import '../data/models/operator.dart';

/// Culto del día con su conteo (si ya existe) y quién lo registró.
class DayOccurrence {
  const DayOccurrence({
    required this.occurrence,
    required this.service,
    this.record,
    this.recorder,
    this.supporter,
  });

  final Occurrence occurrence;
  final ChurchService service;
  final AttendanceRecord? record;
  final Operator? recorder;
  final Operator? supporter;

  bool get hasRecord => record != null;
}

/// Fila de informe/historial.
class AttendanceRow {
  const AttendanceRow({
    required this.occurrence,
    required this.service,
    required this.record,
    this.recorder,
    this.supporter,
  });

  final Occurrence occurrence;
  final ChurchService service;
  final AttendanceRecord record;
  final Operator? recorder;
  final Operator? supporter;
}

/// Corrección con datos legibles para el historial.
class RevisionView {
  const RevisionView({required this.revision, this.changedBy});

  final AttendanceRevision revision;
  final Operator? changedBy;
}
