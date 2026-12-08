import 'package:flutter/material.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/task_controller.dart';
import '../../models/task_model.dart';
import '../../services/location_service.dart';
import '../../utils/app_theme.dart';
import '../auth/login_view.dart';
import '../map/map_view.dart';

class HomeView extends StatefulWidget {
  final AuthController authController;

  const HomeView({super.key, required this.authController});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final TaskController _taskController = TaskController();
  final LocationService _locationService = LocationService();

  String get _userEmail => widget.authController.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    if (_userEmail.isNotEmpty) {
      _taskController.loadTasks(_userEmail);
    }
  }

  Future<void> _handleLogout() async {
    await widget.authController.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginView(authController: widget.authController),
      ),
      (_) => false,
    );
  }

  void _openAddTaskModal() {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    var selectedDate = DateTime.now();
    var selectedTime = const TimeOfDay(hour: 14, minute: 0);
    var priority = 'media';
    var category = 'estudos';
    double? lat;
    double? lng;
    var fetchingLocation = false;

    String formatDate(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    String formatTime(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Nova Tarefa',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryBlack,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Título da tarefa',
                        hintText: 'Ex.: Apresentar projeto no IFPI',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: selectedDate,
                                firstDate: DateTime(2024),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) {
                                setModalState(() => selectedDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text(formatDate(selectedDate)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: selectedTime,
                              );
                              if (picked != null) {
                                setModalState(() => selectedTime = picked);
                              }
                            },
                            icon: const Icon(Icons.access_time, size: 18),
                            label: Text(formatTime(selectedTime)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: priority,
                            decoration: const InputDecoration(
                              labelText: 'Prioridade',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'baixa',
                                child: Text('Baixa'),
                              ),
                              DropdownMenuItem(
                                value: 'media',
                                child: Text('Média'),
                              ),
                              DropdownMenuItem(
                                value: 'alta',
                                child: Text('Alta'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setModalState(() => priority = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: category,
                            decoration: const InputDecoration(
                              labelText: 'Categoria',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'estudos',
                                child: Text('Estudos'),
                              ),
                              DropdownMenuItem(
                                value: 'trabalho',
                                child: Text('Trabalho'),
                              ),
                              DropdownMenuItem(
                                value: 'pessoal',
                                child: Text('Pessoal'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) setModalState(() => category = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Local (opcional)',
                        hintText: 'Ex.: IFPI Central, Teresina',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            onPressed: fetchingLocation
                                ? null
                                : () async {
                                    final messenger =
                                        ScaffoldMessenger.of(context);
                                    setModalState(
                                      () => fetchingLocation = true,
                                    );
                                    try {
                                      final pos = await _locationService
                                          .getCurrentPosition();
                                      final addr = await _locationService
                                          .getAddressFromCoordinates(
                                        pos.latitude,
                                        pos.longitude,
                                      );
                                      if (!context.mounted) return;
                                      setModalState(() {
                                        lat = pos.latitude;
                                        lng = pos.longitude;
                                        locationCtrl.text = addr;
                                      });
                                    } catch (e) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            e.toString().replaceFirst(
                                                  'Exception: ',
                                                  '',
                                                ),
                                          ),
                                        ),
                                      );
                                    } finally {
                                      if (context.mounted) {
                                        setModalState(
                                          () => fetchingLocation = false,
                                        );
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.my_location, size: 18),
                            label: Text(
                              fetchingLocation
                                  ? 'Obtendo GPS...'
                                  : 'Usar meu GPS',
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: fetchingLocation
                                ? null
                                : () async {
                                    final query = locationCtrl.text.trim();
                                    if (query.isEmpty) return;
                                    final messenger =
                                        ScaffoldMessenger.of(context);
                                    setModalState(
                                      () => fetchingLocation = true,
                                    );
                                    final point = await _locationService
                                        .getCoordinatesFromAddress(query);
                                    if (!context.mounted) return;
                                    setModalState(() {
                                      fetchingLocation = false;
                                      if (point != null) {
                                        lat = point.latitude;
                                        lng = point.longitude;
                                      }
                                    });
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          point != null
                                              ? 'Coordenadas encontradas no mapa!'
                                              : 'Endereço não localizado.',
                                        ),
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.search, size: 18),
                            label: const Text('Localizar endereço'),
                          ),
                        ),
                      ],
                    ),
                    if (lat != null && lng != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          'Coordenadas vinculadas: ${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;

                        final navigator = Navigator.of(sheetContext);
                        final locText = locationCtrl.text.trim();
                        if (locText.isNotEmpty && (lat == null || lng == null)) {
                          final point = await _locationService
                              .getCoordinatesFromAddress(locText);
                          if (point != null) {
                            lat = point.latitude;
                            lng = point.longitude;
                          }
                        }

                        final task = TaskModel(
                          title: title,
                          date: formatDate(selectedDate),
                          time: formatTime(selectedTime),
                          priority: priority,
                          category: category,
                          locationName: locText.isEmpty ? null : locText,
                          latitude: lat,
                          longitude: lng,
                        );

                        await _taskController.addTask(task, _userEmail);
                        navigator.pop();
                      },
                      child: const Text('Salvar Tarefa'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.authController.currentUser?.name ?? 'Estudante';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Organizai',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              'Olá, $userName',
              style: const TextStyle(fontSize: 12, color: AppTheme.mutedText),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ver Mapa de Tarefas',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MapView(taskController: _taskController),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _handleLogout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddTaskModal,
        backgroundColor: AppTheme.primaryBlack,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Nova Tarefa'),
      ),
      body: ListenableBuilder(
        listenable: _taskController,
        builder: (context, _) {
          final visibleTasks = _taskController.filteredTasks;

          return RefreshIndicator(
            onRefresh: () => _taskController.loadTasks(_userEmail),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                Row(
                  children: [
                    _StatCard(
                      label: 'Total',
                      count: _taskController.totalCount,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Pendentes',
                      count: _taskController.pendingCount,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Concluídas',
                      count: _taskController.completedCount,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: _taskController.setSearchQuery,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por título ou local...',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: _taskController.statusFilter == 'all',
                      onSelected: (_) => _taskController.setStatusFilter('all'),
                    ),
                    ChoiceChip(
                      label: const Text('Pendentes'),
                      selected: _taskController.statusFilter == 'todo',
                      onSelected: (_) =>
                          _taskController.setStatusFilter('todo'),
                    ),
                    ChoiceChip(
                      label: const Text('Concluídas'),
                      selected: _taskController.statusFilter == 'done',
                      onSelected: (_) =>
                          _taskController.setStatusFilter('done'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_taskController.isLoading && visibleTasks.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (visibleTasks.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(
                      child: Text(
                        'Nenhuma tarefa encontrada.\nToque em "+ Nova Tarefa" para começar.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.mutedText),
                      ),
                    ),
                  )
                else
                  ...visibleTasks.map((task) {
                    final isDone = task.status == 'done';
                    return Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppTheme.borderGray),
                      ),
                      child: ListTile(
                        leading: Checkbox(
                          value: isDone,
                          activeColor: AppTheme.primaryBlack,
                          onChanged: (_) => _taskController.toggleTaskStatus(
                            task,
                            _userEmail,
                          ),
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration:
                                isDone ? TextDecoration.lineThrough : null,
                            color: isDone
                                ? AppTheme.mutedText
                                : AppTheme.primaryBlack,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${task.date} • ${task.time} • ${task.priority.toUpperCase()}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            if (task.locationName != null &&
                                task.locationName!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.place,
                                      size: 14,
                                      color: AppTheme.mutedText,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        task.locationName!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.mutedText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () =>
                              _taskController.removeTask(task, _userEmail),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;

  const _StatCard({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderGray),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryBlack,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppTheme.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}