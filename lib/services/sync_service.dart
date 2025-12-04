import 'package:connectivity_plus/connectivity_plus.dart';
import '../database/db_pinata.dart';
import '../services/api_service.dart';
import '../models/model_pinata.dart';
import '../models/api_pinata_model.dart';

class SyncService {
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final ApiService _apiService = ApiService();

  // bcof-variable para control de estado de conexión
  bool _bcofIsSyncing = false;

  // bcof-verificar conectividad
  Future<bool> checkConnectivity() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }

  // bcof-sincronizar datos pendientes
  Future<void> syncPendingOperations() async {
    if (_bcofIsSyncing) return;

    final hasConnection = await checkConnectivity();
    if (!hasConnection) {
      print('Sin conexion - no se puede sincronizar');
      return;
    }

    _bcofIsSyncing = true;

    try {
      final pendingOps = await _databaseHelper.getPendingSyncOperations();

      if (pendingOps.isNotEmpty) {
        print('Sincronizando ${pendingOps.length} operaciones pendientes...');

        final success = await _apiService.syncLocalData(pendingOps);

        if (success) {
          // Marcar operaciones como completadas
          for (final op in pendingOps) {
            await _databaseHelper.markSyncOperationCompleted(op['id']);

            // Actualizar estado de sync en la pinata
            if (op['record_id'] != null) {
              await _databaseHelper.updatePinataSyncStatus(
                  op['record_id'],
                  'synced'
              );
            }
          }

          print('Sincronizacion completada exitosamente');
        }
      }
    } catch (e) {
      print('Error durante la sincronizacion: $e');
    } finally {
      _bcofIsSyncing = false;
    }
  }

  Future<void> fullSync() async {
    final hasConnection = await checkConnectivity();
    if (!hasConnection) {
      print('Sin conexion - sincronizacion completa pospuesta');
      return;
    }
    try {
      print('Iniciando sincronizacion bidireccional...');
      await syncPendingOperations();

      // SE OBTIENE DATOS REMOTOS → BASE DE DATOS LOCAL
      print('Obteniendo datos remotos...');
      final remotePinatas = await _apiService.fetchRemotePinatas();
      print('Obtenidas ${remotePinatas.length} pinatas remotas');

      // AQUI SE COMBINA/ACTUALIZA LOS DATOS LOCALES CON REMOTOS
      if (remotePinatas.isNotEmpty) {
        print('Combinando datos locales con remotos...');
        await _mergeLocalWithRemoteData(remotePinatas);
      }

      print('Sincronizacion bidireccional completada exitosamente');

    } catch (e) {
      print('Error en la sincronizacion completa: $e');
    }
  }

  Future<void> _mergeLocalWithRemoteData(List<ApiPinata> remotePinatas) async {
    try {
      final localPinatas = await _databaseHelper.getPinatas();
      print('Pinatas locales: ${localPinatas.length}');

      int nuevasPinatas = 0;
      int pinatasActualizadas = 0;

      for (final remotePinata in remotePinatas) {
        Pinata? existingLocal;
        try {
          existingLocal = localPinatas.firstWhere(
                  (local) => local.nombre.toLowerCase() == remotePinata.name.toLowerCase()
          );
        } catch (e) {
          existingLocal = null;
        }

        if (existingLocal == null) {
          final newPinata = Pinata(
            nombre: remotePinata.name,
            descripcion: remotePinata.description,
            precio: remotePinata.price,
            bcofSyncStatus: 'synced',
            bcofCreatedAt: DateTime.now().toIso8601String(),
            bcofUpdatedAt: DateTime.now().toIso8601String(),
          );

          await _databaseHelper.insertPinata(newPinata);
          nuevasPinatas++;
          print('Nueva pinata agregada desde remoto: ${remotePinata.name}');

        } else {
          print('Pinata ya existe localmente: ${remotePinata.name}');
          pinatasActualizadas++;
        }
      }
      print('Resumen combinacion: $nuevasPinatas nuevas, $pinatasActualizadas existentes');

    } catch (e) {
      print('Error al combinar datos locales con remotos: $e');
    }
  }

  Future<void> _mergeLocalWithRemoteDataImproved(List<ApiPinata> remotePinatas) async {
    try {
      final localPinatas = await _databaseHelper.getPinatas();
      print('Combinando ${remotePinatas.length} remotas con ${localPinatas.length} locales');

      int nuevas = 0;
      int actualizadas = 0;

      for (final remotePinata in remotePinatas) {
        Pinata? existingLocal;
        try {
          existingLocal = localPinatas.firstWhere(
                  (local) => local.nombre.toLowerCase() == remotePinata.name.toLowerCase()
          );
        } catch (e) {
          // No se encontro, existingLocal permanece null
          existingLocal = null;
        }

        if (existingLocal == null) {
          final newPinata = Pinata(
            nombre: remotePinata.name,
            descripcion: remotePinata.description,
            precio: remotePinata.price,
            bcofSyncStatus: 'synced',
            bcofCreatedAt: DateTime.now().toIso8601String(),
            bcofUpdatedAt: DateTime.now().toIso8601String(),
          );

          await _databaseHelper.insertPinata(newPinata);
          nuevas++;
          print('Agregada desde remoto: ${remotePinata.name}');

        } else {
          // ✅ PINATA EXISTENTE - IMPLEMENTAR LOGICA DE ACTUALIZACION
          bool necesitaActualizar = await _shouldUpdateLocal(existingLocal, remotePinata);

          if (necesitaActualizar) {
            final updatedPinata = Pinata(
              id: existingLocal.id,
              nombre: remotePinata.name,
              descripcion: remotePinata.description,
              precio: remotePinata.price,
              bcofSyncStatus: 'synced',
              bcofCreatedAt: existingLocal.bcofCreatedAt, // Mantener fecha original
              bcofUpdatedAt: DateTime.now().toIso8601String(),
            );

            await _databaseHelper.updatePinata(updatedPinata);
            actualizadas++;
            print('Actualizada desde remoto: ${remotePinata.name}');
          }
        }
      }

      print('Combinacion completada: $nuevas nuevas, $actualizadas actualizadas');

    } catch (e) {
      print('Error en combinacion mejorada: $e');
    }
  }

  // ✅ METODO AUXILIAR PARA DECIDIR SI ACTUALIZAR DATOS LOCALES
  Future<bool> _shouldUpdateLocal(Pinata local, ApiPinata remote) async {
    // Logica para decidir si actualizar:
    // Por ahora, actualizamos siempre para simplificar
    return true;

    // Ejemplo mas avanzado:
    // if (local.bcofUpdatedAt != null && remote.updatedAt != null) {
    //   final localTime = DateTime.parse(local.bcofUpdatedAt!);
    //   final remoteTime = DateTime.parse(remote.updatedAt!);
    //   return remoteTime.isAfter(localTime);
    // }
    // return true;
  }

  // ✅ METODO PARA OBTENER ESTADO DE SINCRONIZACION
  bool get isSyncing => _bcofIsSyncing;

  // ✅ METODO PARA OBTENER ESTADISTICAS DE SYNC
  Future<Map<String, dynamic>> getSyncStats() async {
    final pendingOps = await _databaseHelper.getPendingSyncOperations();
    final localPinatas = await _databaseHelper.getPinatas();

    final pendingCount = localPinatas.where((p) => p.bcofSyncStatus == 'pending').length;
    final syncedCount = localPinatas.where((p) => p.bcofSyncStatus == 'synced').length;

    return {
      'pendingOperations': pendingOps.length,
      'pendingPinatas': pendingCount,
      'syncedPinatas': syncedCount,
      'totalLocalPinatas': localPinatas.length,
      'isOnline': await checkConnectivity(),
    };
  }
}