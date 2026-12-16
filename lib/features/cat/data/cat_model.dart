import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';

class CatModel {
  final String id;
  final String name;
  final String? uniqueCode;
  final String qrCodeToken;
  final String gender;
  final String breed;
  final String? primaryColor;
  final String? pattern;
  final String ageGroup;
  final bool sterilizationStatus;
  final bool isVaccinated;
  final String healthStatus;
  final String adoptionStatus;
  final String? temperament;
  final String? description;
  final String? primaryPhotoUrl;
  final double? lastSeenLat;
  final double? lastSeenLng;
  final String? lastSeenLocationName;

  CatModel({
    required this.id,
    required this.name,
    this.uniqueCode,
    this.qrCodeToken = '',
    required this.gender,
    required this.breed,
    this.primaryColor,
    this.pattern,
    this.ageGroup = 'ADULT',
    this.sterilizationStatus = false,
    this.isVaccinated = false,
    this.healthStatus = 'HEALTHY',
    this.adoptionStatus = 'UNREVIEWED',
    this.temperament,
    this.description,
    this.primaryPhotoUrl,
    this.lastSeenLat,
    this.lastSeenLng,
    this.lastSeenLocationName,
  });

  factory CatModel.fromJson(Map<String, dynamic> json) {
    final rawPhoto =
        (json['primary_photo_url'] ?? json['photo_url'])?.toString().trim();
    final territory = json['territory'] is Map
        ? Map<String, dynamic>.from(json['territory'] as Map)
        : null;
    final rawLocation =
        (json['last_seen_location_name'] ??
                json['zone_name'] ??
                json['territory_name'] ??
                territory?['name'])
            ?.toString()
            .trim();

    return CatModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Tanpa Nama',
      uniqueCode: (json['unique_code'] ?? json['code'])?.toString(),
      qrCodeToken: (json['qr_code_token'] ?? json['qr_token'])?.toString() ?? '',
      gender: (json['gender'] ?? 'UNKNOWN').toString().toUpperCase(),
      breed:
          json['breed']?.toString() ??
          json['color_pattern']?.toString() ??
          'Domestik',
      primaryColor:
          json['primary_color']?.toString() ?? json['fur_color']?.toString(),
      pattern:
          json['pattern']?.toString() ??
          json['fur_pattern']?.toString() ??
          json['color_pattern']?.toString(),
      ageGroup: (json['age_group'] ?? 'ADULT').toString().toUpperCase(),
      sterilizationStatus:
          json['sterilization_status'] == true || json['is_sterilized'] == true,
      isVaccinated: json['is_vaccinated'] == true,
      healthStatus: (json['health_status'] ?? 'HEALTHY').toString().toUpperCase(),
      adoptionStatus:
          (json['adoption_status'] ?? 'UNREVIEWED').toString().toUpperCase(),
      temperament: json['temperament']?.toString(),
      description: json['description']?.toString(),
      primaryPhotoUrl: (rawPhoto != null && rawPhoto.isNotEmpty)
          ? _resolveMediaUrl(rawPhoto)
          : null,
      lastSeenLat: json['last_seen_lat'] != null
          ? double.tryParse(json['last_seen_lat'].toString())
          : null,
      lastSeenLng: json['last_seen_lng'] != null
          ? double.tryParse(json['last_seen_lng'].toString())
          : null,
      lastSeenLocationName:
          (rawLocation != null && rawLocation.isNotEmpty) ? rawLocation : null,
    );
  }

  static String _resolveMediaUrl(String raw) {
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

  String get genderLabel => switch (gender.toUpperCase()) {
    'MALE' => 'Jantan',
    'FEMALE' => 'Betina',
    _ => 'Belum diketahui',
  };

  String get ageGroupLabel => switch (ageGroup.toUpperCase()) {
    'KITTEN' => 'Anak kucing',
    'SENIOR' => 'Senior',
    'ADULT' => 'Dewasa',
    _ => 'Dewasa',
  };

  String get healthLabel => switch (healthStatus.toUpperCase()) {
    'HEALTHY' => 'Sehat',
    'SICK' => 'Perlu perhatian',
    'INJURED' => 'Terluka',
    'UNDER_CARE' => 'Dalam perawatan',
    _ => 'Sehat',
  };

  bool get isHealthy => healthStatus.toUpperCase() == 'HEALTHY';

  String get adoptionLabel => switch (adoptionStatus.toUpperCase()) {
    'READY' => 'Siap diadopsi',
    'RESERVED' => 'Dalam proses adopsi',
    'ADOPTED' => 'Sudah diadopsi',
    'NOT_READY' => 'Belum siap adopsi',
    _ => 'Kucing kampus',
  };

  String get displayColorPattern {
    final parts = <String>[
      if (primaryColor != null && primaryColor!.trim().isNotEmpty)
        primaryColor!.trim(),
      if (pattern != null &&
          pattern!.trim().isNotEmpty &&
          pattern!.trim().toLowerCase() != primaryColor?.trim().toLowerCase())
        pattern!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(' · ');
    return breed.trim().isNotEmpty ? breed.trim() : 'Domestik';
  }

  String get resolvedFallbackAsset {
    final hay = '${primaryColor ?? ''} ${pattern ?? ''} $name'.toLowerCase();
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
}
