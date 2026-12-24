import 'package:sqflite/sqflite.dart';

/// Fábrica SQLite nativa (Android/iOS/escritorio).
DatabaseFactory createPlatformDatabaseFactory() => databaseFactory;
