import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api_client.dart';

enum AuthStatus {
  unauthenticated,
  authenticating,
  authenticated,
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.isGuest = false,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final bool isGuest;
}

class AuthState {
  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.user,
    this.errorMessage,
    this.needsOnboarding = false,
  });

  final AuthStatus status;
  final AuthUser? user;
  final String? errorMessage;
  final bool needsOnboarding;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
    bool? needsOnboarding,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      needsOnboarding: needsOnboarding ?? this.needsOnboarding,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final trimmedEmail = email.trim();
    if (!trimmedEmail.contains('@') || password.length < 6) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Enter a valid email and a password of at least 6 characters.',
      );
      return false;
    }

    final remote = await PhaApiClient.instance.postJson('/v1/auth/sign-in', {
      'email': trimmedEmail,
      'password': password,
    });
    if (remote != null) {
      PhaApiClient.instance.accessToken = remote['access_token'] as String?;
      PhaApiClient.instance.patientId = remote['patient_id'] as String?;
    }

    final displayName = trimmedEmail.split('@').first;
    final formattedName = (remote?['full_name'] as String?) ??
        (displayName.isEmpty
            ? 'PHA Member'
            : '${displayName[0].toUpperCase()}${displayName.substring(1)}');

    state = AuthState(
      status: AuthStatus.authenticated,
      user: AuthUser(
        id: (remote?['id'] as String?) ?? 'usr_${DateTime.now().millisecondsSinceEpoch}',
        fullName: formattedName,
        email: trimmedEmail,
      ),
      needsOnboarding: false,
    );
    return true;
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty || !trimmedEmail.contains('@') || password.length < 6) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Please complete your name, valid email, and 6+ char password.',
      );
      return false;
    }

    final remote = await PhaApiClient.instance.postJson('/v1/auth/sign-up', {
      'full_name': trimmedName,
      'email': trimmedEmail,
      'password': password,
      'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
    });
    if (remote != null) {
      PhaApiClient.instance.accessToken = remote['access_token'] as String?;
      PhaApiClient.instance.patientId = remote['patient_id'] as String?;
    }

    state = AuthState(
      status: AuthStatus.authenticated,
      user: AuthUser(
        id: (remote?['id'] as String?) ?? 'usr_${DateTime.now().millisecondsSinceEpoch}',
        fullName: trimmedName,
        email: trimmedEmail,
        phone: phone?.trim().isEmpty == true ? null : phone?.trim(),
      ),
      needsOnboarding: true,
    );
    return true;
  }

  Future<void> signInWithProvider(String providerName) async {
    state = state.copyWith(
      status: AuthStatus.authenticating,
      clearError: true,
    );
    await Future<void>.delayed(const Duration(milliseconds: 250));

    state = AuthState(
      status: AuthStatus.authenticated,
      user: AuthUser(
        id: 'sso_${DateTime.now().millisecondsSinceEpoch}',
        fullName: '$providerName Member',
        email: 'member@${providerName.toLowerCase().replaceAll(' ', '')}.health',
      ),
      needsOnboarding: false,
    );
  }

  void continueAsGuest() {
    state = const AuthState(
      status: AuthStatus.authenticated,
      user: AuthUser(
        id: 'guest',
        fullName: 'Guest Explorer',
        email: 'guest@pha.local',
        isGuest: true,
      ),
      needsOnboarding: false,
    );
  }

  void completeOnboarding() {
    state = state.copyWith(needsOnboarding: false);
  }

  void signOut() {
    PhaApiClient.instance.accessToken = null;
    PhaApiClient.instance.patientId = null;
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
