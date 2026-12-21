import '../../../core/network/api_client.dart';
import 'cat_model.dart';

class CatService {
  final ApiClient _client = ApiClient();

  Future<List<CatModel>> getCats({
    String? adoptionStatus,
    String? search,
    int perPage = 100,
  }) async {
    final response = await _client.get(
      '/cats',
      queryParameters: {
        if (adoptionStatus != null) 'adoption_status': adoptionStatus,
        if (search != null) 'search': search,
        'per_page': perPage,
      },
    );

    final list = response.data['data'] as List;
    return list.map((e) => CatModel.fromJson(e)).toList();
  }

  Future<CatModel> getCatDetail(String id) async {
    final response = await _client.get('/cats/$id');
    return CatModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
