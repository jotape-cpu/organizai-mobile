import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../models/task_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class ApiService {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const Duration _timeout = Duration(seconds: 55);

  Future<void> saveSession(String token, UserModel user) async {
    await _storage.write(key: AppConstants.tokenKey, value: token);
    await _storage.write(
      key: AppConstants.userKey,
      value: jsonEncode(user.toJson()),
    );
  }

  Future<String?> getToken() async {
    return await _storage.read(key: AppConstants.tokenKey);
  }

  Future<UserModel?> getSavedUser() async {
    final raw = await _storage.read(key: AppConstants.userKey);
    if (raw == null) return null;
    return UserModel.fromJson(jsonDecode(raw));
  }

  Future<void> clearSession() async {
    await _storage.delete(key: AppConstants.tokenKey);
    await _storage.delete(key: AppConstants.userKey);
  }

  Future<dynamic> _authHeaders() async {
    final token = await getToken();
    return <String, String>{
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<UserModel> register(
    String name,
    String email,
    String password,
  ) async {
    final response = await http
        .post(
          Uri.parse('${AppConstants.baseUrl}/auth/register'),
          headers: <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, String>{
            'name': name,
            'email': email,
            'password': password,
          }),
        )
        .timeout(_timeout);

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode == 200 || response.statusCode == 201) {
      final user = UserModel.fromJson(data['user']);
      await saveSession(data['access_token'], user);
      return user;
    } else {
      throw Exception(data['detail'] ?? 'Erro ao cadastrar usuário.');
    }
  }

  Future<UserModel> login(String email, String password) async {
    final response = await http
        .post(
          Uri.parse('${AppConstants.baseUrl}/auth/login'),
          headers: <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, String>{
            'email': email,
            'password': password,
          }),
        )
        .timeout(_timeout);

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode == 200) {
      final user = UserModel.fromJson(data['user']);
      await saveSession(data['access_token'], user);
      return user;
    } else {
      throw Exception(data['detail'] ?? 'E-mail ou senha incorretos.');
    }
  }

  Future<void> resetPassword(String email, String newPassword) async {
    final response = await http
        .post(
          Uri.parse('${AppConstants.baseUrl}/auth/reset-password'),
          headers: <String, String>{'Content-Type': 'application/json'},
          body: jsonEncode(<String, String>{
            'email': email,
            'new_password': newPassword,
          }),
        )
        .timeout(_timeout);

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode != 200) {
      throw Exception(data['detail'] ?? 'Erro ao redefinir senha.');
    }
  }

  Future<List<TaskModel>> fetchTasks() async {
    final headers = await _authHeaders();
    final response = await http
        .get(Uri.parse('${AppConstants.baseUrl}/tasks'), headers: headers)
        .timeout(_timeout);

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(utf8.decode(response.bodyBytes));
      return list.map((item) => TaskModel.fromJson(item)).toList();
    } else {
      throw Exception('Falha ao carregar tarefas da API.');
    }
  }

  Future<TaskModel> createTask(TaskModel task) async {
    final headers = await _authHeaders();
    final response = await http
        .post(
          Uri.parse('${AppConstants.baseUrl}/tasks'),
          headers: headers,
          body: jsonEncode(task.toJson()),
        )
        .timeout(_timeout);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return TaskModel.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
    } else {
      throw Exception('Erro ao salvar tarefa na nuvem.');
    }
  }

  Future<void> updateTaskStatus(int remoteId, String status) async {
    final headers = await _authHeaders();
    await http
        .patch(
          Uri.parse('${AppConstants.baseUrl}/tasks/$remoteId/status'),
          headers: headers,
          body: jsonEncode(<String, String>{'status': status}),
        )
        .timeout(_timeout);
  }

  Future<void> deleteTask(int remoteId) async {
    final headers = await _authHeaders();
    await http
        .delete(
          Uri.parse('${AppConstants.baseUrl}/tasks/$remoteId'),
          headers: headers,
        )
        .timeout(_timeout);
  }
}