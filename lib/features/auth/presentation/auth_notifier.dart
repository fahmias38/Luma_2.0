import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../domain/user_model.dart';

/// Session status for route guards and splash auto-login.
enum AuthStatus { initial, authenticated, unauthenticated }

/// Immutable authentication and profile state.
class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  const AuthState.initial()
    : status = AuthStatus.initial,
      user = null,
      isSubmitting = false,
      errorMessage = null,
      successMessage = null;

  final AuthStatus status;
  final UserModel? user;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

/// Manages session checks, login, registration, profile updates, and logout.
class AuthNotifier extends Notifier<AuthState> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    return const AuthState.initial();
  }

  /// Checks whether a valid Supabase session exists on startup.
  Future<void> checkSession() async {
    final hasSession = await _repository.checkSession();
    if (hasSession) {
      final user = _repository.getCurrentUser();
      if (user != null) {
        state = AuthState(status: AuthStatus.authenticated, user: user);
        return;
      }
    }
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final user = await _repository.login(email: email, password: password);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await _repository.register(
        email: email,
        password: password,
        fullName: fullName,
      );
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        successMessage:
            'Pendaftaran berhasil! Akun Anda telah terdaftar. Silakan masuk.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<bool> updateFullName(String fullName) async {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Nama lengkap tidak boleh kosong.',
        clearSuccess: true,
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final updatedUser = await _repository.updateFullName(trimmed);
      state = state.copyWith(
        user: updatedUser,
        isSubmitting: false,
        successMessage: 'Nama lengkap berhasil diperbarui!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<bool> updateEmail(String newEmail) async {
    final trimmed = newEmail.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        errorMessage: 'Email tidak boleh kosong.',
        clearSuccess: true,
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      final updatedUser = await _repository.updateEmail(trimmed);
      state = state.copyWith(
        user: updatedUser,
        isSubmitting: false,
        successMessage:
            'Email berhasil diperbarui! Silakan periksa kotak masuk email baru Anda jika konfirmasi diperlukan.',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<bool> updatePassword({
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (newPassword.length < 6) {
      state = state.copyWith(
        errorMessage: 'Kata sandi baru minimal 6 karakter.',
        clearSuccess: true,
      );
      return false;
    }
    if (newPassword != confirmPassword) {
      state = state.copyWith(
        errorMessage: 'Konfirmasi kata sandi tidak cocok.',
        clearSuccess: true,
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await _repository.updatePassword(newPassword);
      state = state.copyWith(
        isSubmitting: false,
        successMessage: 'Kata sandi berhasil diperbarui!',
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearSuccess: true,
    );
    try {
      await _repository.logout();
      state = const AuthState(status: AuthStatus.unauthenticated);
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _extractMessage(e),
      );
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  static String _extractMessage(Object error) {
    final text = error.toString();
    const prefix = 'Exception: ';
    return text.startsWith(prefix) ? text.substring(prefix.length) : text;
  }
}

/// Global Riverpod provider for authentication and current user state.
final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
