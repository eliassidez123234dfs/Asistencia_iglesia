import 'package:uuid/uuid.dart';

const Uuid _uuid = Uuid();

/// Genera un identificador estable y único en el dispositivo.
String newId() => _uuid.v4();
