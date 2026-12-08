import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/google_auth_service.dart';

class AuthController extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DatabaseService _dbService = DatabaseService.instance;
  final GoogleAuthService _googleAuthService = GoogleAuthService();

  UserModel? currentUser;
  bool isLoading = false;
  String? errorMessage;

  Future<bool> checkSavedSession() async {
    currentUser = await _apiService.getSavedUser();
    notifyListeners();
    return currentUser != null;
  }

  Future<bool> login(String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final user = await _apiService.login(email, password);
      await _dbService.registerLocalUser(user.name, user.email, password);
      currentUser = user;
      isLoading = false;
      notifyListeners();
      return true;
    } catch (apiError) {
      final localUser = await _dbService.loginLocalUser(email, password);
      if (localUser != null) {
        currentUser = localUser;
        isLoading = false;
        notifyListeners();
        return true;
      }

      errorMessage = apiError.toString().replaceFirst('Exception: ', '');
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final user = await _apiService.register(name, email, password);
      await _dbService.registerLocalUser(name, email, password);
      currentUser = user;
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

  Future<bool> resetPassword(String email, String newPassword) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _apiService.resetPassword(email, newPassword);
      await _dbService.resetLocalPassword(email, newPassword);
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

  Future<bool> signInWithGoogle() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final googleUser = await _googleAuthService.signInWithGoogle();
      final bridgePassword = 'GoogleAuth_${googleUser.email}_2026';

      UserModel syncedUser;
      try {
        syncedUser = await _apiService.login(googleUser.email, bridgePassword);
      } catch (_) {
        syncedUser = await _apiService.register(
          googleUser.name,
          googleUser.email,
          bridgePassword,
        );
      }

      await _dbService.registerLocalUser(
        syncedUser.name,
        syncedUser.email,
        bridgePassword,
      );
      currentUser = syncedUser;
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

  Future<void> logout() async {
    await _apiService.clearSession();
    await _googleAuthService.signOut();
    currentUser = null;
    errorMessage = null;
    notifyListeners();
  }
}