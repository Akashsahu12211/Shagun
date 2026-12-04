import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shagun/core/network/api_client.dart';
import 'package:shagun/core/network/providers.dart';
import 'package:shagun/features/dashboard/dashboard_models.dart';
import 'package:shagun/features/events/event_models.dart';

class EventRepository {
  EventRepository(this._api);
  final ApiClient _api;

  Map<String, dynamic> _map(dynamic data) => Map<String, dynamic>.from(data as Map);

  Future<EventModel> create(EventDraft draft) async =>
      EventModel.fromJson(_map((await _api.dio.post('/events', data: draft.toJson())).data));

  Future<EventModel> update(int id, EventDraft draft) async =>
      EventModel.fromJson(_map((await _api.dio.put('/events/$id', data: draft.toJson())).data));

  Future<EventModel> get(int id) async => EventModel.fromJson(_map((await _api.dio.get('/events/$id')).data));

  Future<List<EventModel>> mine() async {
    final res = await _api.dio.get('/events/mine');
    return (res.data as List).map((e) => EventModel.fromJson(_map(e))).toList();
  }

  Future<EventModel> publish(int id) async =>
      EventModel.fromJson(_map((await _api.dio.post('/events/$id/publish')).data));

  Future<void> archive(int id) async => _api.dio.post('/events/$id/archive');

  Future<void> delete(int id) async => _api.dio.delete('/events/$id');

  Future<ShareInfo> share(int id) async => ShareInfo.fromJson(_map((await _api.dio.get('/events/$id/share')).data));

  Future<Dashboard> dashboard(int id) async => Dashboard.fromJson(_map((await _api.dio.get('/events/$id/dashboard')).data));

  Future<List<Commitment>> commitments(int id) async {
    final res = await _api.dio.get('/events/$id/commitments');
    return (res.data as List).map((e) => Commitment.fromJson(_map(e))).toList();
  }
}

final eventRepositoryProvider = Provider<EventRepository>((ref) => EventRepository(ref.watch(apiClientProvider)));

final myEventsProvider = FutureProvider.autoDispose<List<EventModel>>((ref) => ref.watch(eventRepositoryProvider).mine());

final eventProvider =
    FutureProvider.autoDispose.family<EventModel, int>((ref, id) => ref.watch(eventRepositoryProvider).get(id));

final shareInfoProvider =
    FutureProvider.autoDispose.family<ShareInfo, int>((ref, id) => ref.watch(eventRepositoryProvider).share(id));

final dashboardProvider =
    FutureProvider.autoDispose.family<Dashboard, int>((ref, id) => ref.watch(eventRepositoryProvider).dashboard(id));

final commitmentsProvider = FutureProvider.autoDispose
    .family<List<Commitment>, int>((ref, id) => ref.watch(eventRepositoryProvider).commitments(id));
