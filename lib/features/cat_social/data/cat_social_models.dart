enum TimelineFilter { catOfDay, recent }

class AiTopicChip {
  final String label;
  final int count;
  final List<String> terms;

  const AiTopicChip({
    required this.label,
    required this.count,
    this.terms = const [],
  });

  String get displayText => '$label ($count)';

  bool matchesComment(SocialCommentModel comment) {
    final combined = '${comment.content} ${comment.replies.map((r) => r.content).join(' ')}'
        .toLowerCase();
    if (terms.isEmpty) {
      return combined.contains(label.toLowerCase());
    }
    return terms.any((term) => combined.contains(term.toLowerCase()));
  }

  factory AiTopicChip.fromDynamic(dynamic item) {
    if (item is Map<String, dynamic> || item is Map) {
      final map = Map<String, dynamic>.from(item as Map);
      final rawLabel =
          (map['label'] ?? map['tag'] ?? 'Topik').toString().replaceFirst('#', '').trim();
      final count = ((map['count'] ?? map['mentions'] ?? 1) as num).toInt();
      final rawTerms = map['terms'] as List?;
      return AiTopicChip(
        label: rawLabel,
        count: count,
        terms: rawTerms != null
            ? rawTerms.map((e) => e.toString()).toList()
            : [rawLabel.toLowerCase()],
      );
    }
    final clean = item.toString().replaceFirst('#', '').trim();
    return AiTopicChip(
      label: clean,
      count: 1,
      terms: [clean.toLowerCase()],
    );
  }

  AiTopicChip copyWith({int? count, List<String>? terms}) {
    return AiTopicChip(
      label: label,
      count: count ?? this.count,
      terms: terms ?? this.terms,
    );
  }
}

class AiOverviewModel {
  final String summaryText;
  final String? extractedTraits;
  final String? extractedHabits;
  final String? extractedActiveHours;
  final List<AiTopicChip> topics;
  final int sourceCommentsCount;
  final DateTime? updatedAt;

  const AiOverviewModel({
    required this.summaryText,
    this.extractedTraits,
    this.extractedHabits,
    this.extractedActiveHours,
    this.topics = const [],
    this.sourceCommentsCount = 0,
    this.updatedAt,
  });

  factory AiOverviewModel.fromJson(Map<String, dynamic> json) {
    final rawTopics = json['topics'] ?? json['top_keywords'];
    final parsedTopics = <AiTopicChip>[];
    if (rawTopics is List) {
      for (final item in rawTopics) {
        parsedTopics.add(AiTopicChip.fromDynamic(item));
      }
    }

    return AiOverviewModel(
      summaryText: json['summary_text']?.toString() ?? '',
      extractedTraits: json['extracted_traits']?.toString(),
      extractedHabits: json['extracted_habits']?.toString(),
      extractedActiveHours: json['extracted_active_hours']?.toString(),
      topics: parsedTopics,
      sourceCommentsCount: (json['source_comments_count'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  AiOverviewModel copyWith({
    String? summaryText,
    String? extractedTraits,
    String? extractedHabits,
    String? extractedActiveHours,
    List<AiTopicChip>? topics,
    int? sourceCommentsCount,
    DateTime? updatedAt,
  }) {
    return AiOverviewModel(
      summaryText: summaryText ?? this.summaryText,
      extractedTraits: extractedTraits ?? this.extractedTraits,
      extractedHabits: extractedHabits ?? this.extractedHabits,
      extractedActiveHours: extractedActiveHours ?? this.extractedActiveHours,
      topics: topics ?? this.topics,
      sourceCommentsCount: sourceCommentsCount ?? this.sourceCommentsCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SocialCommentModel {
  final String id;
  final String? parentId;
  final String userId;
  final String authorName;
  final String? authorRole;
  final String? authorAvatarUrl;
  final String content;
  final int likesCount;
  final bool isLiked;
  final DateTime createdAt;
  final List<SocialCommentModel> replies;

  const SocialCommentModel({
    required this.id,
    this.parentId,
    required this.userId,
    required this.authorName,
    this.authorRole,
    this.authorAvatarUrl,
    required this.content,
    this.likesCount = 0,
    this.isLiked = false,
    required this.createdAt,
    this.replies = const [],
  });

  factory SocialCommentModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>?;
    final rawReplies = json['replies'] as List?;

    return SocialCommentModel(
      id: json['id']?.toString() ?? '',
      parentId: json['parent_id']?.toString(),
      userId: json['user_id']?.toString() ?? userMap?['id']?.toString() ?? '',
      authorName:
          json['author_name']?.toString() ?? userMap?['name']?.toString() ?? 'Teman Kucing',
      authorRole: json['author_role']?.toString() ?? userMap?['user_type']?.toString(),
      authorAvatarUrl: json['author_avatar_url']?.toString() ?? userMap?['avatar_url']?.toString(),
      content: json['content']?.toString() ?? '',
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      replies: rawReplies != null
          ? rawReplies
              .whereType<Map<String, dynamic>>()
              .map(SocialCommentModel.fromJson)
              .toList()
          : const [],
    );
  }

  SocialCommentModel copyWith({
    int? likesCount,
    bool? isLiked,
    List<SocialCommentModel>? replies,
  }) {
    return SocialCommentModel(
      id: id,
      parentId: parentId,
      userId: userId,
      authorName: authorName,
      authorRole: authorRole,
      authorAvatarUrl: authorAvatarUrl,
      content: content,
      likesCount: likesCount ?? this.likesCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt,
      replies: replies ?? this.replies,
    );
  }
}

class SocialCatalogCatModel {
  final String id;
  final String uniqueCode;
  final String name;
  final String furColor;
  final String furPattern;
  final String gender;
  final String ageGroup;
  final bool? isSterilized;
  final String healthStatus;
  final String presenceStatus;
  final String adoptionStatus;
  final String zoneName;
  final String? photoUrl;
  final String? assetImage;
  final int likesCount;
  final int commentsCount;
  final bool isLiked;
  final AiOverviewModel? aiOverview;
  final List<SocialCommentModel> comments;

  const SocialCatalogCatModel({
    required this.id,
    required this.uniqueCode,
    required this.name,
    required this.furColor,
    required this.furPattern,
    required this.gender,
    this.ageGroup = 'ADULT',
    this.isSterilized,
    this.healthStatus = 'HEALTHY',
    this.presenceStatus = 'ON_CAMPUS',
    this.adoptionStatus = 'UNREVIEWED',
    required this.zoneName,
    this.photoUrl,
    this.assetImage,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.isLiked = false,
    this.aiOverview,
    this.comments = const [],
  });

  String get genderLabel {
    switch (gender.toUpperCase()) {
      case 'MALE':
        return 'Jantan';
      case 'FEMALE':
        return 'Betina';
      default:
        return 'Belum Diketahui';
    }
  }

  String get sterilizedLabel {
    if (isSterilized == true) return 'Sudah Steril';
    if (isSterilized == false) return 'Belum Steril';
    return 'Belum Diketahui';
  }

  String get healthLabel {
    switch (healthStatus.toUpperCase()) {
      case 'HEALTHY':
        return 'Sehat';
      case 'SICK':
        return 'Sakit';
      case 'INJURED':
        return 'Terluka';
      case 'UNDER_CARE':
        return 'Dalam Perawatan';
      default:
        return 'Belum Diketahui';
    }
  }

  factory SocialCatalogCatModel.fromJson(Map<String, dynamic> json) {
    final colorPattern = json['color_pattern']?.toString() ?? 'Domestik';
    final rawComments = json['comments'] as List?;
    final rawOverview = json['ai_overview'] as Map<String, dynamic>?;
    final territoryMap = json['territory'] as Map<String, dynamic>?;

    return SocialCatalogCatModel(
      id: json['id']?.toString() ?? '',
      uniqueCode: json['unique_code']?.toString() ?? 'CAT',
      name: json['name']?.toString() ?? 'Tanpa Nama',
      furColor: json['fur_color']?.toString() ?? colorPattern,
      furPattern: json['fur_pattern']?.toString() ?? colorPattern,
      gender: json['gender']?.toString() ?? 'UNKNOWN',
      ageGroup: json['age_group']?.toString() ?? 'UNKNOWN',
      isSterilized: json['is_sterilized'] is bool ? json['is_sterilized'] as bool : null,
      healthStatus: json['health_status']?.toString() ?? 'HEALTHY',
      presenceStatus: json['presence_status']?.toString() ?? 'ON_CAMPUS',
      adoptionStatus: json['adoption_status']?.toString() ?? 'UNREVIEWED',
      zoneName: json['zone_name']?.toString() ??
          territoryMap?['code']?.toString() ??
          territoryMap?['name']?.toString() ??
          'Kampus Tel-U',
      photoUrl: json['photo_url']?.toString() ?? json['primary_photo_url']?.toString(),
      assetImage: json['asset_image']?.toString(),
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? (rawComments?.length ?? 0),
      isLiked: json['is_liked'] == true,
      aiOverview: rawOverview != null ? AiOverviewModel.fromJson(rawOverview) : null,
      comments: rawComments != null
          ? rawComments
              .whereType<Map<String, dynamic>>()
              .map(SocialCommentModel.fromJson)
              .toList()
          : const [],
    );
  }

  SocialCatalogCatModel copyWith({
    int? likesCount,
    int? commentsCount,
    bool? isLiked,
    AiOverviewModel? aiOverview,
    List<SocialCommentModel>? comments,
  }) {
    return SocialCatalogCatModel(
      id: id,
      uniqueCode: uniqueCode,
      name: name,
      furColor: furColor,
      furPattern: furPattern,
      gender: gender,
      ageGroup: ageGroup,
      isSterilized: isSterilized,
      healthStatus: healthStatus,
      presenceStatus: presenceStatus,
      adoptionStatus: adoptionStatus,
      zoneName: zoneName,
      photoUrl: photoUrl,
      assetImage: assetImage,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isLiked: isLiked ?? this.isLiked,
      aiOverview: aiOverview ?? this.aiOverview,
      comments: comments ?? this.comments,
    );
  }
}

class SocialPostModel {
  final String id;
  final String userId;
  final String authorName;
  final String authorHandle;
  final String authorRoleLabel;
  final String? authorAvatarUrl;
  final String? catId;
  final String? catName;
  final String? catUniqueCode;
  final String? spotText;
  final String? imageUrl;
  final String? assetImage;
  final String? localImagePath;
  final String content;
  final bool isPromoted;
  final int likesCount;
  final int commentsCount;
  final int sharesCount;
  final bool isLiked;
  final DateTime createdAt;
  final List<SocialCommentModel> comments;

  const SocialPostModel({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.authorHandle,
    this.authorRoleLabel = 'Mahasiswa',
    this.authorAvatarUrl,
    this.catId,
    this.catName,
    this.catUniqueCode,
    this.spotText,
    this.imageUrl,
    this.assetImage,
    this.localImagePath,
    required this.content,
    this.isPromoted = false,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.sharesCount = 0,
    this.isLiked = false,
    required this.createdAt,
    this.comments = const [],
  });

  int get engagementScore => likesCount + (commentsCount * 2) + sharesCount;

  factory SocialPostModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>?;
    final catMap = json['cat'] as Map<String, dynamic>?;
    final rawComments = json['comments'] as List?;

    return SocialPostModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? userMap?['id']?.toString() ?? '',
      authorName:
          json['author_name']?.toString() ?? userMap?['name']?.toString() ?? 'Pengguna Meowtopia',
      authorHandle: json['author_handle']?.toString() ??
          '@${(userMap?['name']?.toString() ?? 'user').toLowerCase().replaceAll(' ', '')}',
      authorRoleLabel: json['author_role']?.toString() ?? userMap?['user_type']?.toString() ?? 'Pengguna',
      authorAvatarUrl: json['author_avatar_url']?.toString() ?? userMap?['avatar_url']?.toString(),
      catId: json['cat_id']?.toString() ?? catMap?['id']?.toString(),
      catName: json['cat_name']?.toString() ?? catMap?['name']?.toString(),
      catUniqueCode: json['cat_unique_code']?.toString() ?? catMap?['unique_code']?.toString(),
      spotText: json['spot_text']?.toString(),
      imageUrl: json['image_url']?.toString(),
      assetImage: json['asset_image']?.toString(),
      content: json['content']?.toString() ?? '',
      isPromoted: json['is_promoted'] == true,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? (rawComments?.length ?? 0),
      sharesCount: (json['shares_count'] as num?)?.toInt() ?? 0,
      isLiked: json['is_liked'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
      comments: rawComments != null
          ? rawComments
              .whereType<Map<String, dynamic>>()
              .map(SocialCommentModel.fromJson)
              .toList()
          : const [],
    );
  }

  SocialPostModel copyWith({
    int? likesCount,
    int? commentsCount,
    int? sharesCount,
    bool? isLiked,
    List<SocialCommentModel>? comments,
  }) {
    return SocialPostModel(
      id: id,
      userId: userId,
      authorName: authorName,
      authorHandle: authorHandle,
      authorRoleLabel: authorRoleLabel,
      authorAvatarUrl: authorAvatarUrl,
      catId: catId,
      catName: catName,
      catUniqueCode: catUniqueCode,
      spotText: spotText,
      imageUrl: imageUrl,
      assetImage: assetImage,
      localImagePath: localImagePath,
      content: content,
      isPromoted: isPromoted,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      sharesCount: sharesCount ?? this.sharesCount,
      isLiked: isLiked ?? this.isLiked,
      createdAt: createdAt,
      comments: comments ?? this.comments,
    );
  }
}

class SocialNotificationModel {
  final String id;
  final String actorName;
  final String interactionType;
  final String targetType;
  final String targetId;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  const SocialNotificationModel({
    required this.id,
    required this.actorName,
    required this.interactionType,
    required this.targetType,
    required this.targetId,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });

  factory SocialNotificationModel.fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    return SocialNotificationModel(
      id: json['id']?.toString() ?? '',
      actorName: dataMap['actor_name']?.toString() ?? 'Teman Kucing',
      interactionType: dataMap['interaction_type']?.toString() ?? 'comment',
      targetType: dataMap['target_type']?.toString() ?? 'post',
      targetId: dataMap['target_id']?.toString() ?? '',
      message: dataMap['message']?.toString() ?? 'Berinteraksi dengan postinganmu.',
      isRead: json['read_at'] != null || json['is_read'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  SocialNotificationModel copyWith({bool? isRead}) {
    return SocialNotificationModel(
      id: id,
      actorName: actorName,
      interactionType: interactionType,
      targetType: targetType,
      targetId: targetId,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }
}
