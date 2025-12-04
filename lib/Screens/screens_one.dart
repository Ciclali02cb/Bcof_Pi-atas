import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import 'screens_two.dart';
import 'screens_tree.dart';

class ScreenOne extends StatelessWidget {
  const ScreenOne({super.key});

  void _testNotification(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(' Probando notificaciones - Revisa la consola'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () {},
        ),
      ),
    );

    // Suscribirse a un tema de prueba
    NotificationService.subscribeToTopic('test_pinatas');
  }

  void _showTokenDialog(BuildContext context) async {
    String? token = await NotificationService.getCurrentToken();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.notifications, color: Colors.purple),
              SizedBox(width: 10),
              Text('Token FCM'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Copia este token para Firebase:'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  token ?? 'Token no disponible',
                  style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Ve a Firebase Console > Messaging > Crear campaña > Dispositivo de prueba',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
            ElevatedButton(
              onPressed: () {
                // Copiar al portapapeles
                if (token != null) {
                  // Aquí puedes agregar la funcionalidad de copiar
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Token listo para copiar de la consola')),
                  );
                }
                Navigator.of(context).pop();
              },
              child: const Text('Copiar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFB597E3),
              Color(0xFFA5F5E8),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              width: 380,
              padding: const EdgeInsets.all(25.0),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.4),
                    spreadRadius: 3,
                    blurRadius: 15,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo de la tienda
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(75),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.3),
                          spreadRadius: 2,
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(75),
                      child: Image.asset(
                        'assets/images/logo_texana.png',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.celebration,
                            size: 60,
                            color: Color(0xFF7B68EE),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'Piñatas "LA TEXANA"',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7B68EE),
                      fontFamily: 'Roboto',
                      shadows: [
                        Shadow(
                          blurRadius: 2.0,
                          color: Colors.white,
                          offset: Offset(1.0, 1.0),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 20),
                  const Text(
                    'En Piñatas "LA TEXANA" nos dedicamos a crear las piñatas más '
                        'divertidas y originales para todas tus celebraciones. '
                        'Contamos con la experiencia necesaria, ofrecemos productos'
                        ' de alta calidad con diseños únicos que harán '
                        'de tu fiesta un evento inolvidable. '
                        '¡Déjanos ser parte de tus momentos felices!',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.justify,
                  ),

                  const SizedBox(height: 35),

                  _buildMenuButton(
                    context,
                    'Ver Catálogo',
                    Icons.visibility,
                    Colors.purple,
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ScreenTwo()),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  _buildMenuButton(
                    context,
                    'Ver Ubicación',
                    Icons.location_on,
                    Colors.blue,
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ScreenTree()),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  _buildMenuButton(
                    context,
                    'Probar Notificaciones',
                    Icons.notifications_active,Colors.orange,
                        () { _testNotification(context); },),
                  const SizedBox(height: 20),

                  _buildMenuButton(
                    context,
                    'Mostrar Token FCM',
                    Icons.vpn_key, Colors.green,
                        () { _showTokenDialog(context);},),
                  const SizedBox(height: 20),

                  _buildMenuButton(
                    context,
                    'Salir',
                    Icons.exit_to_app,
                    Colors.red,
                        () {
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuButton(BuildContext context, String text, IconData icon, Color color, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          minimumSize: const Size(280, 55),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24),
            const SizedBox(width: 12),
            Text(
              text,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}