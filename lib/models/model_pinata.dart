import 'dart:convert';

class Pinata {
  final int? id;
  final String nombre;
  final String descripcion;
  final double precio;
  // Variables para sincronización
  final String? bcofSyncStatus;
  final String? bcofCreatedAt;
  final String? bcofUpdatedAt;

  Pinata({
    this.id,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    this.bcofSyncStatus = 'synced',
    this.bcofCreatedAt,
    this.bcofUpdatedAt,
  });

  factory Pinata.fromJson(Map<String, dynamic> json) {
    return Pinata(
      id: json['id'],
      nombre: json['nombre']?.toString() ?? '',
      descripcion: json['descripcion']?.toString() ?? '',
      precio: json['precio'] is double
          ? json['precio']
          : double.tryParse(json['precio']?.toString() ?? '0') ?? 0.0,
      bcofSyncStatus: json['bcofSyncStatus']?.toString() ?? 'synced',
      bcofCreatedAt: json['bcofCreatedAt']?.toString(),
      bcofUpdatedAt: json['bcofUpdatedAt']?.toString(),
    );
  }

  // Convertir a JSON (para sync/API)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
      'bcofSyncStatus': bcofSyncStatus ?? 'synced',
      'bcofCreatedAt': bcofCreatedAt,
      'bcofUpdatedAt': bcofUpdatedAt,
    };
  }

  // ✅ NUEVO: Para exportación/backup (sin campos internos de sync)
  Map<String, dynamic> toExportJson() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
    };
  }

  // ✅ MÉTODOS EXISTENTES (se mantienen igual)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
      'bcof_sync_status': bcofSyncStatus ?? 'synced',
      'bcof_created_at': bcofCreatedAt,
      'bcof_updated_at': bcofUpdatedAt,
    };
  }

  factory Pinata.fromMap(Map<String, dynamic> map) {
    return Pinata(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? ''),
      nombre: map['nombre']?.toString() ?? '',
      descripcion: map['descripcion']?.toString() ?? '',
      precio: map['precio'] is double
          ? map['precio']
          : double.tryParse(map['precio']?.toString() ?? '0') ?? 0.0,
      bcofSyncStatus: map['bcof_sync_status']?.toString() ?? 'synced',
      bcofCreatedAt: map['bcof_created_at']?.toString(),
      bcofUpdatedAt: map['bcof_updated_at']?.toString(),
    );
  }

  @override
  String toString() {
    return 'Pinata{id: $id, nombre: $nombre, descripcion: $descripcion, precio: $precio, syncStatus: $bcofSyncStatus}';
  }
}

// ✅ NUEVA CLASE: Para manejar el formato de backup
class PinataBackup {
  final String timestamp;
  final int version;
  final List<Pinata> pinatas;

  PinataBackup({
    required this.timestamp,
    required this.version,
    required this.pinatas,
  });

  factory PinataBackup.fromJson(Map<String, dynamic> json) {
    final pinatasList = (json['pinatas'] as List)
        .map((item) => Pinata.fromJson(item))
        .toList();

    return PinataBackup(
      timestamp: json['timestamp'],
      version: json['version'],
      pinatas: pinatasList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp,
      'version': version,
      'pinatas': pinatas.map((pinata) => pinata.toExportJson()).toList(),
    };
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  @override
  String toString() {
    return 'PinataBackup{timestamp: $timestamp, version: $version, pinatas: ${pinatas.length}}';
  }
}