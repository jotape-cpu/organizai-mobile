import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../controllers/task_controller.dart';
import '../../models/task_model.dart';
import '../../services/location_service.dart';
import '../../utils/app_theme.dart';

/// Tela de visualização de tarefas no Google Maps com busca de endereços e rotas.
class MapView extends StatefulWidget {
  final TaskController taskController;

  const MapView({super.key, required this.taskController});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final LocationService _locationService = LocationService();
  final TextEditingController _searchController = TextEditingController();

  GoogleMapController? _mapController;
  LatLng? _currentUserLatLng;
  LatLng? _searchedLatLng;
  String? _searchedAddress;

  List<LatLng> _routePoints = [];
  String? _routeSummary;
  bool _isLoadingRoute = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Constrói os marcadores de tarefas, usuário atual e endereço pesquisado.
  Set<Marker> _buildMarkers(List<TaskModel> locatedTasks) {
    final markers = <Marker>{};

    for (var i = 0; i < locatedTasks.length; i++) {
      final task = locatedTasks[i];
      markers.add(
        Marker(
          markerId: MarkerId('task_${task.id ?? i}_${task.title}'),
          position: LatLng(task.latitude!, task.longitude!),
          infoWindow: InfoWindow(
            title: task.title,
            snippet: task.locationName ?? '${task.date} às ${task.time}',
          ),
        ),
      );
    }

    if (_currentUserLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('current_user_location'),
          position: _currentUserLatLng!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(title: 'Minha localização atual'),
        ),
      );
    }

    if (_searchedLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('searched_address'),
          position: _searchedLatLng!,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: InfoWindow(
            title: 'Endereço pesquisado',
            snippet: _searchedAddress ?? '',
          ),
        ),
      );
    }

    return markers;
  }

  /// Centraliza o mapa na posição atual do GPS do usuário.
  Future<void> _goToUserLocation() async {
    try {
      final pos = await _locationService.getCurrentPosition();
      final target = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _currentUserLatLng = target;
      });
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(target, 15),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  /// Busca um endereço digitado e move a câmera do mapa para o local.
  Future<void> _searchAddress() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();
    final point = await _locationService.getCoordinatesFromAddress(query);
    if (!mounted) return;

    if (point == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Endereço não encontrado.')),
      );
      return;
    }

    final target = LatLng(point.latitude, point.longitude);
    setState(() {
      _searchedLatLng = target;
      _searchedAddress = query;
    });

    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(target, 15),
    );
  }

  /// Calcula e desenha a rota da posição atual até o destino selecionado.
  Future<void> _traceRouteTo(LatLng destination, String destinationLabel) async {
    setState(() => _isLoadingRoute = true);

    try {
      LatLng origin;
      if (_currentUserLatLng != null) {
        origin = _currentUserLatLng!;
      } else {
        final pos = await _locationService.getCurrentPosition();
        origin = LatLng(pos.latitude, pos.longitude);
        _currentUserLatLng = origin;
      }

      final result = await _locationService.calculateRoute(origin, destination);
      if (!mounted) return;

      setState(() {
        _routePoints = result.points;
        _routeSummary =
            '$destinationLabel • ${result.distanceKm.toStringAsFixed(1)} km (~${result.durationMinutes} min)';
        _isLoadingRoute = false;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(destination, 14),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingRoute = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _focusTask(TaskModel task) async {
    if (task.latitude == null || task.longitude == null) return;
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(task.latitude!, task.longitude!),
        16,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de Tarefas'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToUserLocation,
        tooltip: 'Centralizar na minha localização atual',
        backgroundColor: AppTheme.primaryBlack,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.my_location),
        label: const Text('Minha localização'),
      ),
      body: ListenableBuilder(
        listenable: widget.taskController,
        builder: (context, _) {
          final locatedTasks = widget.taskController.tasksWithLocation;
          final initialTarget = locatedTasks.isNotEmpty
              ? LatLng(
                  locatedTasks.first.latitude!,
                  locatedTasks.first.longitude!,
                )
              : const LatLng(
                  LocationService.defaultLat,
                  LocationService.defaultLng,
                );

          return Column(
            children: [
              // Barra de busca de endereço
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        label: 'Campo para buscar endereço no mapa',
                        child: TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _searchAddress(),
                          decoration: InputDecoration(
                            hintText: 'Buscar endereço ou local...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchedLatLng != null
                                ? IconButton(
                                    tooltip: 'Traçar rota para o endereço buscado',
                                    icon: const Icon(Icons.directions),
                                    onPressed: () => _traceRouteTo(
                                      _searchedLatLng!,
                                      _searchedAddress ?? 'Destino',
                                    ),
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _searchAddress,
                      tooltip: 'Pesquisar endereço',
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlack,
                      ),
                      icon: const Icon(Icons.arrow_forward, color: Colors.white),
                    ),
                  ],
                ),
              ),
              if (_routeSummary != null || _isLoadingRoute)
                Container(
                  width: double.infinity,
                  color: AppTheme.backgroundGray,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.directions, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isLoadingRoute
                              ? 'Calculando rota...'
                              : _routeSummary!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (!_isLoadingRoute)
                        IconButton(
                          tooltip: 'Limpar rota',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() {
                            _routePoints = [];
                            _routeSummary = null;
                          }),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: initialTarget,
                    zoom: 13,
                  ),
                  markers: _buildMarkers(locatedTasks),
                  polylines: {
                    if (_routePoints.isNotEmpty)
                      Polyline(
                        polylineId: const PolylineId('active_route'),
                        points: _routePoints,
                        color: AppTheme.primaryBlack,
                        width: 5,
                      ),
                  },
                  myLocationButtonEnabled: false,
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                ),
              ),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                child: locatedTasks.isEmpty
                    ? const Row(
                        children: [
                          Icon(Icons.info_outline, color: AppTheme.mutedText),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Nenhuma tarefa com localização cadastrada ainda.',
                              style: TextStyle(color: AppTheme.mutedText),
                            ),
                          ),
                        ],
                      )
                    : SizedBox(
                        height: 88,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: locatedTasks.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final task = locatedTasks[index];
                            return InkWell(
                              onTap: () => _focusTask(task),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 250,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.backgroundGray,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.borderGray,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            task.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            task.locationName ??
                                                '${task.latitude!.toStringAsFixed(4)}, ${task.longitude!.toStringAsFixed(4)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.mutedText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Calcular rota até ${task.title}',
                                      icon: const Icon(Icons.directions),
                                      onPressed: () => _traceRouteTo(
                                        LatLng(task.latitude!, task.longitude!),
                                        task.title,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}