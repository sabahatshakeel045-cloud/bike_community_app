import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;


  /// Listen to real-time auth changes (logged-in / logged-out)
  Stream<User?> get user => _firebaseAuth.authStateChanges();

  /// Get current logged-in user instance
  User? get currentUser => _firebaseAuth.currentUser;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    try {
      return await _firebaseAuth
          .signInWithEmailAndPassword(
        email: email,
        password: password,
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Connection timeout. Please check your internet.'),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw Exception('No user found with this email.');
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        throw Exception('Incorrect email or password. Please try again.');
      } else if (e.code == 'invalid-email') {
        throw Exception('The email address format is invalid.');
      } else if (e.code == 'user-disabled') {
        throw Exception('This user account has been disabled.');
      } else if (e.code == 'operation-not-allowed') {
        throw Exception('Email/Password login is not enabled in Firebase Console.');
      } else {
        throw Exception(e.message ?? 'Authentication failed.');
      }
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
    String? city,
  }) async {
    try {
      // 1. Create User in Firebase Auth
      UserCredential userCredential = await _firebaseAuth
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Connection timeout. Please check your internet.'),
      );

      final user = userCredential.user;

      if (user != null) {
        await user.updateDisplayName(name);
        await _firestore
            .collection('users')
            .doc(user.uid)
            .set({
          'uid': user.uid,
          'name': name,
          'email': email,
          'phoneNumber': phone ?? '',
          'city': city ?? '',
          'createdAt': FieldValue.serverTimestamp(),
        })
            .timeout(
          const Duration(seconds: 10),
          onTimeout: () => throw Exception('Failed to save user data to Firestore.'),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw Exception('Password is too weak. Please use at least 6 characters.');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('This email is already registered.');
      } else if (e.code == 'invalid-email') {
        throw Exception('The email format is invalid.');
      } else if (e.code == 'operation-not-allowed') {
        throw Exception('Email/Password sign up is not enabled in Firebase Console.');
      } else {
        throw Exception(e.message ?? 'An issue occurred during sign up.');
      }
    } catch (e) {
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  // --- LOGOUT / SIGN OUT METHOD ---
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } catch (e) {
      throw Exception('Log out failed. Please try again.');
    }
  }
}