import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organizai_mobile/controllers/auth_controller.dart';
import 'package:organizai_mobile/views/auth/login_view.dart';

void main() {
  testWidgets('Renderiza LoginView com campos e botões principais', (tester) async {
    final authController = AuthController();

    await tester.pumpWidget(
      MaterialApp(
        home: LoginView(authController: authController),
      ),
    );

    expect(find.text('Organizai'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Continuar com Google'), findsOneWidget);

    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('Navega da LoginView para a tela de cadastro ao tocar em Criar conta', (tester) async {
    final authController = AuthController();

    await tester.pumpWidget(
      MaterialApp(
        home: LoginView(authController: authController),
      ),
    );

    await tester.ensureVisible(find.text('Criar conta'));
    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();

    expect(find.text('Continuar com Google'), findsNothing);
    expect(find.byType(TextFormField), findsAtLeastNWidgets(3));
  });
}