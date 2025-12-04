import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/db_pinata.dart';
import '../models/model_pinata.dart';
import 'api_pinata_screen.dart';
import '../services/sync_service.dart';
import '../services/backup_service.dart';

class ScreenFour extends StatefulWidget {
  @override
  _ScreenFourState createState() => _ScreenFourState();
}

class _ScreenFourState extends State<ScreenFour> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();

  List<Pinata> _pedidosPinatas = [];
  bool _mostrarFormulario = false;
  int? _indiceEditando;
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final BackupService _backupService = BackupService();

  // bcof-variables para sincronización
  bool _bcofIsOnline = true;
  bool _bcofIsSyncing = false;
  bool _isBackingUp = false; // Estado para backup

  // Para tabs
  late TabController _tabController;

  final Color _colorPrimario = Color(0xFF6A1B9A);
  final Color _colorSecundario = Color(0xFFAB47BC);
  final Color _colorAcento = Color(0xFF26A69A);
  final Color _colorFondo = Color(0xFFF8F9FA);
  final Color _colorCard = Color(0xFFFFFFFF);
  final Color _textoOscuro = Color(0xFF212121);
  final Color _textoMedio = Color(0xFF757575);
  final Color _textoDestacado = Color(0xFF2E7D32);
  final Color _bordeCard = Color(0xFFE0E0E0);
  final Color _colorSync = Color(0xFF2196F3);
  final Color _colorOffline = Color(0xFFFF9800);
  final Color _colorBackup = Color(0xFF9C27B0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargarPinatas();
    _checkConnectivity();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ✅ NUEVO: Diálogo para seleccionar formato de backup
  Future<void> _mostrarDialogoSeleccionFormato() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.backup, color: _colorBackup),
            SizedBox(width: 12),
            Text(
              'Seleccionar Formato',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: _textoOscuro,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿En qué formato deseas guardar el backup?',
              style: TextStyle(
                color: _textoMedio,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 16),
            _buildFormatoOption(
              icon: Icons.code,
              title: 'Formato JSON',
              subtitle: 'Estructurado, ideal para apps',
              color: Colors.orange,
              value: 'json',
            ),
            SizedBox(height: 12),
            _buildFormatoOption(
              icon: Icons.table_chart,
              title: 'Formato CSV',
              subtitle: 'Tabular, ideal para Excel',
              color: Colors.green,
              value: 'csv',
            ),
            SizedBox(height: 8),
            Divider(),
            SizedBox(height: 8),
            _buildFormatoOption(
              icon: Icons.backup_table,
              title: 'Ambos formatos',
              subtitle: 'Genera JSON y CSV',
              color: _colorBackup,
              value: 'ambos',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancelar',
              style: TextStyle(color: _textoMedio),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ NUEVO: Widget para opción de formato
  Widget _buildFormatoOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required String value,
  }) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop();
        _crearBackupFormatoEspecifico(value);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _textoOscuro,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: _textoMedio,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color),
          ],
        ),
      ),
    );
  }

  // ✅ NUEVO: Backup en formato específico (soporta JSON, CSV y ambos)
  Future<void> _crearBackupFormatoEspecifico(String formato) async {
    print('DEBUG: Iniciando backup en formato: $formato');

    final hasData = await _backupService.hasDataForBackup();
    if (!hasData) {
      _mostrarSnackBar('No hay piñatas para hacer backup');
      return;
    }

    setState(() {
      _isBackingUp = true;
    });

    try {
      if (formato == 'ambos') {
        // Usar el método de backup completo
        final results = await _backupService.createCompleteBackup();

        // Mostrar resumen
        final successful = results['successful'] as List;
        final failed = results['failed'] as List;

        String mensaje = 'Backup completado:\n';
        mensaje += '✅ ${successful.length} formatos generados\n';

        // Detalles de los archivos creados
        for (var item in successful) {
          mensaje += '• ${item['type']}\n';
        }

        if (failed.isNotEmpty) {
          mensaje += '\n❌ ${failed.length} fallidos';
        }

        _mostrarDialogoBackup(
          titulo: 'Backup Completo 📊',
          mensaje: mensaje,
          icono: Icons.backup_table,
          color: _colorBackup,
        );

        _mostrarSnackBar('📊 Backup completado: ${successful.length} archivos');
      } else {
        String filePath;
        String mensaje;
        String tipoArchivo;

        if (formato == 'csv') {
          filePath = await _backupService.saveBackupToFile(format: 'csv');
          mensaje = 'Backup CSV creado exitosamente';
          tipoArchivo = 'CSV';
        } else {
          filePath = await _backupService.saveBackupToFile(format: 'json');
          mensaje = 'Backup JSON creado exitosamente';
          tipoArchivo = 'JSON';
        }

        _mostrarDialogoBackup(
          titulo: 'Backup $tipoArchivo ✅',
          mensaje: '$mensaje\n\nArchivo: ${filePath.split('/').last}',
          icono: Icons.backup,
          color: _colorBackup,
        );

        _mostrarSnackBar('✅ $mensaje');
      }

    } catch (e) {
      print('DEBUG: Error en backup $formato: $e');
      _mostrarSnackBar('❌ Error en backup $formato: $e');
      _mostrarDialogoBackup(
        titulo: 'Error en Backup ❌',
        mensaje: 'No se pudo crear el backup en formato ${formato.toUpperCase()}:\n\n$e',
        icono: Icons.error,
        color: Colors.red,
      );
    } finally {
      setState(() {
        _isBackingUp = false;
      });
    }
  }

  void _mostrarInfoRestauracion() {
    _mostrarDialogoBackup(
      titulo: 'Función de Restauración',
      mensaje: 'La restauración de backups estará disponible en la próxima actualización.\n\nPor ahora, puedes:\n• Crear backups de tus datos\n• Los archivos se guardan en la carpeta de backups de la aplicación\n• Mantén tus backups seguros para futuras restauraciones',
      icono: Icons.info,
      color: _colorAcento,
    );
  }

  // Diálogo de confirmación genérico para BACKUP
  void _mostrarDialogoBackup({
    required String titulo,
    required String mensaje,
    required IconData icono,
    required Color color,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(icono, color: color),
            SizedBox(width: 12),
            Text(
              titulo,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: _textoOscuro,
              ),
            ),
          ],
        ),
        content: Text(
          mensaje,
          style: TextStyle(color: _textoMedio),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Aceptar',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // bcof-verificar estado de conexión
  Future<void> _checkConnectivity() async {
    final syncService = Provider.of<SyncService>(context, listen: false);
    _bcofIsOnline = await syncService.checkConnectivity();
    setState(() {});
  }

  Future<void> _cargarPinatas() async {
    try {
      final pinatas = await _databaseHelper.getPinatas();
      setState(() {
        _pedidosPinatas = pinatas;
      });
    } catch (e) {
      print('Error al cargar piñatas: $e');
      _mostrarSnackBar('Error al cargar las piñatas');
    }
  }

  Future<void> _sincronizarManual() async {
    setState(() {
      _bcofIsSyncing = true;
    });

    try {
      final syncService = Provider.of<SyncService>(context, listen: false);
      await syncService.fullSync();
      await _cargarPinatas();

      _mostrarSnackBar('Sincronización completada');
    } catch (e) {
      _mostrarSnackBar('Error en sincronización: $e');
    } finally {
      setState(() {
        _bcofIsSyncing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Expanded(
              child: Text(
                'Lista de Piñatas',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                ),
              ),
            ),
            _buildStatusIndicator(),
          ],
        ),
        backgroundColor: _colorPrimario,
        elevation: 4,
        iconTheme: IconThemeData(color: Colors.white),
        actions: [
          // ✅ MODIFICADO: Botón de backup que muestra diálogo de selección
          if (_pedidosPinatas.isNotEmpty && !_isBackingUp)
            IconButton(
              icon: Icon(Icons.backup),
              onPressed: _mostrarDialogoSeleccionFormato,
              tooltip: 'Crear Backup',
            ),

          // Indicador de backup en progreso
          if (_isBackingUp)
            Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),

          // bcof-botón de sincronización
          if (_bcofIsOnline && !_bcofIsSyncing)
            IconButton(
              icon: Icon(Icons.sync),
              onPressed: _sincronizarManual,
              tooltip: 'Sincronizar con servidor',
            ),
          if (_bcofIsSyncing)
            Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),

          // Menú para opciones adicionales
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'info') {
                _mostrarInfoRestauracion();
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'info',
                child: Row(
                  children: [
                    Icon(Icons.help_outline, color: _colorAcento),
                    SizedBox(width: 12),
                    Text('Info Restauración'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(
              icon: Icon(Icons.list_alt),
              text: 'Mis Piñatas',
            ),
            Tab(
              icon: Icon(Icons.shopping_cart),
              text: 'Tipos de Piñatas',
            ),
          ],
        ),
      ),
      backgroundColor: _colorFondo,
      body: Stack(
        children: [
          TabBarView(
            controller: _tabController,
            children: [
              _buildLocalPinatasTab(),
              ApiPinataScreen(),
            ],
          ),

          // Overlay para operaciones en progreso
          if (_isBackingUp)
            Container(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(_colorBackup),
                      strokeWidth: 4,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Creando Backup',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Guardando tus piñatas en archivo',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      // FAB simplificado - solo el botón de agregar
      floatingActionButton: _tabController.index == 0 && !_mostrarFormulario
          ? FloatingActionButton(
        onPressed: () {
          setState(() {
            _mostrarFormulario = true;
            _indiceEditando = null;
            _limpiarFormulario();
          });
        },
        backgroundColor: _bcofIsOnline ? _colorAcento : _colorOffline,
        foregroundColor: Colors.white,
        elevation: 4,
        child: Icon(
          _bcofIsOnline ? Icons.add : Icons.wifi_off,
          size: 28,
        ),
        tooltip: _bcofIsOnline ? 'Agregar piñata' : 'Modo sin Conexión - Solo guardado local',
      )
          : null,
    );
  }

  // bcof-indicador de estado de conexión/sincronización
  Widget _buildStatusIndicator() {
    return Row(
      children: [
        if (!_bcofIsOnline)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _colorOffline.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _colorOffline),
            ),
            child: Row(
              children: [
                Icon(Icons.wifi_off, size: 14, color: _colorOffline),
                SizedBox(width: 4),
                Text(
                  'Sin Conexión',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _colorOffline,
                  ),
                ),
              ],
            ),
          ),
        if (_bcofIsSyncing)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _colorSync.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _colorSync),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _colorSync,
                  ),
                ),
                SizedBox(width: 4),
                Text(
                  'SYNC',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _colorSync,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildLocalPinatasTab() {
    return Column(
      children: [
        if (!_bcofIsOnline)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: _colorOffline.withOpacity(0.1),
            child: Row(
              children: [
                Icon(Icons.info, size: 16, color: _colorOffline),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Modo Sin Conexión - Los cambios se guardarán localmente',
                    style: TextStyle(
                      fontSize: 12,
                      color: _colorOffline,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

        AnimatedSwitcher(
          duration: Duration(milliseconds: 300),
          child: _mostrarFormulario ? _buildFormulario() : SizedBox.shrink(),
        ),
        if (!_mostrarFormulario && _pedidosPinatas.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text(
                  'Mis Piñatas',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _textoOscuro,
                  ),
                ),
                SizedBox(width: 10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: _colorSecundario.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _colorSecundario, width: 1),
                  ),
                  child: Text(
                    '${_pedidosPinatas.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _colorPrimario,
                      fontSize: 16,
                    ),
                  ),
                ),
                Spacer(),
                _buildPendingSyncCounter(),
              ],
            ),
          ),
        Expanded(
          child: _buildListaPinatas(),
        ),
      ],
    );
  }

  // bcof-contador de elementos pendientes de sincronización
  Widget _buildPendingSyncCounter() {
    final pendingCount = _pedidosPinatas.where((p) => p.bcofSyncStatus == 'pending').length;
    if (pendingCount == 0) return SizedBox();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _colorSync.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _colorSync),
      ),
      child: Row(
        children: [
          Icon(Icons.pending, size: 14, color: _colorSync),
          SizedBox(width: 4),
          Text(
            '$pendingCount',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _colorSync,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormulario() {
    return Container(
      margin: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _colorCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _indiceEditando != null ? 'Editar Piñata' : 'Agregar Nueva Piñata',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _textoOscuro,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: _textoMedio),
                    onPressed: _cancelarAgregar,
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),

              if (!_bcofIsOnline)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _colorOffline.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _colorOffline),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off, size: 16, color: _colorOffline),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Guardando localmente - Se sincronizará cuando haya conexión',
                          style: TextStyle(
                            fontSize: 12,
                            color: _colorOffline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              SizedBox(height: 16),
              TextFormField(
                controller: _nombreController,
                decoration: InputDecoration(
                  labelText: 'Nombre de la piñata',
                  labelStyle: TextStyle(color: _textoMedio),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario, width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario.withOpacity(0.7), width: 1.5),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                style: TextStyle(color: _textoOscuro),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa el nombre de la piñata';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _descripcionController,
                decoration: InputDecoration(
                  labelText: 'Descripción',
                  labelStyle: TextStyle(color: _textoMedio),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario, width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario.withOpacity(0.7), width: 1.5),
                  ),
                  prefixIcon: Icon(Icons.description, color: _colorSecundario),
                  filled: true,
                  fillColor: Colors.white,
                ),
                style: TextStyle(color: _textoOscuro),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa una descripción';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: _precioController,
                decoration: InputDecoration(
                  labelText: 'Precio',
                  labelStyle: TextStyle(color: _textoMedio),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario, width: 2),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: _colorSecundario.withOpacity(0.7), width: 1.5),
                  ),
                  prefixIcon: Icon(Icons.attach_money, color: _colorSecundario),
                  filled: true,
                  fillColor: Colors.white,
                ),
                style: TextStyle(color: _textoOscuro),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Ingresa el precio';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Ingresa un precio válido';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancelarAgregar,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: _textoMedio, width: 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancelar',
                        style: TextStyle(
                          color: _textoMedio,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _guardarPinata,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _bcofIsOnline ? _colorAcento : _colorOffline,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!_bcofIsOnline) Icon(Icons.wifi_off, size: 18),
                          SizedBox(width: 8),
                          Text(
                            _indiceEditando != null ? 'Actualizar' : 'Guardar',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListaPinatas() {
    if (_pedidosPinatas.isEmpty && !_mostrarFormulario) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cake_outlined,
              size: 80,
              color: _colorSecundario.withOpacity(0.3),
            ),
            SizedBox(height: 20),
            Text(
              'No hay piñatas',
              style: TextStyle(
                fontSize: 20,
                color: _textoMedio,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Presiona el botón + para agregar tu primera piñata',
              style: TextStyle(
                color: _textoMedio.withOpacity(0.8),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            if (!_bcofIsOnline)
              Padding(
                padding: const EdgeInsets.only(top: 20.0),
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _colorOffline.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _colorOffline),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.wifi_off, size: 24, color: _colorOffline),
                      SizedBox(height: 8),
                      Text(
                        'Modo Sin Conexión',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _colorOffline,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Las piñatas se guardarán localmente\ny se sincronizarán cuando recuperes la conexión',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: _colorOffline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: _pedidosPinatas.length,
      itemBuilder: (context, index) {
        final pinata = _pedidosPinatas[index];
        return _buildItemPinata(pinata, index);
      },
    );
  }

  Widget _buildItemPinata(Pinata pinata, int index) {
    final syncStatus = pinata.bcofSyncStatus;
    final Color statusColor = syncStatus == 'pending' ? _colorSync :
    syncStatus == 'synced' ? _textoDestacado : _textoMedio;
    final IconData statusIcon = syncStatus == 'pending' ? Icons.pending :
    syncStatus == 'synced' ? Icons.cloud_done : Icons.cloud_off;

    return Dismissible(
      key: Key('${pinata.id}'),
      background: Container(
        color: Colors.red[400],
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 20),
        child: Icon(Icons.delete, color: Colors.white, size: 30),
      ),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await _mostrarDialogoConfirmacion(index);
      },
      child: Card(
        margin: EdgeInsets.only(bottom: 12),
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        color: _colorCard,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _bordeCard, width: 1),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _colorAcento.withOpacity(0.1),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: _colorAcento, width: 1.5),
              ),
              child: Icon(Icons.cake, color: _colorAcento),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    pinata.nombre,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: _textoOscuro,
                    ),
                  ),
                ),
                Icon(
                  statusIcon,
                  size: 16,
                  color: statusColor,
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pinata.descripcion,
                    style: TextStyle(
                      color: _textoMedio,
                      fontSize: 13,
                    ),
                  ),
                  SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '\$${pinata.precio.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _textoDestacado,
                          fontSize: 16,
                        ),
                      ),
                      Spacer(),
                      if (pinata.bcofUpdatedAt != null)
                        Text(
                          _formatTimestamp(pinata.bcofUpdatedAt!),
                          style: TextStyle(
                            fontSize: 10,
                            color: _textoMedio,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.edit, color: _colorSecundario, size: 24),
                  onPressed: () => _editarPinata(index),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline, color: Colors.red[600], size: 24),
                  onPressed: () => _mostrarDialogoConfirmacion(index),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // bcof-formatear timestamp
  String _formatTimestamp(String timestamp) {
    try {
      final date = DateTime.parse(timestamp);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }

  void _editarPinata(int index) {
    final pinata = _pedidosPinatas[index];

    _nombreController.text = pinata.nombre;
    _descripcionController.text = pinata.descripcion;
    _precioController.text = pinata.precio.toString();

    setState(() {
      _indiceEditando = index;
      _mostrarFormulario = true;
    });
  }

  Future<bool?> _mostrarDialogoConfirmacion(int index) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Eliminar Piñata',
          style: TextStyle(
            color: _textoOscuro,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          '¿Estás seguro de que quieres eliminar esta piñata?',
          style: TextStyle(color: _textoMedio),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancelar',
              style: TextStyle(color: _textoMedio),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(true);
              _eliminarPinata(index);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red[600]),
            child: Text(
              'Eliminar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _guardarPinata() async {
    if (_formKey.currentState!.validate()) {
      try {
        final nuevaPinata = Pinata(
          nombre: _nombreController.text.trim(),
          descripcion: _descripcionController.text.trim(),
          precio: double.parse(_precioController.text.trim()),
        );

        if (_indiceEditando != null) {
          final pinataActualizada = Pinata(
            id: _pedidosPinatas[_indiceEditando!].id,
            nombre: _nombreController.text.trim(),
            descripcion: _descripcionController.text.trim(),
            precio: double.parse(_precioController.text.trim()),
          );

          await _databaseHelper.updatePinata(pinataActualizada);
          _mostrarSnackBar('✏️ Piñata actualizada: ${pinataActualizada.nombre}');
        } else {
          await _databaseHelper.insertPinata(nuevaPinata);
          _mostrarSnackBar('🎉 Piñata agregada: ${nuevaPinata.nombre}');
        }

        await _cargarPinatas();

        setState(() {
          _mostrarFormulario = false;
          _indiceEditando = null;
        });

        _limpiarFormulario();

      } catch (e) {
        print('Error al guardar piñata: $e');
        _mostrarSnackBar('Error al guardar la piñata');
      }
    }
  }

  void _cancelarAgregar() {
    setState(() {
      _mostrarFormulario = false;
      _indiceEditando = null;
    });
    _limpiarFormulario();
  }

  void _eliminarPinata(int index) async {
    try {
      final pinata = _pedidosPinatas[index];
      await _databaseHelper.deletePinata(pinata.id!);
      await _cargarPinatas();

      _mostrarSnackBar('🗑️ Piñata eliminada: ${pinata.nombre}');
    } catch (e) {
      print('Error al eliminar piñata: $e');
      _mostrarSnackBar('Error al eliminar la piñata');
    }
  }

  void _limpiarFormulario() {
    _formKey.currentState?.reset();
    _nombreController.clear();
    _descripcionController.clear();
    _precioController.clear();
  }

  void _mostrarSnackBar(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: _colorAcento,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: EdgeInsets.all(10),
        duration: Duration(seconds: 3),
      ),
    );
  }
}