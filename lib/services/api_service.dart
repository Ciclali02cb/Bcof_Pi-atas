import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_pinata_model.dart';
import '../models/model_pinata.dart';

class ApiService {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';

  // bcof-variables para endpoints de sincronización
  static const String _syncEndpoint = '/sync';
  static const String _pinatasEndpoint = '/pinatas';

  // Método existente que ya tienes (NO CAMBIAR)
  Future<List<ApiPinata>> fetchPinatas({int page = 1, int limit = 10}) async {
    try {
      await Future.delayed(Duration(milliseconds: 500));
      return _generateRealPinatas(page: page, limit: limit);
    } catch (e) {
      throw Exception('Error al cargar piñatas: $e');
    }
  }

  // bcof-método CORREGIDO para piñatas remotas
  Future<List<ApiPinata>> fetchRemotePinatas() async {
    try {
      // Simular obtención de datos del servidor
      await Future.delayed(Duration(seconds: 1));

      // En una implementación real:
      // final response = await http.get(Uri.parse('$baseUrl$_pinatasEndpoint'));
      // if (response.statusCode == 200) {
      //   final List<dynamic> data = jsonDecode(response.body);
      //   return data.map((item) => ApiPinata.fromJson(item)).toList();
      // }

      return _generateRealPinatas(page: 1, limit: 5); // Solo algunas para demo
    } catch (e) {
      throw Exception('Error al cargar piñatas remotas: $e');
    }
  }

  // bcof-métodos para sincronización
  Future<bool> syncLocalData(List<Map<String, dynamic>> pendingOperations) async {
    try {
      // Simular envío de datos al servidor
      await Future.delayed(Duration(seconds: 2));

      // En una implementación real, enviarías los datos al servidor:
      // final response = await http.post(
      //   Uri.parse('$baseUrl$_syncEndpoint'),
      //   body: jsonEncode({'operations': pendingOperations}),
      //   headers: {'Content-Type': 'application/json'},
      // );

      // if (response.statusCode == 200) {
      print('Sincronización completada para ${pendingOperations.length} operaciones');
      return true;
      // }

      // return false;
    } catch (e) {
      print('Error en sincronización: $e');
      return false;
    }
  }

  // Método auxiliar que ya tienes (NO CAMBIAR)
  List<ApiPinata> _generateRealPinatas({required int page, required int limit}) {
    final List<ApiPinata> pinatas = [];

    // Lista completa de piñatas reales con imágenes apropiadas
    final List<Map<String, dynamic>> todasLasPinatas = [
      {
        'id': '1',
        'name': 'Piñata Estrella Tradicional',
        'description': 'Piñata clásica mexicana de 7 picos, colores vibrantes, ideal para fiestas tradicionales',
        'price': 180.00,
        'imageUrl': 'https://i.pinimg.com/originals/8e/25/67/8e256733d2b5b4849afb4786e75f5897.jpg',
        'category': 'Tradicional',
        'rating': 4.5,
        'stock': 15,
      },
      {
        'id': '2',
        'name': 'Piñata Spider-Man',
        'description': 'Piñata del hombre araña, diseño 3D, perfecta para cumpleaños de superhéroes',
        'price': 250.00,
        'imageUrl': 'https://i.pinimg.com/736x/f4/77/b4/f477b48772340f67be5a57970e96ff8a.jpg',
        'category': 'Superhéroes',
        'rating': 4.3,
        'stock': 8,
      },
      // ... (el resto de tus piñatas existentes)
    ];

    // Calcular índices para la paginación
    final startIndex = (page - 1) * limit;
    final endIndex = startIndex + limit;

    // Verificar si hay más datos
    if (startIndex >= todasLasPinatas.length) {
      return []; // No hay más datos
    }

    // Obtener solo los elementos de la página actual
    final effectiveEndIndex = endIndex < todasLasPinatas.length ? endIndex : todasLasPinatas.length;

    for (int i = startIndex; i < effectiveEndIndex; i++) {
      final data = todasLasPinatas[i];
      pinatas.add(ApiPinata.fromJson(data));
    }

    return pinatas;
  }

  Future<ApiPinata> fetchPinataDetail(String id) async {
    await Future.delayed(Duration(seconds: 1));

    return ApiPinata(
      id: id,
      name: 'Piñata Especial',
      description: 'Piñata de alta calidad con materiales resistentes',
      price: 200.00,
      imageUrl: 'https://images.unsplash.com/photo-1578849272669-35be5e92c1b1?w=300&h=300&fit=crop',
      category: 'Especial',
      rating: 4.5,
      stock: 15,
    );
  }
}