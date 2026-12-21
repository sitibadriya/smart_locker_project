import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum AppRole { admin, sarpras }

class AppUserProfile {
  final String uid;
  final String email;
  final String name;
  final AppRole role;

  const AppUserProfile({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
  });

  String get roleLabel => role == AppRole.admin
      ? 'Admin / Pembina Rayon'
      : 'Sarpras Kesantrian';

  static AppRole? parseRole(dynamic value) {
    if (value is! String) return null;
    final normalized = value.toLowerCase().trim();
    if (normalized.contains('sarpras')) return AppRole.sarpras;
    if (normalized.contains('admin') || normalized.contains('pembina rayon')) {
      return AppRole.admin;
    }
    return null;
  }
}

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  static User? get currentUser => _auth.currentUser;

  static Future<AppUserProfile> loadProfile(User user) async {
    final snapshot = await _db.collection('users').doc(user.uid).get();
    if (!snapshot.exists) {
      throw const AuthProfileException(
        'Profil pengguna tidak ditemukan di Firestore.',
      );
    }

    final data = snapshot.data() ?? <String, dynamic>{};
    if (data['aktif'] != true) {
      throw const AuthProfileException(
        'Akun belum aktif. Hubungi administrator.',
      );
    }

    final role = AppUserProfile.parseRole(data['role']);
    if (role == null) {
      throw const AuthProfileException(
        'Role akun tidak dikenali. Periksa data role di Firestore.',
      );
    }

    final firestoreEmail = (data['email'] ?? '').toString().trim().toLowerCase();
    final authEmail = (user.email ?? '').trim().toLowerCase();
    if (firestoreEmail.isEmpty || firestoreEmail != authEmail) {
      throw const AuthProfileException(
        'Email akun tidak cocok dengan profil Firestore.',
      );
    }

    return AppUserProfile(
      uid: user.uid,
      email: user.email ?? firestoreEmail,
      name: (data['nama'] ?? user.displayName ?? 'Pengguna').toString(),
      role: role,
    );
  }

  static Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  static Future<void> signOut() => _auth.signOut();
}

class AuthProfileException implements Exception {
  final String message;
  const AuthProfileException(this.message);

  @override
  String toString() => message;
}
