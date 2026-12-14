import 'package:firebase_auth/firebase_auth.dart' as fb;

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
  });

  final String uid;
  final String email;
  final String? displayName;

  String get label {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final atIndex = email.indexOf('@');
    if (atIndex > 0) return email.substring(0, atIndex);
    return 'Pengguna';
  }
}

class AuthApiException implements Exception {
  const AuthApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class AuthApi {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<AppUser> register({
    required String email,
    required String password,
    String? displayName,
  });

  Future<void> signOut();
}

class FirebaseAuthService implements AuthApi {
  FirebaseAuthService({fb.FirebaseAuth? auth})
      : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  AppUser? _mapUser(fb.User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  @override
  AppUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() {
    return _auth.authStateChanges().map(_mapUser);
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(credential.user);
      if (user == null) {
        throw const AuthApiException('Gagal membaca data akun setelah login.');
      }
      return user;
    } on fb.FirebaseAuthException catch (error) {
      throw AuthApiException(mapFirebaseAuthError(error.code));
    } catch (error) {
      if (error is AuthApiException) rethrow;
      throw const AuthApiException(
        'Terjadi kesalahan saat login. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<AppUser> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = credential.user;
      if (fbUser == null) {
        throw const AuthApiException('Gagal membuat akun baru.');
      }
      final trimmedName = displayName?.trim();
      if (trimmedName != null && trimmedName.isNotEmpty) {
        await fbUser.updateDisplayName(trimmedName);
        await fbUser.reload();
      }
      final updated = _auth.currentUser ?? fbUser;
      return AppUser(
        uid: updated.uid,
        email: updated.email ?? email.trim(),
        displayName: updated.displayName ?? trimmedName,
      );
    } on fb.FirebaseAuthException catch (error) {
      throw AuthApiException(mapFirebaseAuthError(error.code));
    } catch (error) {
      if (error is AuthApiException) rethrow;
      throw const AuthApiException(
        'Terjadi kesalahan saat mendaftar. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on fb.FirebaseAuthException catch (error) {
      throw AuthApiException(mapFirebaseAuthError(error.code));
    }
  }

  static String mapFirebaseAuthError(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Email atau password tidak sesuai.';
      case 'user-not-found':
        return 'Akun dengan email tersebut tidak ditemukan.';
      case 'wrong-password':
        return 'Password yang dimasukkan salah.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'email-already-in-use':
        return 'Email tersebut sudah terdaftar. Silakan login.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      case 'user-disabled':
        return 'Akun ini sedang dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.';
      case 'operation-not-allowed':
        return 'Metode login email/password belum diaktifkan di Firebase Console.';
      default:
        return 'Autentikasi gagal ($code). Silakan coba lagi.';
    }
  }
}
