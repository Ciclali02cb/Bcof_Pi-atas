import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/model_pinata.dart';
//db_pinata.dart

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  // bcof-variables para control de sincronización
  static const String _syncTable = 'sync_queue';
  static const String _syncStatusPending = 'pending';
  static const String _syncStatusCompleted = 'completed';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'pinatas_texana.db');
    return await openDatabase(
      path,
      version: 2, // bcof-version incrementada por cambios en schema
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE pinatas(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        precio REAL NOT NULL,
        bcof_sync_status TEXT DEFAULT 'synced',
        bcof_created_at TEXT,
        bcof_updated_at TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE $_syncTable(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        operation TEXT NOT NULL,
        table_name TEXT NOT NULL,
        record_id INTEGER,
        data TEXT NOT NULL,
        bcof_sync_status TEXT DEFAULT '$_syncStatusPending',
        bcof_created_at TEXT
      )
    ''');

    print('Tablas creadas exitosamente');
  }

  Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        print('Iniciando migración de v$oldVersion a v$newVersion');

        await db.execute('''
          ALTER TABLE pinatas ADD COLUMN bcof_sync_status TEXT
        ''');
        await db.execute('''
          ALTER TABLE pinatas ADD COLUMN bcof_created_at TEXT
        ''');
        await db.execute('''
          ALTER TABLE pinatas ADD COLUMN bcof_updated_at TEXT
        ''');
        await db.update('pinatas', {
          'bcof_sync_status': 'synced',
          'bcof_created_at': DateTime.now().toIso8601String(),
          'bcof_updated_at': DateTime.now().toIso8601String()
        });

        // ✅ CREAR TABLA DE SINCRONIZACIÓN
        await db.execute('''
          CREATE TABLE $_syncTable(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            operation TEXT NOT NULL,
            table_name TEXT NOT NULL,
            record_id INTEGER,
            data TEXT NOT NULL,
            bcof_sync_status TEXT DEFAULT '$_syncStatusPending',
            bcof_created_at TEXT
          )
        ''');

        print('Migración completada exitosamente');
      } catch (e) {
        print('Error en migración: $e');
        // ✅ EN CASO DE ERROR, RECREAR LA BASE DE DATOS COMPLETA
        await _recreateDatabase(db);
      }
    }
  }

  // ✅ MÉTODO PARA RECREAR LA BASE DE DATOS EN CASO DE ERROR
  Future<void> _recreateDatabase(Database db) async {
    try {
      await db.execute('DROP TABLE IF EXISTS pinatas');
      await db.execute('DROP TABLE IF EXISTS $_syncTable');
      await _createDatabase(db, 2);
      print('Base de datos recreada exitosamente');
    } catch (e) {
      print('Error al recrear base de datos: $e');
      throw e;
    }
  }

  // ✅ MÉTODO PARA AGREGAR OPERACIÓN A LA COLA DE SYNC
  Future<int> _addToSyncQueue(String operation, String tableName, int? recordId, Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(_syncTable, {
      'operation': operation,
      'table_name': tableName,
      'record_id': recordId,
      'data': jsonEncode(data),
      'bcof_sync_status': _syncStatusPending,
      'bcof_created_at': DateTime.now().toIso8601String()
    });
  }

  Future<int> insertPinata(Pinata pinata) async {
    final db = await database;

    try {
      final pinataData = pinata.toMap();
      final now = DateTime.now().toIso8601String();
      pinataData['bcof_created_at'] = now;
      pinataData['bcof_updated_at'] = now;
      pinataData['bcof_sync_status'] = 'pending';

      print('Insertando piñata: $pinataData');

      final id = await db.insert('pinatas', pinataData);
      print('Piñata insertada con ID: $id');
      await _addToSyncQueue('INSERT', 'pinatas', id, pinataData);

      return id;
    } catch (e) {
      print('Error en insertPinata: $e');
      rethrow;
    }
  }

  // ✅ CONSULTAR TODAS LAS PIÑATAS
  Future<List<Pinata>> getPinatas() async {
    final db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query('pinatas');
      print('${maps.length} piñatas recuperadas de la base de datos');

      final pinatas = List.generate(maps.length, (i) {
        return Pinata.fromMap(maps[i]);
      });

      print('Piñatas convertidas: $pinatas');
      return pinatas;
    } catch (e) {
      print('Error en getPinatas: $e');
      return [];
    }
  }

  // ✅ ACTUALIZAR PIÑATA CON CONTROL DE SYNC
  Future<int> updatePinata(Pinata pinata) async {
    final db = await database;

    try {
      final pinataData = pinata.toMap();
      pinataData['bcof_updated_at'] = DateTime.now().toIso8601String();
      pinataData['bcof_sync_status'] = 'pending';

      final result = await db.update(
        'pinatas',
        pinataData,
        where: 'id = ?',
        whereArgs: [pinata.id],
      );

      print('Piñata actualizada: $result filas afectadas');

      await _addToSyncQueue('UPDATE', 'pinatas', pinata.id, pinataData);

      return result;
    } catch (e) {
      print('Error en updatePinata: $e');
      rethrow;
    }
  }

  // ✅ ELIMINAR PIÑATA CON CONTROL DE SYNC
  Future<int> deletePinata(int id) async {
    final db = await database;

    try {
      // Obtener datos antes de eliminar para la cola de sync
      final pinata = await getPinataById(id);
      if (pinata != null) {
        final pinataData = pinata.toMap();
        await _addToSyncQueue('DELETE', 'pinatas', id, pinataData);
      }

      final result = await db.delete(
        'pinatas',
        where: 'id = ?',
        whereArgs: [id],
      );

      print('Piñata eliminada: $result filas afectadas');
      return result;
    } catch (e) {
      print('Error en deletePinata: $e');
      rethrow;
    }
  }

  // ✅ OBTENER PIÑATA POR ID
  Future<Pinata?> getPinataById(int id) async {
    final db = await database;
    try {
      final List<Map<String, dynamic>> maps = await db.query(
        'pinatas',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (maps.isNotEmpty) {
        return Pinata.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      print('Error en getPinataById: $e');
      return null;
    }
  }

  // ✅ MÉTODOS PARA SINCRONIZACIÓN
  Future<List<Map<String, dynamic>>> getPendingSyncOperations() async {
    final db = await database;
    try {
      return await db.query(
        _syncTable,
        where: 'bcof_sync_status = ?',
        whereArgs: [_syncStatusPending],
      );
    } catch (e) {
      print('Error en getPendingSyncOperations: $e');
      return [];
    }
  }

  Future<void> markSyncOperationCompleted(int syncId) async {
    final db = await database;
    try {
      await db.update(
        _syncTable,
        {'bcof_sync_status': _syncStatusCompleted},
        where: 'id = ?',
        whereArgs: [syncId],
      );
    } catch (e) {
      print('Error en markSyncOperationCompleted: $e');
      rethrow;
    }
  }

  Future<void> updatePinataSyncStatus(int pinataId, String status) async {
    final db = await database;
    try {
      await db.update(
        'pinatas',
        {
          'bcof_sync_status': status,
          'bcof_updated_at': DateTime.now().toIso8601String()
        },
        where: 'id = ?',
        whereArgs: [pinataId],
      );
    } catch (e) {
      print('Error en updatePinataSyncStatus: $e');
      rethrow;
    }
  }

  // ✅ MÉTODO PARA LIMPIAR LA BASE DE DATOS (SOLO PARA DESARROLLO)
  Future<void> clearDatabase() async {
    final db = await database;
    try {
      await db.delete('pinatas');
      await db.delete(_syncTable);
      print('Base de datos limpiada');
    } catch (e) {
      print('Error al limpiar base de datos: $e');
    }
  }
}


// Extensión para convertir Map a JSON
extension MapToJson on Map<String, dynamic> {
  String toJsonString() => jsonEncode(this);
}