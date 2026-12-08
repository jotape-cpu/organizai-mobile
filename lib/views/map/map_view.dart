import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../controllers/task_controller.dart';
import '../../models/task_model.dart';
import '../../services/location_service.dart';
import '../../utils/app_theme.dart';

class MapView extends StatefulWidget {
  final TaskController taskController;

  const MapView({super.key, required this.taskController});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final LocationService _locationService = LocationService();
  GoogleMapController? _mapController;
  LatLng? _currentUserLatLng;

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

    return markers;
  }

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
              Expanded(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: initialTarget,
                    zoom: 13,
                  ),
                  markers: _buildMarkers(locatedTasks),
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
                        height: 82,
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
                                width: 220,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.backgroundGray,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.borderGray,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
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