import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      await _setupFirebaseMessaging();
      _initialized = true;
      print("NotificationService inicializado correctamente");
    } catch (e) {
      print("Error inicializando NotificationService: $e");
    }
  }

  static Future<void> _setupFirebaseMessaging() async {
    await _setupMessageHandlers();
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    print("Estado de permisos: ${settings.authorizationStatus}");

    String? token = await _firebaseMessaging.getToken();
    print("FCM Token: $token");

    if (token != null) {
      _saveTokenForTesting(token);
    }

    // Escuchar cambios en el token
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      print("Token actualizado: $newToken");
      _saveTokenForTesting(newToken);
    });
  }

  static Future<void> _setupMessageHandlers() async {
    // 1. Mensaje cuando la app está en PRIMER PLANO
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("📱 Notificación en PRIMER PLANO recibida");
      print("   Título: ${message.notification?.title}");
      print("   Cuerpo: ${message.notification?.body}");
      print("   Datos: ${message.data}");

      _handleForegroundMessage(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("App abierta desde notificación en SEGUNDO PLANO");
      _handleMessage(message);
    });
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        print("App abierta desde notificación con app CERRADA");
        _handleMessage(message);
      }
    });
  }

  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    // En primer plano, Firebase maneja automáticamente las notificaciones
    // en iOS y Android (dependiendo de la versión)
    print("📲 Notificación en primer plano manejada por el sistema");

    // Puedes mostrar un diálogo personalizado o snackbar si lo deseas
    // _showCustomDialog(message);
  }

  static void _handleMessage(RemoteMessage message) {
    print("📨 Manejo de mensaje en background/cerrado:");
    print("   Datos: ${message.data}");

    // Aquí puedes manejar la navegación basada en los datos
    final data = message.data;
    if (data['screen'] == 'catalogo') {
      print("🔗 Navegar al catálogo");
    } else if (data['screen'] == 'ofertas') {
      print("🔗 Navegar a ofertas");
    }
  }

  static void _saveTokenForTesting(String token) {
    // Guardar el token en un lugar accesible para pruebas
    print("💾 GUARDA ESTE TOKEN PARA PRUEBAS: $token");
  }

  // Método para obtener el token actual (útil para pruebas)
  static Future<String?> getCurrentToken() async {
    return await _firebaseMessaging.getToken();
  }

  static Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
    print("✅ Suscrito al tema: $topic");
  }

  static Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
    print("❌ Desuscrito del tema: $topic");
  }

  // Método adicional para configurar notificaciones en iOS
  static Future<void> configureIOSNotifications() async {
    await _firebaseMessaging.setForegroundNotificationPresentationOptions(
      alert: true, // Mostrar alerta cuando la app está en primer plano
      badge: true, // Actualizar badge
      sound: true, // Reproducir sonido
    );
  }
}