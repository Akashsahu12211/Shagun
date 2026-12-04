import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/features/gifts/gift_models.dart';

class GiftRepository {
  GiftRepository(this._api);
  final ApiClient _api;

  Map<String, dynamic> _map(dynamic d) => Map<String, dynamic>.from(d as Map);

  Future<List<CatalogItem>> catalog() async {
    final res = await _api.dio.get('/catalog');
    return (res.data as List).map((e) => CatalogItem.fromJson(_map(e))).toList();
  }

  Future<LinkPreview> linkPreview(String url) async {
    final res = await _api.dio.get('/link-preview', queryParameters: {'url': url});
    return LinkPreview.fromJson(_map(res.data));
  }

  Future<List<Gift>> list(int eventId) async {
    final res = await _api.dio.get('/events/$eventId/gifts');
    return (res.data as List).map((e) => Gift.fromJson(_map(e))).toList();
  }

  Future<void> addAll(int eventId, List<GiftDraft> drafts) async {
    await _api.dio.post('/events/$eventId/gifts', data: {'gifts': drafts.map((d) => d.toJson()).toList()});
  }

  Future<void> update(int eventId, int giftId, GiftDraft draft) async {
    await _api.dio.put('/events/$eventId/gifts/$giftId', data: draft.toJson());
  }

  Future<void> delete(int eventId, int giftId) async {
    await _api.dio.delete('/events/$eventId/gifts/$giftId');
  }

  Future<void> setReceived(int eventId, int giftId, bool received) async {
    await _api.dio.put('/events/$eventId/gifts/$giftId/received', data: {'received': received});
  }
}

final giftRepositoryProvider = Provider<GiftRepository>((ref) => GiftRepository(ref.watch(apiClientProvider)));

final catalogProvider = FutureProvider.autoDispose<List<CatalogItem>>((ref) => ref.watch(giftRepositoryProvider).catalog());

final eventGiftsProvider =
    FutureProvider.autoDispose.family<List<Gift>, int>((ref, eventId) => ref.watch(giftRepositoryProvider).list(eventId));
