import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'controllers/auth_controller.dart';
import 'utils/app_theme.dart';
import 'views/auth/login_view.dart';
import 'views/home/home_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const OrganizaiApp());
}

class OrganizaiApp extends StatefulWidget {
  const OrganizaiApp({super.key});

  @override
  State<OrganizaiApp> createState() => _OrganizaiAppState();
}

class _OrganizaiAppState extends State<OrganizaiApp> {
  final AuthController _authController = AuthController();
  late final Future<bool> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = _authController.checkSavedSession();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Organizai',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: FutureBuilder<bool>(
        future: _sessionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.data == true) {
            return HomeView(authController: _authController);
          }

          return LoginView(authController: _authController);
        },
      ),
    );
  }
}