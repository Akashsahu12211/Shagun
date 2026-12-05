import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/core/storage/token_storage.dart';

class AppUser {
  const AppUser({required this.id, required this.mobile, this.name});
  final int id;
  final String mobile;
  final String? name;

  bool get profileComplete => name != null && name!.trim().isNotEmpty;
  String get firstName => (name ?? '').trim().split(' ').first;

  factory AppUser.fromJson(Map<String, dynamic> j) =>
      AppUser(id: (j['id'] as num).toInt(), mobile: j['mobile'] as String, name: j['name'] as String?);
}

enum AuthStatus { unknown, authenticated, unauthenticated, error }

class AuthState {
  const AuthState(this.status, {this.user, this.error});
  final AuthStatus status;
  final AppUser? user;
  final String? error;
}

class AuthRepository {
  AuthRepository(this._api, this._storage);
  final ApiClient _api;
  final TokenStorage _storage;

  Future<void> requestOtp(String mobile) async {
    await _api.dio.post('/auth/otp/request', data: {'mobile': mobile});
  }

  Future<AppUser> verifyOtp(String mobile, String otp) async {
    final res = await _api.dio.post('/auth/otp/verify', data: {'mobile': mobile, 'otp': otp});
    await _storage.save(access: res.data['accessToken'] as String, refresh: res.data['refreshToken'] as String);
    return AppUser.fromJson(Map<String, dynamic>.from(res.data['user'] as Map));
  }

  Future<AppUser> me() async {
    final res = await _api.dio.get('/me');
    return AppUser.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<AppUser> updateName(String name) async {
    final res = await _api.dio.put('/me', data: {'name': name});
    return AppUser.fromJson(Map<String, dynamic>.from(res.data as Map));
  }

  Future<void> logout() async {
    final refresh = await _storage.refreshToken();
    if (refresh != null) {
      try {
        await _api.dio.post('/auth/logout', data: {'refreshToken': refresh});
      } catch (_) {
        // best effort: the token is removed locally either way
      }
    }
    await _storage.clear();
  }

  Future<void> logoutAll() async {
    await _api.dio.post('/me/logout-all');
    await _storage.clear();
  }

  Future<void> deleteAccount() async {
    await _api.dio.delete('/me');
    // The server has already revoked the session; never report a completed deletion as failed
    // solely because the device could not clear its local copy of the revoked tokens.
    try { await _storage.clear(); } catch (_) { /* The revoked tokens cannot be used again. */ }
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider), ref.watch(tokenStorageProvider)),
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(bootstrap);
    return const AuthState(AuthStatus.unknown);
  }

  Future<void> bootstrap() async {
    final storage = ref.read(tokenStorageProvider);
    if (await storage.refreshToken() == null) {
      state = const AuthState(AuthStatus.unauthenticated);
      return;
    }
    state = const AuthState(AuthStatus.unknown);
    try {
      final user = await ref.read(authRepositoryProvider).me();
      state = AuthState(AuthStatus.authenticated, user: user);
    } catch (e) {
      final failure = ApiFailure.from(e);
      if (failure.status == 401) {
        await storage.clear();
        state = const AuthState(AuthStatus.unauthenticated);
      } else {
        state = AuthState(AuthStatus.error, error: failure.message);
      }
    }
  }

  void setUser(AppUser user) => state = AuthState(AuthStatus.authenticated, user: user);

  void sessionExpired() => state = const AuthState(AuthStatus.unauthenticated);

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(AuthStatus.unauthenticated);
  }

  Future<void> logoutAll() async {
    await ref.read(authRepositoryProvider).logoutAll();
    state = const AuthState(AuthStatus.unauthenticated);
  }

  Future<void> deleteAccount() async {
    await ref.read(authRepositoryProvider).deleteAccount();
    state = const AuthState(AuthStatus.unauthenticated);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
