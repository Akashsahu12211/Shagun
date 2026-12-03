import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/features/gifts/gift_models.dart';
import 'package:shagun/features/registry/registry_models.dart';

class RegistryRepository {
  RegistryRepository(this._api);
  final ApiClient _api;

  Map<String, dynamic> _map(dynamic d) => Map<String, dynamic>.from(d as Map);

  Future<Registry> open(String code) async => Registry.fromJson(_map((await _api.dio.get('/registries/$code')).data));

  Future<Gift> gift(String code, int giftId) async =>
      Gift.fromJson(_map((await _api.dio.get('/registries/$code/gifts/$giftId')).data));

  Future<Gift> reserve(int giftId, String? message) async =>
      Gift.fromJson(_map((await _api.dio.post('/gifts/$giftId/reservations', data: {'message': message})).data));

  Future<Gift> cancelReservation(int giftId) async =>
      Gift.fromJson(_map((await _api.dio.delete('/gifts/$giftId/reservations')).data));

  Future<void> updateMessage(int giftId, {required bool pledge, required String message}) async {
    final kind = pledge ? 'contributions' : 'reservations';
    await _api.dio.put('/gifts/$giftId/$kind/message', data: {'message': message});
  }

  Future<String> getMessage(int giftId, {required bool pledge}) async {
    final kind = pledge ? 'contributions' : 'reservations';
    final data = _map((await _api.dio.get('/gifts/$giftId/$kind/message')).data);
    return data['message'] as String? ?? '';
  }

  Future<Gift> contribute(int giftId, int amountInr, String? message) async => Gift.fromJson(
      _map((await _api.dio.post('/gifts/$giftId/contributions', data: {'amountInr': amountInr, 'message': message})).data));

  Future<Gift> cancelContribution(int giftId) async =>
      Gift.fromJson(_map((await _api.dio.delete('/gifts/$giftId/contributions')).data));

  Future<List<JoinedRegistry>> joined() async {
    final res = await _api.dio.get('/me/registries');
    return (res.data as List).map((e) => JoinedRegistry.fromJson(_map(e))).toList();
  }

  Future<List<MyGift>> myGifts() async {
    final res = await _api.dio.get('/me/gifts');
    return (res.data as List).map((e) => MyGift.fromJson(_map(e))).toList();
  }
}

final registryRepositoryProvider = Provider<RegistryRepository>((ref) => RegistryRepository(ref.watch(apiClientProvider)));

final registryProvider =
    FutureProvider.autoDispose.family<Registry, String>((ref, code) => ref.watch(registryRepositoryProvider).open(code));

typedef GiftKey = ({String code, int id});

final giftDetailProvider = FutureProvider.autoDispose
    .family<Gift, GiftKey>((ref, key) => ref.watch(registryRepositoryProvider).gift(key.code, key.id));

final myGiftsProvider = FutureProvider.autoDispose<List<MyGift>>((ref) => ref.watch(registryRepositoryProvider).myGifts());

final joinedRegistriesProvider =
    FutureProvider.autoDispose<List<JoinedRegistry>>((ref) => ref.watch(registryRepositoryProvider).joined());
