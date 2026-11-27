import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/storage/token_storage.dart';
import 'package:shagun/features/auth/auth_controller.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    ref.watch(tokenStorageProvider),
    onSessionExpired: () => ref.read(authControllerProvider.notifier).sessionExpired(),
  );
});
