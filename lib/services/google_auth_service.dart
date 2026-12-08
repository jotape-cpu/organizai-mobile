import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class GoogleAuthService {
  bool _isGoogleSignInInitialized = false;

  Future<void> _ensureInitialized() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    if (!_isGoogleSignInInitialized) {
      await GoogleSignIn.instance.initialize();
      _isGoogleSignInInitialized = true;
    }
  }

  Future<UserModel> signInWithGoogle() async {
    try {
      await _ensureInitialized();

      final GoogleSignInAccount googleAccount =
          await GoogleSignIn.instance.authenticate();

      final GoogleSignInAuthentication googleAuth =
          googleAccount.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      final user = userCredential.user;
      if (user == null || user.email == null) {
        throw Exception('Não foi possível obter os dados da conta Google.');
      }

      return UserModel(
        name: (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!
            : user.email!.split('@').first,
        email: user.email!,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw Exception('Login com Google cancelado.');
      }
      throw Exception(
        'Erro Google Sign-In (${e.code.name}): ${e.description ?? 'falha na autenticação'}',
      );
    } on FirebaseException catch (e) {
      throw Exception(
        'Erro Firebase (${e.code}): verifique o ficheiro google-services.json.',
      );
    } catch (e) {
      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> signOut() async {
    try {
      if (_isGoogleSignInInitialized) {
        await GoogleSignIn.instance.signOut();
      }
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {}
  }
}