import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:organizai_mobile/controllers/auth_controller.dart';
import 'package:organizai_mobile/models/task_model.dart';
import 'package:organizai_mobile/models/user_model.dart';
import 'package:organizai_mobile/services/location_service.dart';
import 'package:organizai_mobile/views/auth/login_view.dart';

void main() {
  group('Testes Unitários - Modelos de Dados', () {
    test('TaskModel converte JSON da API e Map do SQLite corretamente', () {
      final apiJson = <String, dynamic>{
        'id': 42,
        'title': 'Apresentar projeto Flutter',
        'date': '2026-12-08',
        'time': '14:00',
        'priority': 'alta',
        'status': 'todo',
        'category': 'estudos',
        'location_name': 'IFPI Central - Teresina',
        'latitude': -5.0892,
        'longitude': -42.8019,
      };

      final task = TaskModel.fromJson(apiJson);

      expect(task.remoteId, 42);
      expect(task.title, 'Apresentar projeto Flutter');
      expect(task.locationName, 'IFPI Central - Teresina');
      expect(task.latitude, -5.0892);

      final sqliteMap = task.toMap('joao@organizai.com');
      expect(sqliteMap['user_email'], 'joao@organizai.com');
      expect(sqliteMap['remote_id'], 42);

      final updated = task.copyWith(status: 'done');
      expect(updated.status, 'done');
      expect(updated.title, task.title);
    });

    test('UserModel serializa e desserializa dados do usuário', () {
      final user = UserModel.fromJson(<String, dynamic>{
        'id': 7,
        'name': 'João Pedro Leal Gomes',
        'email': 'joao@organizai.com',
      });

      expect(user.id, 7);
      expect(user.name, 'João Pedro Leal Gomes');
      expect(user.toJson()['email'], 'joao@organizai.com');
    });

    test('LocationService calcula distância e duração de rota', () async {
      final service = LocationService();
      const origin = LatLng(-5.0892, -42.8019);
      const destination = LatLng(-5.0750, -42.7900);

      final route = await service.calculateRoute(origin, destination);

      expect(route.points.length, greaterThanOrEqualTo(2));
      expect(route.distanceKm, greaterThan(0));
      expect(route.durationMinutes, greaterThan(0));
    });
  });

  group('Testes de Widget e Integração - Autenticação', () {
    testWidgets('LoginView valida campos obrigatórios e exibe opções de acesso',
        (WidgetTester tester) async {
      final authController = AuthController();

      await tester.pumpWidget(
        MaterialApp(
          home: LoginView(authController: authController),
        ),
      );

      expect(find.text('Organizai'), findsOneWidget);
      expect(find.text('Esqueci minha senha'), findsOneWidget);
      expect(find.text('Continuar com Google'), findsOneWidget);

      await tester.tap(find.text('Entrar'));
      await tester.pump();

      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(
        find.text('A senha deve ter pelo menos 4 caracteres'),
        findsOneWidget,
      );
    });
  });
}