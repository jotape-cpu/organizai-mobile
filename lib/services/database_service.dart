import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('organizai_local.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id INTEGER,
        user_email TEXT NOT NULL,
        title TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        priority TEXT NOT NULL,
        status TEXT NOT NULL,
        category TEXT NOT NULL,
        location_name TEXT,
        latitude REAL,
        longitude REAL
      )
    ''');
  }

  /// Gera hash SHA-256 para proteger senhas armazenadas localmente
  String hashPassword(String password) {
    final bytes = utf8.encode('organizai_salt_$password');
    return sha256.convert(bytes).toString();
  }

  Future<UserModel> registerLocalUser(String name, String email, String password) async {
    final db = await database;
    final id = await db.insert(
      'users',
      {
        'name': name,
        'email': email.toLowerCase().trim(),
        'password_hash': hashPassword(password),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return UserModel(id: id, name: name, email: email.toLowerCase().trim());
  }

  Future<UserModel?> loginLocalUser(String email, String password) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'email = ? AND password_hash = ?',
      whereArgs: [email.toLowerCase().trim(), hashPassword(password)],
    );

    if (maps.isNotEmpty) {
      return UserModel.fromJson(maps.first);
    }
    return null;
  }

  Future<bool> resetLocalPassword(String email, String newPassword) async {
    final db = await database;
    final count = await db.update(
      'users',
      {'password_hash': hashPassword(newPassword)},
      where: 'email = ?',
      whereArgs: [email.toLowerCase().trim()],
    );
    return count > 0;
  }

  Future<int> insertTask(TaskModel task, String userEmail) async {
    final db = await database;
    return await db.insert('tasks', task.toMap(userEmail));
  }

  Future<List<TaskModel>> getTasksByUser(String userEmail) async {
    final db = await database;
    final result = await db.query(
      'tasks',
      where: 'user_email = ?',
      whereArgs: [userEmail],
      orderBy: 'id DESC',
    );
    return result.map((map) => TaskModel.fromMap(map)).toList();
  }

  Future<void> updateTaskStatus(int localId, String status) async {
    final db = await database;
    await db.update(
      'tasks',
      {'status': status},
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  Future<void> deleteTask(int localId) async {
    final db = await database;
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [localId],
    );
  }

  /// Atualiza o cache local SQLite com a lista mais recente vinda da API FastAPI
  Future<void> syncTasksFromApi(List<TaskModel> remoteTasks, String userEmail) async {
    final db = await database;
    await db.delete('tasks', where: 'user_email = ?', whereArgs: [userEmail]);
    for (final task in remoteTasks) {
      await db.insert('tasks', task.toMap(userEmail));
    }
  }
}