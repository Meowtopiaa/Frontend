import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'cat_social_models.dart';

class CatSocialService {
  final ApiClient _client = ApiClient();

  Future<List<SocialCatalogCatModel>> getCatalog({
    String? search,
    String? zone,
    String? sort,
  }) async {
    final response = await _client.get(
      '/social/catalog',
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (zone != null && zone.trim().isNotEmpty) 'zone': zone.trim(),
        if (sort != null) 'sort': sort,
      },
    );
    final list = response.data['data'] as List? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SocialCatalogCatModel.fromJson)
        .toList();
  }

  Future<SocialCatalogCatModel> getCatalogDetail(String catId) async {
    final response = await _client.get('/social/catalog/$catId');
    return SocialCatalogCatModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> toggleCatLike(String catId) async {
    final response = await _client.post('/social/catalog/$catId/like');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> addCatComment({
    required String catId,
    required String content,
    String? parentId,
  }) async {
    final response = await _client.post(
      '/social/catalog/$catId/comments',
      data: {
        'content': content,
        if (parentId != null) 'parent_id': parentId,
      },
    );
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> toggleCatCommentLike(String commentId) async {
    final response = await _client.post('/social/catalog/comments/$commentId/like');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<List<SocialPostModel>> getPosts({
    TimelineFilter filter = TimelineFilter.recent,
  }) async {
    final response = await _client.get(
      '/social/posts',
      queryParameters: {
        'filter': filter == TimelineFilter.catOfDay ? 'cat_of_the_day' : 'recent',
      },
    );
    final list = response.data['data'] as List? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SocialPostModel.fromJson)
        .toList();
  }

  Future<SocialPostModel> getPostDetail(String postId) async {
    final response = await _client.get('/social/posts/$postId');
    return SocialPostModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  Future<String?> uploadPostPhoto(
    String filePath, {
    List<int>? bytes,
    String? fileName,
  }) async {
    final resolvedName = (fileName != null && fileName.isNotEmpty)
        ? fileName
        : filePath.split(RegExp(r'[/\\]')).last;
    final multipart = bytes != null
        ? MultipartFile.fromBytes(
            bytes,
            filename: resolvedName.isNotEmpty ? resolvedName : 'cat_photo.jpg',
          )
        : await MultipartFile.fromFile(filePath, filename: resolvedName);
    final formData = FormData.fromMap({
      'purpose': 'cat_photo',
      'file': multipart,
    });
    final response = await _client.post(
      '/media',
      data: formData,
      headers: {'Content-Type': 'multipart/form-data'},
    );
    return response.data['data']?['id']?.toString();
  }

  Future<SocialPostModel> createPost({
    required String content,
    String? mediaId,
    String? catId,
    bool isUnregisteredCat = false,
    String? spotText,
  }) async {
    final response = await _client.post(
      '/social/posts',
      data: {
        'content': content,
        if (mediaId != null) 'media_id': mediaId,
        if (catId != null && catId.isNotEmpty) 'cat_id': catId,
        if ((catId == null || catId.isEmpty) && isUnregisteredCat)
          'is_unregistered_cat': true,
        if (spotText != null && spotText.trim().isNotEmpty) 'spot_text': spotText.trim(),
      },
    );
    return SocialPostModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> togglePostLike(String postId) async {
    final response = await _client.post('/social/posts/$postId/like');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<void> recordPostShare(String postId) async {
    await _client.post('/social/posts/$postId/share');
  }

  Future<SocialCommentModel> addPostComment({
    required String postId,
    required String content,
    String? parentId,
  }) async {
    final response = await _client.post(
      '/social/posts/$postId/comments',
      data: {
        'content': content,
        if (parentId != null) 'parent_id': parentId,
      },
    );
    return SocialCommentModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> togglePostCommentLike(String commentId) async {
    final response = await _client.post('/social/posts/comments/$commentId/like');
    return response.data['data'] as Map<String, dynamic>;
  }

  Future<List<SocialNotificationModel>> getNotifications() async {
    final response = await _client.get('/social/notifications');
    final list = response.data['data'] as List? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SocialNotificationModel.fromJson)
        .toList();
  }

  Future<void> markNotificationRead(String id) async {
    await _client.post('/social/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _client.post('/social/notifications/read-all');
  }
}
