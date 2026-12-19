import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';

class TelkomCampusLocation {
  final int number;
  final String name;
  final String codePrefix;
  final double latitude;
  final double longitude;

  const TelkomCampusLocation({
    required this.number,
    required this.name,
    required this.codePrefix,
    required this.latitude,
    required this.longitude,
  });

  /// Referensi Resmi 38 Lokasi Kampus Telkom University Berdasarkan Denah Resmi Kampus.
  static const List<TelkomCampusLocation> all = [
    TelkomCampusLocation(number: 1, name: 'Telkom University Landmark Tower (TULT)', codePrefix: 'SPOT-TULT', latitude: -6.9693000, longitude: 107.6281500),
    TelkomCampusLocation(number: 2, name: 'Kantin TULT', codePrefix: 'SPOT-KTULT', latitude: -6.9698500, longitude: 107.6281000),
    TelkomCampusLocation(number: 3, name: 'Asrama Putra', codePrefix: 'SPOT-ASPA', latitude: -6.9704500, longitude: 107.6279500),
    TelkomCampusLocation(number: 4, name: 'Gedung Batek - BTP (Bandung Techno Park)', codePrefix: 'SPOT-BTP', latitude: -6.9703500, longitude: 107.6299500),
    TelkomCampusLocation(number: 5, name: 'Sport Center', codePrefix: 'SPOT-SPORT', latitude: -6.9712500, longitude: 107.6283500),
    TelkomCampusLocation(number: 6, name: 'Asrama Putri', codePrefix: 'SPOT-ASRP', latitude: -6.9722000, longitude: 107.6286500),
    TelkomCampusLocation(number: 7, name: 'Gedung Tokong Nanas (Gd. Kuliah Umum-GKU)', codePrefix: 'SPOT-GKU', latitude: -6.9719500, longitude: 107.6295500),
    TelkomCampusLocation(number: 8, name: 'Tel-U Coffee', codePrefix: 'SPOT-COFFEE', latitude: -6.9717500, longitude: 107.6290500),
    TelkomCampusLocation(number: 9, name: 'Gedung Lingian - Gd.L (Lab. Perhotelan)', codePrefix: 'SPOT-LING', latitude: -6.9727500, longitude: 107.6294500),
    TelkomCampusLocation(number: 10, name: 'Research & Recreation Area', codePrefix: 'SPOT-RRA', latitude: -6.9711000, longitude: 107.6297500),
    TelkomCampusLocation(number: 11, name: 'Gedung Benggala - TUCH (Tel-U Convention Center)', codePrefix: 'SPOT-TUCH', latitude: -6.9716500, longitude: 107.6307500),
    TelkomCampusLocation(number: 12, name: 'Gedung Sebatik (FIK)', codePrefix: 'SPOT-FIK', latitude: -6.9720500, longitude: 107.6311500),
    TelkomCampusLocation(number: 13, name: 'Gd. Miossu & Maratua (Gd. C & D - FEB)', codePrefix: 'SPOT-FEB', latitude: -6.9715500, longitude: 107.6319500),
    TelkomCampusLocation(number: 14, name: 'Open Library', codePrefix: 'SPOT-LIB', latitude: -6.9719500, longitude: 107.6322500),
    TelkomCampusLocation(number: 15, name: 'Kantin Dekanat', codePrefix: 'SPOT-KDEK', latitude: -6.9722000, longitude: 107.6326500),
    TelkomCampusLocation(number: 16, name: 'Gd. Kawalusu & Intata (Gd. A & B - FKS)', codePrefix: 'SPOT-FKS', latitude: -6.9725500, longitude: 107.6329000),
    TelkomCampusLocation(number: 17, name: 'Gedung Selaru (FIT)', codePrefix: 'SPOT-FIT', latitude: -6.9731500, longitude: 107.6324500),
    TelkomCampusLocation(number: 18, name: 'Danau (Situ Techno)', codePrefix: 'SPOT-DANAU', latitude: -6.9729500, longitude: 107.6311500),
    TelkomCampusLocation(number: 19, name: 'Gedung Bangkit (Gd. Rektorat)', codePrefix: 'SPOT-REKT', latitude: -6.9734500, longitude: 107.6301500),
    TelkomCampusLocation(number: 20, name: 'Gedung Damar - Gd. K (Gedung Auditorium)', codePrefix: 'SPOT-DAMAR', latitude: -6.9738500, longitude: 107.6295500),
    TelkomCampusLocation(number: 21, name: 'Grha Wiyata Cacuk Sudarijanto', codePrefix: 'SPOT-CACUK', latitude: -6.9740500, longitude: 107.6306500),
    TelkomCampusLocation(number: 22, name: 'Gedung Deli (Gd. P)', codePrefix: 'SPOT-DELI', latitude: -6.9742500, longitude: 107.6290500),
    TelkomCampusLocation(number: 23, name: 'Gedung Arakula (Gd. O)', codePrefix: 'SPOT-ARAK', latitude: -6.9747500, longitude: 107.6288500),
    TelkomCampusLocation(number: 24, name: 'Gedung Barung (Gd. N)', codePrefix: 'SPOT-BARUNG', latitude: -6.9752500, longitude: 107.6291800),
    TelkomCampusLocation(number: 25, name: 'Gedung Penambulai (Gd. D)', codePrefix: 'SPOT-PENAM', latitude: -6.9747000, longitude: 107.6298500),
    TelkomCampusLocation(number: 26, name: 'Gedung Panehan (Gd. G - Pascasarjana)', codePrefix: 'SPOT-PANEH', latitude: -6.9749500, longitude: 107.6303500),
    TelkomCampusLocation(number: 27, name: 'Gedung Karang (Gd. C - Pascasarjana)', codePrefix: 'SPOT-KARANG', latitude: -6.9748000, longitude: 107.6308500),
    TelkomCampusLocation(number: 28, name: 'Gedung Pelampong - GSG (Gd. H - GD. Serba Guna)', codePrefix: 'SPOT-GSG', latitude: -6.9755500, longitude: 107.6295500),
    TelkomCampusLocation(number: 29, name: 'Gd. Kultubai Utara (Gd. E)', codePrefix: 'SPOT-KULTU', latitude: -6.9755000, longitude: 107.6301500),
    TelkomCampusLocation(number: 30, name: 'Gd. Kultubai Selatan (Gd. F)', codePrefix: 'SPOT-KULTS', latitude: -6.9759500, longitude: 107.6304500),
    TelkomCampusLocation(number: 31, name: 'Gedung Karaweira (Gd. Student Center)', codePrefix: 'SPOT-SC', latitude: -6.9761500, longitude: 107.6291500),
    TelkomCampusLocation(number: 32, name: 'Lapangan Tenis', codePrefix: 'SPOT-TENIS', latitude: -6.9763500, longitude: 107.6294500),
    TelkomCampusLocation(number: 33, name: 'Gedung Alor (Gd. Business Center)', codePrefix: 'SPOT-ALOR', latitude: -6.9762500, longitude: 107.6299000),
    TelkomCampusLocation(number: 34, name: 'Kantin Teknik', codePrefix: 'SPOT-KTEK', latitude: -6.9765500, longitude: 107.6303500),
    TelkomCampusLocation(number: 35, name: 'Greenhouse', codePrefix: 'SPOT-GH', latitude: -6.9764500, longitude: 107.6309500),
    TelkomCampusLocation(number: 36, name: 'Pool KBM', codePrefix: 'SPOT-KBM', latitude: -6.9759500, longitude: 107.6317500),
    TelkomCampusLocation(number: 37, name: 'Masjid Syamsul Ulum', codePrefix: 'SPOT-MSU', latitude: -6.9752500, longitude: 107.6316500),
    TelkomCampusLocation(number: 38, name: 'Jogging Track', codePrefix: 'SPOT-JOG', latitude: -6.9743500, longitude: 107.6318500),
  ];

  static TelkomCampusLocation resolve(
    double latitude,
    double longitude, {
    String? code,
  }) {
    if (code != null && code.trim().isNotEmpty) {
      final upper = code.trim().toUpperCase();
      for (final loc in all) {
        final prefix = loc.codePrefix.toUpperCase();
        final fsPrefix = prefix.replaceFirst('SPOT-', 'FS-');
        if (upper.startsWith('$prefix-') || upper.startsWith('$fsPrefix-')) {
          return loc;
        }
      }
    }

    var best = all.first;
    var minDistSq = double.infinity;
    for (final loc in all) {
      final dLat = latitude - loc.latitude;
      final dLng = longitude - loc.longitude;
      final distSq = (dLat * dLat) + (dLng * dLng);
      if (distSq < minDistSq) {
        minDistSq = distSq;
        best = loc;
      }
    }
    return best;
  }
}

class SpotCatInfo {
  final String id;
  final String uniqueCode;
  final String name;
  final String? colorPattern;
  final String? photoUrl;
  final String? photoAsset;
  final String gender;
  final String ageGroup;
  final bool isSterilized;
  final bool isVaccinated;
  final String healthStatus;
  final String adoptionStatus;
  final String? temperament;
  final String? description;

  const SpotCatInfo({
    required this.id,
    required this.uniqueCode,
    required this.name,
    this.colorPattern,
    this.photoUrl,
    this.photoAsset,
    this.gender = 'UNKNOWN',
    this.ageGroup = 'ADULT',
    this.isSterilized = false,
    this.isVaccinated = false,
    this.healthStatus = 'HEALTHY',
    this.adoptionStatus = 'UNREVIEWED',
    this.temperament,
    this.description,
  });

  factory SpotCatInfo.fromJson(Map<String, dynamic> json) {
    final rawPhoto = json['photo_url']?.toString().trim();
    return SpotCatInfo(
      id: (json['id'] ?? '').toString(),
      uniqueCode: (json['unique_code'] ?? json['code'] ?? '').toString(),
      name: (json['name'] ?? 'Kucing Kampus').toString(),
      colorPattern: json['color_pattern']?.toString(),
      photoUrl: (rawPhoto != null && rawPhoto.isNotEmpty)
          ? resolveMediaUrl(rawPhoto)
          : null,
      photoAsset: json['photo_asset']?.toString(),
      gender: (json['gender'] ?? 'UNKNOWN').toString().toUpperCase(),
      ageGroup: (json['age_group'] ?? 'ADULT').toString().toUpperCase(),
      isSterilized: json['is_sterilized'] == true,
      isVaccinated: json['is_vaccinated'] == true,
      healthStatus: (json['health_status'] ?? 'HEALTHY')
          .toString()
          .toUpperCase(),
      adoptionStatus: (json['adoption_status'] ?? 'UNREVIEWED')
          .toString()
          .toUpperCase(),
      temperament: json['temperament']?.toString(),
      description: json['description']?.toString(),
    );
  }

  static String resolveMediaUrl(String raw) {
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      if (kIsWeb && raw.contains('10.0.2.2')) {
        return raw.replaceFirst('10.0.2.2', 'localhost');
      }
      return raw;
    }
    var base = AppConstants.apiBaseUrl;
    if (kIsWeb && base.contains('10.0.2.2')) {
      base = base.replaceFirst('10.0.2.2', 'localhost');
    }
    final origin = base.replaceFirst(RegExp(r'/api/v1/?$'), '');
    return raw.startsWith('/') ? '$origin$raw' : '$origin/$raw';
  }

  /// Foto cadangan lokal sesuai corak bulu bila kucing belum memiliki foto server.
  String get resolvedAsset {
    if (photoAsset != null && photoAsset!.trim().isNotEmpty) {
      return photoAsset!;
    }
    final hay = '${colorPattern ?? ''} $name'.toLowerCase();
    if (hay.contains('calico') || hay.contains('mochi') || hay.contains('miko')) {
      return 'assets/images/figma/mochi.png';
    }
    if (hay.contains('tuxedo') || hay.contains('hitam') || hay.contains('kuro')) {
      return 'assets/images/cat_hitam_happy.png';
    }
    if (hay.contains('putih') || hay.contains('luna')) {
      return 'assets/images/cat_putih_happy.png';
    }
    if (hay.contains('simba') || hay.contains('ginger')) {
      return 'assets/images/cat_photo_oyen.png';
    }
    return 'assets/images/figma/oyen.png';
  }

  String get genderLabel => switch (gender) {
    'MALE' => 'Jantan',
    'FEMALE' => 'Betina',
    _ => 'Belum diketahui',
  };

  String get ageGroupLabel => switch (ageGroup) {
    'KITTEN' => 'Anak kucing',
    'SENIOR' => 'Senior',
    'ADULT' => 'Dewasa',
    _ => 'Dewasa',
  };

  String get healthLabel => switch (healthStatus) {
    'HEALTHY' => 'Sehat',
    'SICK' => 'Perlu perhatian',
    'INJURED' => 'Terluka',
    'UNDER_CARE' => 'Dalam perawatan',
    _ => 'Sehat',
  };

  bool get isHealthy => healthStatus == 'HEALTHY';

  String? get adoptionLabel => switch (adoptionStatus) {
    'READY' => 'Siap diadopsi',
    'ADOPTED' => 'Sudah diadopsi',
    _ => null,
  };
}

class FeedingSpotModel {
  final String id;
  final String name;
  final String code;
  final String qrToken;
  final String locationName;
  final int? locationNumber;
  final String? description;
  final String? territoryId;
  final double latitude;
  final double longitude;
  final String status;
  final String? statusReason;
  final String bowlCondition;
  final DateTime? lastFedAt;
  final int activitiesCount;
  final int? verifiedCount14Days;
  final double? needScore;
  final String? imageUrl;
  final String imageAsset;
  final DateTime? aggregateUpdatedAt;
  final bool isStale;
  final bool hasPendingReview;
  final List<SpotCatInfo> cats;

  /// Client-side only distance in meters (computed locally on device via Geolocator, never sent to server).
  final double? distanceMeters;

  const FeedingSpotModel({
    required this.id,
    required this.name,
    required this.code,
    required this.qrToken,
    required this.locationName,
    this.locationNumber,
    this.description,
    this.territoryId,
    required this.latitude,
    required this.longitude,
    required this.status,
    this.statusReason,
    required this.bowlCondition,
    this.lastFedAt,
    this.activitiesCount = 0,
    this.verifiedCount14Days,
    this.needScore,
    this.imageUrl,
    this.imageAsset = 'assets/images/figma/feeding-shelter.png',
    this.aggregateUpdatedAt,
    this.isStale = false,
    this.hasPendingReview = false,
    this.cats = const [],
    this.distanceMeters,
  });

  factory FeedingSpotModel.fromJson(Map<String, dynamic> json) {
    final aggregate = json['aggregate'] is Map<String, dynamic>
        ? json['aggregate'] as Map<String, dynamic>
        : null;

    final rawLastFed = json['last_fed_at']?.toString() ??
        aggregate?['last_fed_at']?.toString();

    final rawVerified14d = json['verified_count_14_days'] ??
        aggregate?['total_feedings'] ??
        aggregate?['verified_count'];

    final pendingCount = (aggregate?['pending_count'] as num?)?.toInt() ?? 0;
    final hasPending = json['has_pending_review'] == true || pendingCount > 0;

    final parsedLat = (json['latitude'] != null)
        ? double.tryParse(json['latitude'].toString()) ?? 0.0
        : 0.0;
    final parsedLng = (json['longitude'] != null)
        ? double.tryParse(json['longitude'].toString()) ?? 0.0
        : 0.0;
    final parsedCode = (json['code'] ?? '').toString();

    final resolvedCampusLoc = TelkomCampusLocation.resolve(
      parsedLat,
      parsedLng,
      code: parsedCode,
    );

    final rawLocationName = json['location_name']?.toString().trim();
    final locationName = (rawLocationName != null && rawLocationName.isNotEmpty)
        ? rawLocationName
        : resolvedCampusLoc.name;

    final rawComputedAt = json['aggregate_updated_at']?.toString() ??
        aggregate?['computed_at']?.toString() ??
        '';

    final rawCats = (json['cats'] as List?) ?? const [];
    final parsedCats = rawCats
        .whereType<Map<String, dynamic>>()
        .map(SpotCatInfo.fromJson)
        .toList();

    final rawImageUrl = json['image_url']?.toString().trim() ?? '';
    final rawPhotoUrl = json['photo_url']?.toString().trim() ?? '';
    final rawImage = rawImageUrl.isNotEmpty ? rawImageUrl : rawPhotoUrl;

    return FeedingSpotModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      code: parsedCode,
      qrToken: (json['qr_token'] ?? 'MTP1.S.$parsedCode').toString(),
      locationName: locationName,
      locationNumber: (json['location_number'] as num?)?.toInt() ??
          resolvedCampusLoc.number,
      description: json['description']?.toString(),
      territoryId: json['territory_id']?.toString(),
      latitude: parsedLat,
      longitude: parsedLng,
      status: (json['status'] ?? 'ACTIVE').toString().toLowerCase(),
      statusReason: json['status_reason']?.toString(),
      bowlCondition: (json['bowl_condition'] ?? 'unknown').toString(),
      lastFedAt: rawLastFed != null ? DateTime.tryParse(rawLastFed) : null,
      activitiesCount: (json['activities_count'] as num?)?.toInt() ??
          (rawVerified14d as num?)?.toInt() ??
          0,
      verifiedCount14Days: (rawVerified14d as num?)?.toInt(),
      needScore: (aggregate?['need_score'] as num?)?.toDouble(),
      imageUrl: rawImage.isNotEmpty
          ? SpotCatInfo.resolveMediaUrl(rawImage)
          : null,
      aggregateUpdatedAt: DateTime.tryParse(rawComputedAt),
      isStale: json['is_stale'] == true || aggregate?['is_stale'] == true,
      hasPendingReview: hasPending,
      cats: parsedCats,
    );
  }

  FeedingSpotModel copyWith({
    double? distanceMeters,
    DateTime? lastFedAt,
    int? verifiedCount14Days,
    String? status,
    String? statusReason,
    bool? isStale,
    bool? hasPendingReview,
    List<SpotCatInfo>? cats,
  }) {
    return FeedingSpotModel(
      id: id,
      name: name,
      code: code,
      qrToken: qrToken,
      locationName: locationName,
      locationNumber: locationNumber,
      description: description,
      territoryId: territoryId,
      latitude: latitude,
      longitude: longitude,
      status: status ?? this.status,
      statusReason: statusReason ?? this.statusReason,
      bowlCondition: bowlCondition,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      activitiesCount: activitiesCount,
      verifiedCount14Days: verifiedCount14Days ?? this.verifiedCount14Days,
      needScore: needScore,
      imageUrl: imageUrl,
      imageAsset: imageAsset,
      aggregateUpdatedAt: aggregateUpdatedAt,
      isStale: isStale ?? this.isStale,
      hasPendingReview: hasPendingReview ?? this.hasPendingReview,
      cats: cats ?? this.cats,
      distanceMeters: distanceMeters ?? this.distanceMeters,
    );
  }

  bool get isActive => status.toLowerCase() == 'active';

  /// Status warna berbasis jeda waktu sejak feeding terverifikasi terakhir:
  /// <= 3 jam (hijau), > 3..6 jam (kuning), > 6 jam atau belum pernah (merah).
  bool get isFresh {
    if (lastFedAt == null) return false;
    return DateTime.now().difference(lastFedAt!).inSeconds <= 3 * 3600;
  }

  bool get isMediumActivity {
    if (lastFedAt == null) return false;
    final sec = DateTime.now().difference(lastFedAt!).inSeconds;
    return sec > 3 * 3600 && sec <= 6 * 3600;
  }

  bool get hasLowActivity {
    if (lastFedAt == null) return true;
    return DateTime.now().difference(lastFedAt!).inSeconds > 6 * 3600;
  }

  String get activityLabel {
    if (isFresh) return 'Baru dikasih makan';
    if (isMediumActivity) return 'Tersedia, mungkin sedikit';
    return 'Makanan kosong';
  }

  /// Ringkasan waktu singkat untuk tampilan kartu spot yang bersih.
  String get lastFedShort {
    if (lastFedAt == null) return 'Belum diisi';
    final diff = DateTime.now().difference(lastFedAt!);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  /// AFS-02 & MEOW-25 requirement: Fallback "Belum ada catatan"
  String get lastFedSentence {
    if (lastFedAt == null) {
      return 'Belum ada catatan';
    }
    final diff = DateTime.now().difference(lastFedAt!);
    if (diff.inMinutes < 1) {
      return 'Terakhir diberi makan baru saja';
    }
    if (diff.inMinutes < 60) {
      return 'Terakhir diberi makan ${diff.inMinutes} menit lalu';
    }
    if (diff.inHours < 24) {
      return 'Terakhir diberi makan ${diff.inHours} jam lalu';
    }
    return 'Terakhir diberi makan ${diff.inDays} hari lalu';
  }

  String? get distanceLabel {
    if (distanceMeters == null) return null;
    if (distanceMeters! < 1000) {
      return '${distanceMeters!.round()} m';
    }
    return '${(distanceMeters! / 1000).toStringAsFixed(1)} km';
  }
}

/// Representasi satu titik heatmap aktivitas pemberian makan harian 24 jam
/// (diperbarui setiap 00:00 WIB) sesuai kontrak Backend `GET /api/v1/feeding/heatmap` (MEOW-26).
class FeedingHeatmapPoint {
  final String spotId;
  final String code;
  final String name;
  final double latitude;
  final double longitude;
  final String? territoryId;
  final int windowDays;
  final int windowHours;
  final int totalFeedings;
  final int verifiedCount;
  final int pendingCount;
  final double needScore;
  final DateTime? lastFedAt;
  final String? heatmapLevel;
  final double? hoursSinceLastFed;

  const FeedingHeatmapPoint({
    required this.spotId,
    required this.code,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.territoryId,
    this.windowDays = 1,
    this.windowHours = 24,
    this.totalFeedings = 0,
    this.verifiedCount = 0,
    this.pendingCount = 0,
    this.needScore = 100,
    this.lastFedAt,
    this.heatmapLevel,
    this.hoursSinceLastFed,
  });

  factory FeedingHeatmapPoint.fromJson(Map<String, dynamic> json) {
    final rawLastFed = json['last_fed_at']?.toString();
    final rawHours = json['hours_since_last_fed'];
    return FeedingHeatmapPoint(
      spotId: (json['spot_id'] ?? json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      latitude: double.tryParse((json['latitude'] ?? '0').toString()) ?? 0.0,
      longitude: double.tryParse((json['longitude'] ?? '0').toString()) ?? 0.0,
      territoryId: json['territory_id']?.toString(),
      windowDays: (json['window_days'] as num?)?.toInt() ?? 1,
      windowHours: (json['window_hours'] as num?)?.toInt() ?? 24,
      totalFeedings: (json['total_feedings'] as num?)?.toInt() ?? 0,
      verifiedCount: (json['verified_count'] as num?)?.toInt() ?? 0,
      pendingCount: (json['pending_count'] as num?)?.toInt() ?? 0,
      needScore: (json['need_score'] as num?)?.toDouble() ?? 100.0,
      lastFedAt: rawLastFed != null ? DateTime.tryParse(rawLastFed) : null,
      heatmapLevel: json['heatmap_level']?.toString(),
      hoursSinceLastFed: rawHours is num ? rawHours.toDouble() : null,
    );
  }

  factory FeedingHeatmapPoint.fromSpot(
    FeedingSpotModel spot, {
    int windowDays = 1,
    int windowHours = 24,
  }) {
    final verified = spot.verifiedCount14Days ?? spot.activitiesCount;
    final target = windowDays <= 1 ? 3 : windowDays;
    final coverage = target <= 0
        ? 0.0
        : (verified / target).clamp(0.0, 1.0);
    final computedNeed = spot.needScore ?? ((1.0 - coverage) * 100.0);
    return FeedingHeatmapPoint(
      spotId: spot.id,
      code: spot.code,
      name: spot.name,
      latitude: spot.latitude,
      longitude: spot.longitude,
      territoryId: spot.territoryId,
      windowDays: windowDays,
      windowHours: windowHours,
      totalFeedings: verified,
      verifiedCount: verified,
      pendingCount: spot.hasPendingReview ? 1 : 0,
      needScore: computedNeed,
      lastFedAt: spot.lastFedAt,
    );
  }

  /// Cakupan aktivitas tercatat harian (target default 3 aktivitas/24 jam, atau sesuai windowDays).
  double get coverage {
    final target = windowDays <= 1 ? 3 : windowDays;
    return target <= 0 ? 0.0 : (verifiedCount / target).clamp(0.0, 1.0);
  }

  /// Selisih jam sejak feeding terverifikasi terakhir.
  double? get elapsedHours {
    if (lastFedAt != null) {
      final seconds = DateTime.now().difference(lastFedAt!).inSeconds;
      return seconds < 0 ? 0.0 : seconds / 3600.0;
    }
    return hoursSinceLastFed;
  }

  /// Hijau: baru diberi makan (<= 3 jam).
  bool get isFresh {
    final h = elapsedHours;
    if (h != null) return h <= 3.0;
    return heatmapLevel?.toUpperCase() == 'GREEN';
  }

  /// Kuning: lewat 3 jam hingga 6 jam sejak feeding terakhir.
  bool get isMediumActivity {
    final h = elapsedHours;
    if (h != null) return h > 3.0 && h <= 6.0;
    return heatmapLevel?.toUpperCase() == 'YELLOW';
  }

  /// Merah: lewat 6 jam sejak feeding terakhir atau belum pernah diberi makan.
  bool get isLowActivity => !isFresh && !isMediumActivity;

  String get activityBucketLabel {
    if (isLowActivity) return 'Butuh pakan (>6 jam)';
    if (isMediumActivity) return 'Perlu dicek (>3 jam)';
    return 'Baru diisi (≤3 jam)';
  }
}
