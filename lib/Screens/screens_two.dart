import 'package:bcof_pinatas/Screens/screens_tree.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

class ScreenTwo extends StatefulWidget {
  const ScreenTwo({super.key});

  @override
  State<ScreenTwo> createState() => _ScreenTwoState();
}

class _ScreenTwoState extends State<ScreenTwo> {
  final ImagePicker _picker = ImagePicker();
  final List<Map<String, dynamic>> _pinatas = [
    {'name': 'Spiderman', 'image': 'assets/images/spiterman.jpg', 'price': '\$280', 'isZoomed': false},
    {'name': 'Numéricas', 'image': 'assets/images/num_cinco.jpg', 'price': '\$250', 'isZoomed': false},
    {'name': 'Sonic', 'image': 'assets/images/sonic.jpg', 'price': '\$300', 'isZoomed': false},
    {'name': 'Bautizo', 'image': 'assets/images/angellita.jpg', 'price': '\$180', 'isZoomed': false},
    {'name': 'Caballo', 'image': 'assets/images/caballo.jpg', 'price': '\$320', 'isZoomed': false},
    {'name': 'Unicornio', 'image': 'assets/images/unicornio.jpg', 'price': '\$350', 'isZoomed': false},
    {'name': 'Tematica Sonic', 'image': 'assets/images/cara_sonic.jpg', 'price': '\$220', 'isZoomed': false},
    {'name': 'Vaquita', 'image': 'assets/images/vaquita.jpg', 'price': '\$200', 'isZoomed': false},
  ];

  int? _zoomedIndex;

  // Controladores para los textos de nombre y precio personalizados
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  Future<void> _takePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 600,
        imageQuality: 85,
      );

      if (photo != null) {
        _showAddPinataDialog(File(photo.path));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al tomar foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showAddPinataDialog(File capturedImage) {
    _nameController.clear();
    _priceController.clear();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Agregar Piñata Personalizada',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.purple,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.purple, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  image: DecorationImage(
                    image: FileImage(capturedImage),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la piñata',
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.purple),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.purple),
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (_nameController.text.isNotEmpty && _priceController.text.isNotEmpty) {
                  _addCapturedImageToPinatas(
                    capturedImage,
                    _nameController.text,
                    '\$${_priceController.text}',
                  );
                  Navigator.of(context).pop();

                  _saveImageLocally(capturedImage);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Por favor ingresa nombre y precio'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Agregar al Catálogo'),
            ),
          ],
        );
      },
    );
  }

  void _addCapturedImageToPinatas(File image, String name, String price) {
    String uniqueId = 'custom_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _pinatas.add({
        'name': name,
        'image': image.path,
        'price': price,
        'isZoomed': false,
        'isCustom': true,
        'id': uniqueId,
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('¡"$name" agregada al catálogo! 🎉'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleZoom(int index) {
    setState(() {
      if (_zoomedIndex == index) {
        // Si ya está zoomed, cerrarlo
        _zoomedIndex = null;
      } else {
        // Abrir nuevo zoom
        _zoomedIndex = index;
      }
    });
  }

  void _removeCustomPinata(int index) {
    if (_pinatas[index]['isCustom'] == true) {
      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              'Eliminar Piñata',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              '¿Estás seguro de que quieres eliminar "${_pinatas[index]['name']}"?',
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _pinatas.removeAt(index);
                    if (_zoomedIndex == index) {
                      _zoomedIndex = null;
                    } else if (_zoomedIndex != null && _zoomedIndex! > index) {
                      _zoomedIndex = _zoomedIndex! - 1;
                    }
                  });
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Piñata eliminada'),
                      backgroundColor: Colors.red,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                ),
                child: const Text('Eliminar'),
              ),
            ],
          );
        },
      );
    }
  }

  Future<void> _saveImageLocally(File image) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imagePath = '${directory.path}/pinata_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await image.copy(imagePath);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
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
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.only(top: 40, left: 16, right: 16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, size: 35),
                    color: Colors.black,
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'CATÁLOGO DE PIÑATAS',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          shadows: [
                            Shadow(
                              blurRadius: 5.0,
                              color: Colors.white,
                              offset: Offset(2.0, 2.0),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),

            // Botones
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton('COMPRAR', Icons.shopping_cart, Colors.white, const Color(0xFF7B68EE), () {}),
                  _buildActionButton(
                      'AGREGAR PIÑATA',
                      Icons.camera_alt,
                      const Color(0xFF4CAF50),
                      Colors.white, _takePicture),
                  _buildActionButton('UBICACIÓN', Icons.location_on, const Color(0xFF7B68EE), Colors.white, () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const ScreenTree()));
                  }),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Contenido principal
            Expanded(
              child: _zoomedIndex != null
                  ? _buildZoomedView()
                  : _buildNormalView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String text, IconData icon, Color backgroundColor, Color textColor, VoidCallback onPressed) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          label: Text(
            text,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: backgroundColor,
            foregroundColor: textColor,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
            elevation: 8,
            shadowColor: Colors.purple.withOpacity(0.3),
          ),
        ),
      ),
    );
  }

  Widget _buildNormalView() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              childAspectRatio: 0.8,
              children: List.generate(_pinatas.length, (index) {
                return _buildPinataCard(index, false);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildZoomedView() {
    final pinata = _pinatas[_zoomedIndex!];
    return Stack(
      children: [
        // Fondo semitransparente
        Container(
          color: Colors.black.withOpacity(0.7),
        ),

        // Contenido del zoom
        Column(
          children: [
            // Espacio superior
            const SizedBox(height: 50),

            // Botón de cerrar
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 20),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.9),
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => _toggleZoom(_zoomedIndex!),
                  ),
                ),
              ),
            ),

            // Imagen ampliada
            Expanded(
              child: Center(
                child: Hero(
                  tag: 'pinata_${_zoomedIndex}',
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.9,
                    height: MediaQuery.of(context).size.width * 0.9,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: pinata['isCustom'] == true ? Colors.red : Colors.purple,
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 2,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: pinata['isCustom'] == true
                          ? Image.file(File(pinata['image']), fit: BoxFit.cover)
                          : Image.asset(pinata['image'], fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),

            // Información de la piñata
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    pinata['name'],
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    pinata['price'],
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  if (pinata['isCustom'] == true) ...[
                    const SizedBox(height: 10),
                    const Text(
                      '🎊 Piñata Personalizada 🎊',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  const SizedBox(height: 15),
                  Text(
                    'Toca en cualquier lugar para cerrar',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        // Gestor de toques para cerrar
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _toggleZoom(_zoomedIndex!),
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPinataCard(int index, bool isZoomed) {
    final pinata = _pinatas[index];
    return GestureDetector(
      onTap: () => _toggleZoom(index),
      onLongPress: pinata['isCustom'] == true ? () => _removeCustomPinata(index) : null,
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.3),
                spreadRadius: 2,
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFFB597E3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: pinata['isCustom'] == true ? Colors.red : Colors.transparent,
                        width: pinata['isCustom'] == true ? 3 : 0,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: pinata['isCustom'] == true
                          ? Image.file(File(pinata['image']), fit: BoxFit.cover)
                          : Image.asset(pinata['image'], fit: BoxFit.cover),
                    ),
                  ),
                  if (pinata['isCustom'] == true)
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  pinata['name'],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: pinata['isCustom'] == true ? Colors.red : Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                pinata['price'],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: pinata['isCustom'] == true ? Colors.orange : Colors.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}