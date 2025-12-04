import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../database/db_pinata.dart';
import '../models/model_pinata.dart';

class BackupService {
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  static const int backupVersion = 1;

  Future<String> exportToJson() async {
    try {
      print('Obteniendo piñatas de la base de datos.');
      final pinatas = await _databaseHelper.getPinatas();
      print('Piñatas obtenidas: ${pinatas.length}');

      final backup = PinataBackup(
        timestamp: DateTime.now().toIso8601String(),
        version: backupVersion,
        pinatas: pinatas,
      );

      final jsonString = backup.toJsonString();
      print('JSON generado: ${jsonString.length} caracteres');
      return jsonString;
    } catch (e) {
      print('Error en exportToJson: $e');
      throw Exception('Error al exportar datos: $e');
    }
  }

  Future<String> exportToCsv() async {
    try {
      print('Generando archivo CSV...');
      final pinatas = await _databaseHelper.getPinatas();
      if (pinatas.isEmpty) {
        throw Exception('No hay datos para exportar');
      }

      StringBuffer csvBuffer = StringBuffer();
      csvBuffer.writeln('Nombre,Descripción,Precio,Fecha Creación,Estado Sincronización');
      for (final pinata in pinatas) {
        csvBuffer.writeln('"${pinata.nombre}","${pinata.descripcion}",${pinata.precio},${pinata.bcofCreatedAt ?? "N/A"},${pinata.bcofSyncStatus ?? "synced"}');
      }
      final csvString = csvBuffer.toString();
      print('CSV generado: ${csvString.length} caracteres, ${pinatas.length} registros');
      return csvString;
    } catch (e) {
      print('Error en exportToCsv: $e');
      throw Exception('Error al generar CSV: $e');
    }
  }

  // ========== GUARDADO EN ARCHIVO (SOPORTA JSON Y CSV) ==========
  Future<String> saveBackupToFile({String format = 'json'}) async {
    try {
      print('Iniciando guardado de archivo en formato: $format');

      if (Platform.isAndroid) {
        print('Solicitando permisos de almacenamiento');
        var status = await Permission.storage.status;
        print('Estado actual de permisos: $status');
        if (!status.isGranted) {
          status = await Permission.storage.request();
          print('Resultado de solicitud de permisos: $status');

          if (!status.isGranted) {
            print('Permisos denegados, usando almacenamiento interno');
            return await _saveToInternalStorage(format: format);
          }
        }
      }

      try {
        return await _saveToExternalStorage(format: format);
      } catch (e) {
        print('Falló almacenamiento externo, usando interno: $e');
        return await _saveToInternalStorage(format: format);
      }

    } catch (e) {
      print('Error en Guardar el Archivo: $e');
      return await _saveToInternalStorage(format: format);
    }
  }

  // ========== GUARDADO EXTERNO ==========
  Future<String> _saveToExternalStorage({String format = 'json'}) async {
    final data = format == 'csv' ? await exportToCsv() : await exportToJson();
    final directory = await getExternalStorageDirectory();

    if (directory == null) {
      throw Exception('No se pudo acceder al almacenamiento externo');
    }

    final backupDir = Directory('${directory.path}/backups');
    print('Directorio externo: ${backupDir.path}');

    if (!await backupDir.exists()) {
      print('Creando carpeta de backups externa...');
      await backupDir.create(recursive: true);
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = format == 'csv' ? 'csv' : 'json';
    final fileName = 'pinatas_backup_$timestamp.$extension';
    final file = File('${backupDir.path}/$fileName');

    print('Guardando archivo externo: $fileName');
    await file.writeAsString(data);

    print('Archivo guardado exitosamente en externo: ${file.path}');
    return file.path;
  }

  // ========== GUARDADO INTERNO ==========
  Future<String> _saveToInternalStorage({String format = 'json'}) async {
    final data = format == 'csv' ? await exportToCsv() : await exportToJson();
    final directory = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${directory.path}/backups');

    print('Directorio interno: ${backupDir.path}');

    if (!await backupDir.exists()) {
      print('Creando carpeta de backups interna...');
      await backupDir.create(recursive: true);
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final extension = format == 'csv' ? 'csv' : 'json';
    final fileName = 'pinatas_backup_$timestamp.$extension';
    final file = File('${backupDir.path}/$fileName');

    print('Guardando archivo interno: $fileName');
    await file.writeAsString(data);

    print('Archivo guardado exitosamente en interno: ${file.path}');
    return file.path;
  }

  // ========== BACKUP COMPLETO (JSON Y CSV) ==========
  Future<Map<String, dynamic>> createCompleteBackup() async {
    try {
      print('🔄 Iniciando backup completo...');

      final results = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'successful': [],
        'failed': []
      };

      // 1. Backup en JSON local
      try {
        final jsonPath = await saveBackupToFile(format: 'json');
        results['successful'].add({
          'type': 'JSON',
          'path': jsonPath,
          'format': 'json'
        });
        print('✅ Backup JSON completado');
      } catch (e) {
        results['failed'].add({
          'type': 'JSON',
          'error': e.toString()
        });
        print('❌ Error en backup JSON: $e');
      }

      // 2. Backup en CSV local
      try {
        final csvPath = await saveBackupToFile(format: 'csv');
        results['successful'].add({
          'type': 'CSV',
          'path': csvPath,
          'format': 'csv'
        });
        print('✅ Backup CSV completado');
      } catch (e) {
        results['failed'].add({
          'type': 'CSV',
          'error': e.toString()
        });
        print('❌ Error en backup CSV: $e');
      }

      print('📊 Resumen backup: ${results['successful'].length} exitosos, ${results['failed'].length} fallidos');
      return results;

    } catch (e) {
      print('❌ Error en backup completo: $e');
      rethrow;
    }
  }

  // ========== MÉTODOS EXISTENTES ==========
  Future<int> importFromJson(String jsonData) async {
    try {
      final Map<String, dynamic> data = jsonDecode(jsonData);
      final backup = PinataBackup.fromJson(data);
      int importedCount = 0;

      for (final pinata in backup.pinatas) {
        final existing = await _databaseHelper.getPinatas();
        final exists = existing.any((p) =>
        p.nombre == pinata.nombre && p.descripcion == pinata.descripcion);

        if (!exists) {
          final nuevaPinata = Pinata(
            nombre: pinata.nombre,
            descripcion: pinata.descripcion,
            precio: pinata.precio,
            bcofSyncStatus: 'pending',
            bcofCreatedAt: DateTime.now().toIso8601String(),
          );

          await _databaseHelper.insertPinata(nuevaPinata);
          importedCount++;
        }
      }

      return importedCount;
    } catch (e) {
      throw Exception('Error al importar datos: $e');
    }
  }

  Future<bool> hasDataForBackup() async {
    try {
      final pinatas = await _databaseHelper.getPinatas();
      return pinatas.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getBackupStats() async {
    try {
      final pinatas = await _databaseHelper.getPinatas();

      return {
        'totalPinatas': pinatas.length,
        'lastBackup': DateTime.now().toIso8601String(),
        'supportedFormats': ['JSON', 'CSV'],
      };
    } catch (e) {
      return {
        'totalPinatas': 0,
        'lastBackup': null,
        'supportedFormats': ['JSON', 'CSV'],
      };
    }
  }
}