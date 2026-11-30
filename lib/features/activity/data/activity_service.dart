import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'activity_entry.dart';

class ActivityService {
  final ApiClient _client = ApiClient();

  // This endpoint must return the authenticated user's events only.
  // Returns an empty list if the aggregated /activities/mine endpoint is not
  // yet registered on the backend (404), so module-specific histories such as
  // /feeding/activities/mine still render cleanly.
  Future<List<ActivityEntry>> getMyActivities() async {
    try {
      final response = await _client.get('/activities/mine');
      final raw = response.data is Map ? response.data['data'] : response.data;
      final List<dynamic> data;
      if (raw is List) {
        data = raw;
      } else if (raw is Map && raw['data'] is List) {
        data = raw['data'] as List;
      } else if (raw is Map && raw['items'] is List) {
        data = raw['items'] as List;
      } else {
        data = const [];
      }
      return data
          .whereType<Map>()
          .map((item) => ActivityEntry.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on DioException catch (e) {
      final statusCode = e.error is ApiException
          ? (e.error as ApiException).statusCode
          : e.response?.statusCode;
      if (statusCode == 404) {
        return const [];
      }
      rethrow;
    }
  }
}
