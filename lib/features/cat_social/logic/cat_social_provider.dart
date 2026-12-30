import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../data/cat_social_models.dart';
import '../data/cat_social_service.dart';
import '../data/demo_social_repository.dart';

class CatSocialProvider extends ChangeNotifier {
  CatSocialProvider({
    bool? isDemo,
    CatSocialService? service,
    DateTime? clockNow,
  })  : isDemo = isDemo ?? AppConstants.demoMode,
        _service = service ?? CatSocialService() {
    if (this.isDemo) {
      final now = clockNow ?? DateTime.now();
      _catalogCats = DemoSocialRepository.initialCatalogCats(now);
      _posts = DemoSocialRepository.initialPosts(now);
      _notifications = DemoSocialRepository.initialNotifications(now);
    }
  }

  final bool isDemo;
  final CatSocialService _service;

  List<SocialCatalogCatModel> _catalogCats = [];
  List<SocialPostModel> _posts = [];
  List<SocialNotificationModel> _notifications = [];

  TimelineFilter _timelineFilter = TimelineFilter.recent;
  String _catalogQuery = '';
  String _catalogZone = 'Semua';

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _requiresAuth = false;
  String? _errorMessage;
  bool _usedCatOfDayFallback = false;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get requiresAuth => _requiresAuth;
  String? get errorMessage => _errorMessage;
  TimelineFilter get timelineFilter => _timelineFilter;
  String get catalogQuery => _catalogQuery;
  String get catalogZone => _catalogZone;
  bool get usedCatOfDayFallback => _usedCatOfDayFallback;

  List<SocialCatalogCatModel> get allCatalogCats => List.unmodifiable(_catalogCats);
  List<SocialNotificationModel> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationsCount => _notifications.where((n) => !n.isRead).length;

  List<SocialCatalogCatModel> get filteredCatalogCats {
    final q = _catalogQuery.trim().toLowerCase();
    final filtered = _catalogCats.where((cat) {
      final matchesQuery = q.isEmpty ||
          cat.name.toLowerCase().contains(q) ||
          cat.uniqueCode.toLowerCase().contains(q) ||
          cat.furColor.toLowerCase().contains(q) ||
          cat.furPattern.toLowerCase().contains(q) ||
          cat.zoneName.toLowerCase().contains(q);
      final matchesZone = _catalogZone == 'Semua' ||
          _catalogZone == 'Terpopuler' ||
          cat.zoneName.toLowerCase().contains(_catalogZone.toLowerCase());
      return matchesQuery && matchesZone;
    }).toList();

    if (_catalogZone == 'Terpopuler') {
      filtered.sort((a, b) => b.likesCount.compareTo(a.likesCount));
    }
    return filtered;
  }

  List<SocialPostModel> get visiblePosts {
    if (_timelineFilter == TimelineFilter.catOfDay) {
      final cutoff = DateTime.now().subtract(const Duration(hours: 24));
      final normalPosts = _posts.where((p) => !p.isPromoted).toList();
      final last24h = normalPosts.where((p) => p.createdAt.isAfter(cutoff)).toList();

      List<SocialPostModel> pool;
      if (last24h.isNotEmpty) {
        _usedCatOfDayFallback = false;
        pool = last24h;
      } else {
        _usedCatOfDayFallback = normalPosts.isNotEmpty;
        pool = normalPosts;
      }

      pool.sort((a, b) => b.engagementScore.compareTo(a.engagementScore));
      return pool;
    }

    _usedCatOfDayFallback = false;
    final normals = _posts.where((p) => !p.isPromoted).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final promoted = _posts.where((p) => p.isPromoted).toList();

    if (promoted.isEmpty) return normals;
    if (normals.length < 2) return [...normals, ...promoted];

    // Blend promoted admin community post into feed (never pinned at #1)
    final merged = List<SocialPostModel>.from(normals);
    final insertIndex = min(2, merged.length);
    merged.insert(insertIndex, promoted.first);
    return merged;
  }

  SocialCatalogCatModel? catalogCatById(String catId) {
    for (final cat in _catalogCats) {
      if (cat.id == catId) return cat;
    }
    return null;
  }

  SocialPostModel? postById(String postId) {
    for (final post in _posts) {
      if (post.id == postId) return post;
    }
    return null;
  }

  void clearSession() {
    if (isDemo) return;
    _catalogCats = [];
    _posts = [];
    _notifications = [];
    _errorMessage = null;
    _requiresAuth = false;
    _isLoading = false;
    notifyListeners();
  }

  bool _isUnauthorizedError(Object error) {
    if (error is DioException) {
      if (error.response?.statusCode == 401) return true;
      final msg = error.response?.data is Map
          ? (error.response?.data['message']?.toString() ?? '')
          : '';
      if (msg.toLowerCase().contains('unauthenticated')) return true;
    }
    final text = error.toString().toLowerCase();
    return text.contains('401') || text.contains('unauthenticated');
  }

  String _friendlyError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        final msg = data['message'].toString().trim();
        if (msg.isNotEmpty) return msg;
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Server belum terhubung. Periksa koneksi lalu coba lagi.';
      }
    }
    return 'Data komunitas belum dapat dimuat. Silakan coba lagi.';
  }

  Future<void> loadInitialData({bool refresh = false}) async {
    if (isDemo) {
      notifyListeners();
      return;
    }
    if (_isLoading && !refresh) return;

    _isLoading = true;
    _requiresAuth = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final catalogFuture = _service.getCatalog();
      final postsFuture = _service.getPosts(filter: _timelineFilter);
      final notificationsFuture = _service
          .getNotifications()
          .catchError((_) => const <SocialNotificationModel>[]);

      final results = await Future.wait([
        catalogFuture,
        postsFuture,
        notificationsFuture,
      ]);
      _catalogCats = results[0] as List<SocialCatalogCatModel>;
      _posts = results[1] as List<SocialPostModel>;
      _notifications = results[2] as List<SocialNotificationModel>;
      _requiresAuth = false;
      _errorMessage = null;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      if (_isUnauthorizedError(e)) {
        _requiresAuth = true;
        _errorMessage = null;
      } else {
        _errorMessage = _friendlyError(e);
      }
      notifyListeners();
    }
  }

  Future<void> setTimelineFilter(TimelineFilter filter) async {
    _timelineFilter = filter;
    notifyListeners();
    if (!isDemo) {
      try {
        _posts = await _service.getPosts(filter: filter);
        _requiresAuth = false;
        _errorMessage = null;
        notifyListeners();
      } catch (e) {
        if (_isUnauthorizedError(e)) {
          _requiresAuth = true;
          _errorMessage = null;
        } else {
          _errorMessage = _friendlyError(e);
        }
        notifyListeners();
      }
    }
  }

  void setCatalogFilter({String? query, String? zone}) {
    if (query != null) _catalogQuery = query;
    if (zone != null) _catalogZone = zone;
    notifyListeners();
  }

  Future<SocialCatalogCatModel?> fetchCatalogDetail(String catId) async {
    if (isDemo) return catalogCatById(catId);
    try {
      final detail = await _service.getCatalogDetail(catId);
      final idx = _catalogCats.indexWhere((c) => c.id == catId);
      if (idx >= 0) {
        _catalogCats[idx] = detail;
      } else {
        _catalogCats.add(detail);
      }
      notifyListeners();
      return detail;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return catalogCatById(catId);
    }
  }

  Future<void> toggleCatLike(String catId) async {
    final idx = _catalogCats.indexWhere((c) => c.id == catId);
    if (idx < 0) return;

    final current = _catalogCats[idx];
    final nextLiked = !current.isLiked;
    _catalogCats[idx] = current.copyWith(
      isLiked: nextLiked,
      likesCount: max(0, current.likesCount + (nextLiked ? 1 : -1)),
    );
    notifyListeners();

    if (!isDemo) {
      try {
        final res = await _service.toggleCatLike(catId);
        _catalogCats[idx] = _catalogCats[idx].copyWith(
          isLiked: res['is_liked'] == true,
          likesCount: (res['likes_count'] as num?)?.toInt() ?? _catalogCats[idx].likesCount,
        );
        notifyListeners();
      } catch (_) {
        _catalogCats[idx] = current;
        notifyListeners();
      }
    }
  }

  Future<bool> addCatComment({
    required String catId,
    required String content,
    String? parentId,
    String authorName = 'Budi Mahasiswa',
  }) async {
    final clean = content.trim();
    if (clean.isEmpty) return false;

    final idx = _catalogCats.indexWhere((c) => c.id == catId);
    if (idx < 0) return false;

    if (isDemo) {
      final cat = _catalogCats[idx];
      final newComment = SocialCommentModel(
        id: 'cc_${DateTime.now().millisecondsSinceEpoch}',
        parentId: parentId,
        userId: 'current_user',
        authorName: authorName,
        authorRole: 'Mahasiswa',
        content: clean,
        createdAt: DateTime.now(),
      );

      final updatedComments = List<SocialCommentModel>.from(cat.comments);
      if (parentId != null) {
        final pIdx = updatedComments.indexWhere((c) => c.id == parentId);
        if (pIdx >= 0) {
          final parent = updatedComments[pIdx];
          updatedComments[pIdx] = parent.copyWith(
            replies: [...parent.replies, newComment],
          );
        }
      } else {
        updatedComments.insert(0, newComment);
      }

      final updatedOverview = parentId == null
          ? DemoSocialRepository.refreshAiOverview(cat: cat, comments: updatedComments)
          : cat.aiOverview;

      _catalogCats[idx] = cat.copyWith(
        comments: updatedComments,
        commentsCount: updatedComments.length,
        aiOverview: updatedOverview,
      );
      notifyListeners();
      return true;
    }

    _isSubmitting = true;
    notifyListeners();
    try {
      await _service.addCatComment(catId: catId, content: clean, parentId: parentId);
      await fetchCatalogDetail(catId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isSubmitting = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleCatCommentLike(String catId, String commentId) async {
    final catIdx = _catalogCats.indexWhere((c) => c.id == catId);
    if (catIdx < 0) return;
    final cat = _catalogCats[catIdx];
    final updatedComments = cat.comments.map((cm) {
      if (cm.id != commentId) return cm;
      final next = !cm.isLiked;
      return cm.copyWith(
        isLiked: next,
        likesCount: max(0, cm.likesCount + (next ? 1 : -1)),
      );
    }).toList();

    _catalogCats[catIdx] = cat.copyWith(comments: updatedComments);
    notifyListeners();

    if (!isDemo) {
      try {
        await _service.toggleCatCommentLike(commentId);
      } catch (_) {}
    }
  }

  Future<bool> createPost({
    required String content,
    String? catId,
    bool isUnregisteredCat = false,
    String? spotText,
    String? localImagePath,
    List<int>? localImageBytes,
    String? localImageName,
    String? demoAssetImage,
    String authorName = 'Budi Mahasiswa',
  }) async {
    final clean = content.trim();
    if (clean.isEmpty) return false;

    if (isDemo) {
      final cat = catId != null ? catalogCatById(catId) : null;
      final newPost = SocialPostModel(
        id: 'post_${DateTime.now().millisecondsSinceEpoch}',
        userId: 'current_user',
        authorName: authorName,
        authorHandle: '@${authorName.toLowerCase().replaceAll(' ', '.')}',
        authorRoleLabel: 'Mahasiswa',
        catId: cat?.id,
        catName: cat?.name ?? (isUnregisteredCat ? 'Tanpa Kalung · Belum Terdaftar' : null),
        catUniqueCode: cat?.uniqueCode,
        spotText: spotText?.trim().isNotEmpty == true ? spotText!.trim() : null,
        localImagePath: localImagePath,
        assetImage: localImagePath == null ? demoAssetImage : null,
        content: clean,
        createdAt: DateTime.now(),
      );
      _posts.insert(0, newPost);
      _timelineFilter = TimelineFilter.recent;
      notifyListeners();
      return true;
    }

    _isSubmitting = true;
    notifyListeners();
    try {
      String? mediaId;
      if (localImagePath != null && localImagePath.isNotEmpty) {
        mediaId = await _service.uploadPostPhoto(
          localImagePath,
          bytes: localImageBytes,
          fileName: localImageName,
        );
      }
      final created = await _service.createPost(
        content: clean,
        mediaId: mediaId,
        catId: catId,
        isUnregisteredCat: isUnregisteredCat,
        spotText: spotText,
      );
      _posts.insert(0, created);
      _timelineFilter = TimelineFilter.recent;
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isSubmitting = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> togglePostLike(String postId) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;

    final current = _posts[idx];
    final nextLiked = !current.isLiked;
    _posts[idx] = current.copyWith(
      isLiked: nextLiked,
      likesCount: max(0, current.likesCount + (nextLiked ? 1 : -1)),
    );
    notifyListeners();

    if (!isDemo) {
      try {
        final res = await _service.togglePostLike(postId);
        _posts[idx] = _posts[idx].copyWith(
          isLiked: res['is_liked'] == true,
          likesCount: (res['likes_count'] as num?)?.toInt() ?? _posts[idx].likesCount,
        );
        notifyListeners();
      } catch (_) {
        _posts[idx] = current;
        notifyListeners();
      }
    }
  }

  Future<void> recordPostShare(String postId) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;

    final current = _posts[idx];
    _posts[idx] = current.copyWith(sharesCount: current.sharesCount + 1);
    notifyListeners();

    if (!isDemo) {
      try {
        await _service.recordPostShare(postId);
      } catch (_) {}
    }
  }

  Future<bool> addPostComment({
    required String postId,
    required String content,
    String? parentId,
    String authorName = 'Budi Mahasiswa',
  }) async {
    final clean = content.trim();
    if (clean.isEmpty) return false;

    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx < 0) return false;

    if (isDemo) {
      final post = _posts[idx];
      final newComment = SocialCommentModel(
        id: 'pc_${DateTime.now().millisecondsSinceEpoch}',
        parentId: parentId,
        userId: 'current_user',
        authorName: authorName,
        authorRole: 'Mahasiswa',
        content: clean,
        createdAt: DateTime.now(),
      );

      final updatedComments = List<SocialCommentModel>.from(post.comments);
      if (parentId != null) {
        final pIdx = updatedComments.indexWhere((c) => c.id == parentId);
        if (pIdx >= 0) {
          final parent = updatedComments[pIdx];
          updatedComments[pIdx] = parent.copyWith(
            replies: [...parent.replies, newComment],
          );
        }
      } else {
        updatedComments.add(newComment);
      }

      _posts[idx] = post.copyWith(
        comments: updatedComments,
        commentsCount: post.commentsCount + 1,
      );
      notifyListeners();
      return true;
    }

    try {
      await _service.addPostComment(postId: postId, content: clean, parentId: parentId);
      final updatedPost = await _service.getPostDetail(postId);
      _posts[idx] = updatedPost;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> togglePostCommentLike(String postId, String commentId) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;

    final post = _posts[idx];
    final updatedComments = post.comments.map((cm) {
      if (cm.id != commentId) return cm;
      final next = !cm.isLiked;
      return cm.copyWith(
        isLiked: next,
        likesCount: max(0, cm.likesCount + (next ? 1 : -1)),
      );
    }).toList();

    _posts[idx] = post.copyWith(comments: updatedComments);
    notifyListeners();

    if (!isDemo) {
      try {
        await _service.togglePostCommentLike(commentId);
      } catch (_) {}
    }
  }

  Future<void> markNotificationRead(String id) async {
    _notifications = _notifications
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    notifyListeners();
    if (!isDemo) {
      try {
        await _service.markNotificationRead(id);
      } catch (_) {}
    }
  }

  Future<void> markAllNotificationsRead() async {
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    if (!isDemo) {
      try {
        await _service.markAllNotificationsRead();
      } catch (_) {}
    }
  }
}
