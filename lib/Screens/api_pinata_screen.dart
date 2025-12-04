import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/api_pinata_model.dart';

class ApiPinataScreen extends StatefulWidget {
  @override
  _ApiPinataScreenState createState() => _ApiPinataScreenState();
}

class _ApiPinataScreenState extends State<ApiPinataScreen> {
  final ApiService _apiService = ApiService();
  List<ApiPinata> _pinatas = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';

  // Para paginación - CORREGIDO
  int _currentPage = 1;
  final int _itemsPerPage = 6; // Menos items por página para mejor testing
  bool _hasMore = true;
  bool _isLoadingMore = false;

  final Color _colorPrimario = Color(0xFF6A1B9A);
  final Color _colorSecundario = Color(0xFFAB47BC);
  final Color _colorAcento = Color(0xFF26A69A);
  final Color _colorFondo = Color(0xFFF8F9FA);

  @override
  void initState() {
    super.initState();
    _loadPinatas();
  }

  Future<void> _loadPinatas({bool loadMore = false}) async {
    try {
      if (!loadMore) {
        setState(() {
          _isLoading = true;
          _hasError = false;
          _pinatas = []; // Limpiar lista al recargar
        });
      } else {
        setState(() {
          _isLoadingMore = true;
        });
      }

      final newPinatas = await _apiService.fetchPinatas(
        page: loadMore ? _currentPage + 1 : 1,
        limit: _itemsPerPage,
      );

      setState(() {
        if (loadMore) {
          _pinatas.addAll(newPinatas);
          _currentPage++;
        } else {
          _pinatas = newPinatas;
          _currentPage = 1;
        }

        _hasMore = newPinatas.isNotEmpty && newPinatas.length == _itemsPerPage;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _hasError = true;
        _errorMessage = 'No se pudieron cargar las piñatas';
      });
    }
  }

  Future<void> _refreshData() async {
    _currentPage = 1;
    await _loadPinatas();
  }

  // CORREGIDO: Detectar cuando llegar al final
  void _onScroll() {
    if (!_isLoadingMore && _hasMore) {
      final scrollController = PrimaryScrollController.of(context);
      if (scrollController.hasClients) {
        final maxScroll = scrollController.position.maxScrollExtent;
        final currentScroll = scrollController.position.pixels;

        // Cargar más cuando esté cerca del final
        if (currentScroll >= maxScroll - 100) {
          _loadPinatas(loadMore: true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _colorFondo,
      body: NotificationListener<ScrollNotification>(
        onNotification: (scrollNotification) {
          if (scrollNotification is ScrollEndNotification) {
            _onScroll();
          }
          return false;
        },
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _pinatas.isEmpty) {
      return _buildLoadingIndicator();
    }

    if (_hasError && _pinatas.isEmpty) {
      return _buildErrorWidget();
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      backgroundColor: _colorAcento,
      color: Colors.white,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: _pinatas.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _pinatas.length && _hasMore) {
            return _buildLoadMoreIndicator();
          }

          if (index < _pinatas.length) {
            return _buildPinataItem(_pinatas[index]);
          }

          return SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildPinataItem(ApiPinata pinata) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Color(0xFFE0E0E0), width: 1),
        ),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          leading: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: NetworkImage(pinata.imageUrl),
                fit: BoxFit.cover,
              ),
              color: _colorSecundario.withOpacity(0.1),
            ),
          ),
          title: Text(
            pinata.name,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: Color(0xFF212121),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 6),
              Text(
                pinata.description,
                style: TextStyle(
                  color: Color(0xFF757575),
                  fontSize: 13,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 16),
                  SizedBox(width: 4),
                  Text(
                    pinata.rating.toStringAsFixed(1),
                    style: TextStyle(
                      color: Color(0xFF757575),
                      fontSize: 12,
                    ),
                  ),
                  SizedBox(width: 12),
                  Icon(Icons.attach_money, color: _colorAcento, size: 16),
                  SizedBox(width: 4),
                  Text(
                    '\$${pinata.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: Color(0xFF2E7D32),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.inventory_2, color: _colorSecundario, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Stock: ${pinata.stock}',
                    style: TextStyle(
                      color: Color(0xFF757575),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _colorPrimario.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _colorPrimario),
            ),
            child: Text(
              pinata.category,
              style: TextStyle(
                color: _colorPrimario,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_colorAcento),
          ),
          SizedBox(height: 16),
          Text(
            'Cargando piñatas...',
            style: TextStyle(
              color: Color(0xFF757575),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMoreIndicator() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(_colorAcento),
            ),
            SizedBox(height: 8),
            Text(
              'Cargando más piñatas...',
              style: TextStyle(
                color: Color(0xFF757575),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red.withOpacity(0.6),
          ),
          SizedBox(height: 16),
          Text(
            'Error al cargar piñatas',
            style: TextStyle(
              fontSize: 18,
              color: Color(0xFF212121),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF757575),
                fontSize: 14,
              ),
            ),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: _refreshData,
            style: ElevatedButton.styleFrom(
              backgroundColor: _colorAcento,
              foregroundColor: Colors.white,
            ),
            child: Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}