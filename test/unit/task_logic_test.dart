import 'package:flutter_test/flutter_test.dart';
import 'package:organizai_mobile/controllers/task_controller.dart';
import 'package:organizai_mobile/models/task_model.dart';

void main() {
  group('TaskModel e TaskController', () {
    test('instancia TaskModel e calcula filtros e contadores no controller', () {
      final controller = TaskController();
      controller.tasks.addAll([
        TaskModel(
          id: 1,
          title: 'Revisar API FastAPI',
          date: '2026-12-08',
          time: '10:00',
          priority: 'alta',
          category: 'trabalho',
          status: 'todo',
          locationName: 'Escritório',
        ),
        TaskModel(
          id: 2,
          title: 'Entregar trabalho no IFPI',
          date: '2026-12-09',
          time: '15:00',
          priority: 'media',
          category: 'estudos',
          status: 'done',
          locationName: 'Teresina',
        ),
      ]);

      expect(controller.totalCount, 2);
      expect(controller.pendingCount, 1);
      expect(controller.completedCount, 1);

      controller.setStatusFilter('done');
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.title, 'Entregar trabalho no IFPI');

      controller.setStatusFilter('all');
      controller.setSearchQuery('fastapi');
      expect(controller.filteredTasks.length, 1);
      expect(controller.filteredTasks.first.id, 1);
    });
  });
}