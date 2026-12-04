import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../domain/user_model.dart';

/// Contract for authentication and user profile operations.
abstract class AuthRepository {
  Future<UserModel> login({required String email, required String password});

  Future<UserModel> register({
    required String email,
    required String password,
    required String fullName,
  });

  Future<void> logout();

  Future<bool> checkSession();

  UserModel? getCurrentUser();

  Future<UserModel> updateFullName(String fullName);

  Future<UserModel> updateEmail(String newEmail);

  Future<void> updatePassword(String newPassword);
}

/// Supabase-backed implementation of [AuthRepository] with localized error mapping.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user ?? _client.auth.currentUser;
      if (user == null) {
        throw Exception('Pengguna tidak ditemukan setelah login berhasil.');
      }
      return _mapUser(user, fallbackEmail: email.trim());
    } catch (e) {
      throw mapAuthException(e);
    }
  }

  @override
  Future<UserModel> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final cleanEmail = email.trim();
      final cleanName = fullName.trim();
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'full_name': cleanName},
      );

      final user = response.user;
      // Match Luma v1 flow: sign out immediately so user signs in explicitly.
      try {
        await _client.auth.signOut();
      } catch (_) {}

      return UserModel(
        id: user?.id ?? '',
        email: user?.email ?? cleanEmail,
        fullName:
            (user?.userMetadata?['full_name'] as String?) ?? cleanName,
      );
    } catch (e) {
      throw mapAuthException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw mapAuthException(e);
    }
  }

  @override
  Future<bool> checkSession() async {
    try {
      final session = _client.auth.currentSession;
      if (session == null) return false;
      if (session.isExpired) {
        final refreshed = await _client.auth.refreshSession();
        return refreshed.session != null;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  UserModel? getCurrentUser() {
    try {
      final user =
          _client.auth.currentUser ?? _client.auth.currentSession?.user;
      if (user == null) return null;
      return _mapUser(user);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel> updateFullName(String fullName) async {
    try {
      final trimmed = fullName.trim();
      final response = await _client.auth.updateUser(
        UserAttributes(data: {'full_name': trimmed}),
      );
      final user = response.user ?? _client.auth.currentUser;
      if (user == null) {
        throw Exception('Pengguna tidak ditemukan.');
      }
      return UserModel(
        id: user.id,
        email: user.email ?? '',
        fullName: trimmed,
      );
    } catch (e) {
      throw mapAuthException(e);
    }
  }

  @override
  Future<UserModel> updateEmail(String newEmail) async {
    try {
      final trimmed = newEmail.trim();
      final response = await _client.auth.updateUser(
        UserAttributes(email: trimmed),
      );
      final user = response.user ?? _client.auth.currentUser;
      if (user == null) {
        throw Exception('Pengguna tidak ditemukan.');
      }
      return _mapUser(user, fallbackEmail: trimmed);
    } catch (e) {
      throw mapAuthException(e);
    }
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    try {
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      throw mapAuthException(e);
    }
  }

  UserModel _mapUser(User user, {String fallbackEmail = ''}) {
    final rawName = user.userMetadata?['full_name']?.toString();
    return UserModel(
      id: user.id,
      email: user.email ?? fallbackEmail,
      fullName: rawName,
    );
  }

  /// Maps raw Supabase/network exceptions to user-friendly Indonesian messages.
  static Exception mapAuthException(Object error) {
    if (error is SocketException) {
      return Exception(
        'Tidak dapat terhubung ke server Supabase. Mohon periksa koneksi internet Anda.',
      );
    }

    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('unable to resolve host')) {
      return Exception(
        'Tidak dapat terhubung ke server Supabase. Mohon periksa koneksi internet Anda.',
      );
    }
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return Exception('Email atau kata sandi salah.');
    }
    if (lower.contains('email not confirmed')) {
      return Exception(
        'Email belum diverifikasi. Silakan cek kotak masuk email Anda.',
      );
    }
    if (lower.contains('user already registered') ||
        lower.contains('already exists')) {
      return Exception('Email tersebut sudah terdaftar pada akun lain.');
    }
    if (lower.contains('same_email') ||
        lower.contains('new email should be different')) {
      return Exception('Email baru sama dengan email Anda saat ini.');
    }
    if (lower.contains('invalid_email') || lower.contains('invalid email')) {
      return Exception('Format email tidak valid.');
    }
    if (lower.contains('rate_limit') ||
        lower.contains('rate limit') ||
        lower.contains('too many requests')) {
      return Exception(
        'Terlalu banyak permintaan. Silakan tunggu beberapa menit.',
      );
    }
    if (lower.contains('weak_password') ||
        lower.contains('at least 6 characters')) {
      return Exception('Kata sandi minimal harus terdiri dari 6 karakter.');
    }
    if (error is AuthException) {
      return Exception(error.message);
    }
    if (error is Exception) {
      return error;
    }
    return Exception(raw);
  }
}

/// Provides [AuthRepository] backed by Supabase.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository(ref.watch(supabaseClientProvider));
});
