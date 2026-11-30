class CatModel {
  final String id;
  final String name;
  final String? uniqueCode;
  final String qrCodeToken;
  final String gender;
  final String breed;
  final String? primaryColor;
  final String? pattern;
  final bool sterilizationStatus;
  final String healthStatus;
  final String adoptionStatus;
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
    this.sterilizationStatus = false,
    this.healthStatus = 'HEALTHY',
    this.adoptionStatus = 'UNREVIEWED',
    this.description,
    this.primaryPhotoUrl,
    this.lastSeenLat,
    this.lastSeenLng,
    this.lastSeenLocationName,
  });

  factory CatModel.fromJson(Map<String, dynamic> json) {
    return CatModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Tanpa Nama',
      uniqueCode: json['unique_code']?.toString(),
      qrCodeToken: json['qr_code_token']?.toString() ?? '',
      gender: json['gender']?.toString() ?? 'UNKNOWN',
      breed: json['breed']?.toString() ?? json['color_pattern']?.toString() ?? 'Domestik',
      primaryColor: json['primary_color']?.toString() ?? json['fur_color']?.toString(),
      pattern: json['pattern']?.toString() ?? json['fur_pattern']?.toString() ?? json['color_pattern']?.toString(),
      sterilizationStatus:
          json['sterilization_status'] == true || json['is_sterilized'] == true,
      healthStatus: json['health_status']?.toString() ?? 'HEALTHY',
      adoptionStatus: json['adoption_status']?.toString() ?? 'UNREVIEWED',
      description: json['description']?.toString(),
      primaryPhotoUrl: json['primary_photo_url']?.toString(),
      lastSeenLat: json['last_seen_lat'] != null
          ? double.tryParse(json['last_seen_lat'].toString())
          : null,
      lastSeenLng: json['last_seen_lng'] != null
          ? double.tryParse(json['last_seen_lng'].toString())
          : null,
      lastSeenLocationName: json['last_seen_location_name']?.toString(),
    );
  }
}
