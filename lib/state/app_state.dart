import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../core/security.dart';
import '../data/local/app_database.dart';
import '../data/models/operator.dart';
import '../data/repositories/attendance_repository.dart';
import '../data/repositories/audit_repository.dart';
import '../data/repositories/conflicts_repository.dart';
import '../data/repositories/operators_repository.dart';
import '../data/repositories/outbox_repository.dart';
import '../data/repositories/security_repository.dart';
import '../data/repositories/services_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../sync/sync_engine.dart';

/// Estado global: repositorios y banderas de configuración.
class AppState extends ChangeNotifier {
  AppState({
    required this.database,
    required SecureKeyValueStore secureStore,
  }) : security = SecurityRepository(secureStore);

  final AppDatabase database;
  final SecurityRepository security;

  late final SettingsRepository settings;
  late final String deviceId;
  late final OperatorsRepository operators;
  late final ServicesRepository services;
  late final AttendanceRepository attendance;
  late final AuditRepository audit;
  late final OutboxRepository outbox;
  late final ConflictsRepository conflicts;
  late final SyncEngine sync;

  bool ready = false;
  bool hasPin = false;
  bool hasAdmin = false;
  Operator? _sessionOperator;
  bool _adminUnlocked = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  /// Hermano elegido al iniciar la sesión actual.
  Operator? get sessionOperator => _sessionOperator;

  /// Solo el administrador que ya validó su PIN puede abrir administración.
  bool get canManage => (_sessionOperator?.isAdmin ?? false) && _adminUnlocked;

  Future<void> init() async {
    settings = SettingsRepository(database);
    deviceId = await settings.deviceId();
    operators = OperatorsRepository(database, deviceId: deviceId);
    services = ServicesRepository(database, deviceId: deviceId);
    attendance = AttendanceRepository(database, deviceId: deviceId);
    audit = AuditRepository(database);
    outbox = OutboxRepository(database);
    conflicts = ConflictsRepository(database, deviceId: deviceId);
    sync = SyncEngine(
      database: database,
      settings: settings,
      outbox: outbox,
    );
    await refreshSecurity();
    ready = true;
    notifyListeners();
  }

  Future<void> refreshSecurity() async {
    hasPin = await security.isConfigured();
    hasAdmin = (await operators.listActive()).any((o) => o.isAdmin);
    final session = _sessionOperator;
    if (session != null) {
      final updated = await operators.findById(session.id);
      if (updated != null) {
        _sessionOperator = updated;
        if (!updated.active || !updated.isAdmin) _adminUnlocked = false;
      }
    }
    notifyListeners();
  }

  /// Inicia la sesión del hermano elegido en la pantalla inicial.
  void startSession(Operator operator, {bool adminVerified = false}) {
    _sessionOperator = operator;
    _adminUnlocked = operator.isAdmin && adminVerified;
    notifyListeners();
  }

  /// Cierra la sesión y vuelve a la selección de hermano.
  void endSession() {
    _sessionOperator = null;
    _adminUnlocked = false;
    notifyListeners();
  }

  Future<SyncSummary> syncNow() async {
    final summary = await sync.syncNow();
    notifyListeners();
    return summary;
  }

  /// Intenta sincronizar solo si hay URL y clave configuradas.
  Future<SyncSummary> syncIfConfigured() async {
    final url = await settings.get(SettingsRepository.supabaseUrlKey);
    final key = await settings.get(SettingsRepository.supabaseAnonKeyKey);
    if (url == null || url.trim().isEmpty || key == null || key.trim().isEmpty) {
      return const SyncSummary(sent: 0, conflicts: 0, failed: 0, skipped: true);
    }
    return syncNow();
  }

  /// Reintenta al recuperar conectividad (RF-09). No bloquea la interfaz.
  void startConnectivityMonitoring() {
    try {
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        final online = results.any((r) => r != ConnectivityResult.none);
        if (online) unawaited(syncIfConfigured());
      });
    } catch (_) {
      // Si el sistema no expone conectividad, se reintenta al abrir la app.
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
