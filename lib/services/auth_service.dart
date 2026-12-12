
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create account, save profile, send verification email, then sign out.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Account could not be created.');
    }

    try {
      await user.updateDisplayName(name.trim());

      await _firestore.collection('users').doc(user.uid).set({
        'name': name.trim(),
        'email': email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'emailVerified': false,
        'stylePreferences': <String, dynamic>{},
      });

      await user.sendEmailVerification();
    } finally {
      // Do not leave a newly registered user signed in.
      await _auth.signOut();
    }
  }

  // Sign in only if the email has been verified.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      await _auth.signOut();
      throw Exception('Unable to sign in.');
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null || !refreshedUser.emailVerified) {
      await _auth.signOut();

      throw FirebaseAuthException(
        code: 'email-not-verified',
        message: 'Please verify your email before signing in.',
      );
    }

    // Update the stored profile with the latest verification status.
    await _firestore.collection('users').doc(refreshedUser.uid).set({
      'emailVerified': true,
    }, SetOptions(merge: true));
  }

  // Resend the verification email if needed.
  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Unable to find the account.');
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null) {
      throw Exception('Unable to access the account.');
    }

    if (refreshedUser.emailVerified) {
      await _auth.signOut();
      throw Exception('already-verified');
    }

    try {
      await refreshedUser.sendEmailVerification();
    } finally {
      await _auth.signOut();
    }
  }

  // Send password-reset email.
  Future<void> resetPassword({
    required String email,
  }) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Log out.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  User? get currentUser => _auth.currentUser;
}
