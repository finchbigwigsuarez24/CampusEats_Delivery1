
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'user_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserService _userService = UserService();

  // Authenticates a user
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential =
          await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user!;

      try {
        await user.reload();
        if (!(_auth.currentUser?.emailVerified ?? false)) {
          try {
            await user.sendEmailVerification();
            throw Exception('Please verify your email. We sent you a verification link.');
          } on FirebaseAuthException {
            throw Exception('Please verify your email. A new link could not be sent; try again later.');
          }
        }
        await _auth.currentUser!.getIdToken(true);
        return await _userService.getUserProfile(
          user.uid,
        );
      } catch (_) {
        await _auth.signOut();
        rethrow;
      }
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // Logs out the user
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Sends a password reset email
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // Retrieves the currently authenticated Firebase user.
  User? get currentUser => _auth.currentUser;
}
