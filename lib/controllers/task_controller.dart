import 'package:flutter/foundation.dart';
import '../models/task_model.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';

class TaskController extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DatabaseService _dbService = DatabaseService.instance;

  List<TaskModel> tasks = [];
  bool isLoading = false;
  String? errorMessage;
  String searchQuery = '';
  String statusFilter = 'all';

  List<TaskModel> get filteredTasks {
    return tasks.where((task) {
      final matchesStatus =
          statusFilter == 'all' || task.status == statusFilter;
      final q = searchQuery.toLowerCase().trim();
      final matchesSearch = q.isEmpty ||
          task.title.toLowerCase().contains(q) ||
          (task.locationName?.toLowerCase().contains(q) ?? false);
      return matchesStatus && matchesSearch;
    }).toList();
  }

  List<TaskModel> get tasksWithLocation {
    return tasks
        .where((task) => task.latitude != null && task.longitude != null)
        .toList();
  }

  int get totalCount => tasks.length;
  int get completedCount => tasks.where((t) => t.status == 'done').length;
  int get pendingCount => tasks.where((t) => t.status != 'done').length;

  Future<void> loadTasks(String userEmail) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    tasks = await _dbService.getTasksByUser(userEmail);
    notifyListeners();

    try {
      final remoteTasks = await _apiService.fetchTasks();
      await _dbService.syncTasksFromApi(remoteTasks, userEmail);
      tasks = await _dbService.getTasksByUser(userEmail);
    } catch (_) {
      // Mantém os dados locais do SQLite caso o servidor esteja a iniciar ou offline
    }

    isLoading = false;
    notifyListeners();
  }

  Future<bool> addTask(TaskModel task, String userEmail) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      TaskModel taskToSave = task;
      try {
        final createdRemote = await _apiService.createTask(task);
        taskToSave = task.copyWith(remoteId: createdRemote.remoteId);
      } catch (_) {}

      await _dbService.insertTask(taskToSave, userEmail);
      tasks = await _dbService.getTasksByUser(userEmail);
      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleTaskStatus(TaskModel task, String userEmail) async {
    final nextStatus = task.status == 'done' ? 'todo' : 'done';
    if (task.id != null) {
      await _dbService.updateTaskStatus(task.id!, nextStatus);
    }
    if (task.remoteId != null) {
      try {
        await _apiService.updateTaskStatus(task.remoteId!, nextStatus);
      } catch (_) {}
    }
    tasks = await _dbService.getTasksByUser(userEmail);
    notifyListeners();
  }

  Future<void> removeTask(TaskModel task, String userEmail) async {
    if (task.id != null) {
      await _dbService.deleteTask(task.id!);
    }
    if (task.remoteId != null) {
      try {
        await _apiService.deleteTask(task.remoteId!);
      } catch (_) {}
    }
    tasks = await _dbService.getTasksByUser(userEmail);
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setStatusFilter(String filter) {
    statusFilter = filter;
    notifyListeners();
  }
}