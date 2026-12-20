import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/scanner/qr_parser.dart';
import '../data/demo_feeding_data.dart';
import '../data/feeding_session.dart';
import '../data/feeding_spot_model.dart';
import '../data/feeding_spot_service.dart';

class FeedingSpotProvider extends ChangeNotifier {
  FeedingSpotProvider({
    this.isDemo = AppConstants.demoMode,
    FeedingSpotService? service,
  }) : _service = service ?? FeedingSpotService() {
    if (isDemo) {
      _spots = demoFeedingSpots(DateTime.now());
      _heatmapPoints = spots.map(FeedingHeatmapPoint.fromSpot).toList();
      _history.addAll(demoFeedingHistory(_spots, DateTime.now()));
      _loaded = true;
      _sortSpotsClientSide();
    }
  }

  final bool isDemo;
  final FeedingSpotService _service;
  List<FeedingSpotModel> _spots = [];
  List<FeedingHeatmapPoint> _heatmapPoints = [];
  final List<FeedingSubmission> _history = [];
  final Set<String> _favorites = {};
  FeedingSession? session;
  bool _isLoading = false;
  bool _isLoadingHistory = false;
  bool _isLoadingFavorites = false;
  bool _isLoadingHeatmap = false;
  bool _showHeatmap = false;
  bool _loaded = false;
  String? _errorMessage;
  String? _historyErrorMessage;

  List<FeedingSpotModel> get spots => List.unmodifiable(
    _spots.where((s) => s.status.toLowerCase() != 'inactive'),
  );
  List<FeedingHeatmapPoint> get heatmapPoints {
    final visibleIds = spots.map((s) => s.id).toSet();
    if (_heatmapPoints.isNotEmpty) {
      return List.unmodifiable(
        _heatmapPoints.where(
          (p) => visibleIds.isEmpty || visibleIds.contains(p.spotId),
        ),
      );
    }
    return List.unmodifiable(spots.map(FeedingHeatmapPoint.fromSpot));
  }
  List<FeedingSubmission> get history => List.unmodifiable(_history);
  bool get isLoading => _isLoading;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isLoadingHeatmap => _isLoadingHeatmap;
  bool get showHeatmap => _showHeatmap;
  String? get errorMessage => _errorMessage;
  String? get historyErrorMessage => _historyErrorMessage;
  int get pendingCount =>
      _history.where((s) => s.status == FeedingStatus.underReview).length;
  int get creditedPoints =>
      _history.fold(0, (sum, s) => sum + s.creditedPoints);

  bool isFavorite(String id) => _favorites.contains(id);

  void clearUserData() {
    if (isDemo) return;
    _history.clear();
    _favorites.clear();
    session = null;
    _historyErrorMessage = null;
    notifyListeners();
  }

  int? _statusCodeOf(Object e) => e is DioException
      ? (e.error is ApiException
            ? (e.error as ApiException).statusCode
            : e.response?.statusCode)
      : (e is ApiException ? e.statusCode : null);

  Future<void> fetchFavorites() async {
    if (isDemo || _isLoadingFavorites) return;
    _isLoadingFavorites = true;
    try {
      final ids = await _service.getFavoriteSpotIds();
      _favorites
        ..clear()
        ..addAll(ids);
      notifyListeners();
    } catch (e) {
      if (_statusCodeOf(e) == 401 && _favorites.isNotEmpty) {
        _favorites.clear();
        notifyListeners();
      }
    } finally {
      _isLoadingFavorites = false;
    }
  }

  /// Mengubah status favorit dengan update optimistik dan rollback bila API gagal.
  Future<String?> toggleFavorite(String id) async {
    final added = _favorites.add(id);
    if (!added) _favorites.remove(id);
    notifyListeners();
    if (isDemo) return null;

    try {
      if (added) {
        await _service.addFavoriteSpot(id);
      } else {
        await _service.removeFavoriteSpot(id);
      }
      return null;
    } catch (e) {
      if (added) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
      notifyListeners();
      if (_statusCodeOf(e) == 401) {
        return 'Silakan login terlebih dahulu untuk menyimpan favorit.';
      }
      return _extractErrorMessage(e);
    }
  }

  void toggleHeatmap([bool? value]) {
    _showHeatmap = value ?? !_showHeatmap;
    notifyListeners();
    if (_showHeatmap && _heatmapPoints.isEmpty) {
      fetchHeatmap();
    }
  }

  Future<void> fetchHeatmap({int days = 1}) async {
    if (_isLoadingHeatmap) return;
    _isLoadingHeatmap = true;
    notifyListeners();
    try {
      final remote = await _service.getHeatmap(days: days);
      if (remote.isNotEmpty) {
        _heatmapPoints = remote;
      } else {
        _heatmapPoints = spots
            .map((s) => FeedingHeatmapPoint.fromSpot(s, windowDays: days))
            .toList();
      }
    } catch (_) {
      _heatmapPoints = spots
          .map((s) => FeedingHeatmapPoint.fromSpot(s, windowDays: days))
          .toList();
    } finally {
      _isLoadingHeatmap = false;
      notifyListeners();
    }
  }

  FeedingSpotModel? spotById(String id) {
    for (final spot in spots) {
      if (spot.id == id || spot.code == id) return spot;
    }
    return null;
  }

  /// Muat ulang detail satu spot (termasuk daftar multi-kucing terbaru dari admin).
  Future<FeedingSpotModel?> fetchSpotDetail(String spotId) async {
    if (isDemo && spotById(spotId) != null) {
      return spotById(spotId);
    }
    try {
      final fresh = await _service.getSpotDetail(spotId);
      final idx = _spots.indexWhere(
        (s) => s.id == fresh.id || s.code == fresh.code,
      );
      if (idx >= 0) {
        _spots[idx] = fresh.copyWith(distanceMeters: _spots[idx].distanceMeters);
      } else {
        _spots = [..._spots, fresh];
      }
      notifyListeners();
      return fresh;
    } catch (_) {
      return spotById(spotId);
    }
  }

  FeedingSubmission? submissionById(String id) {
    for (final item in history) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> fetchSpots({bool refresh = false}) async {
    if (_isLoading || (_loaded && !refresh)) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (!isDemo) {
        _spots = await _service.getSpots();
        await Future.wait([
          fetchMyActivities(silentAuthError: true),
          fetchFavorites(),
        ]);
      } else {
        // Coba sinkronisasi data spot aktual dari backend bila server aktif,
        // dengan fallback otomatis ke data contoh apabila berjalan secara offline.
        try {
          final remoteSpots = await _service.getSpots();
          if (remoteSpots.isNotEmpty) {
            _spots = remoteSpots;
          }
        } catch (_) {
          if (_spots.isEmpty) {
            _spots = demoFeedingSpots(DateTime.now());
          }
        }
      }
      await _sortSpotsClientSide();
      await fetchHeatmap();
      _loaded = true;
    } catch (e) {
      _errorMessage = _extractErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchMyActivities({bool silentAuthError = false}) async {
    if (isDemo || _isLoadingHistory) return;
    _isLoadingHistory = true;
    _historyErrorMessage = null;
    notifyListeners();
    try {
      final spotsMap = {for (final s in _spots) s.id: s};
      final items = await _service.getMyActivities(spotsMap);
      final localEvidenceById = {
        for (final existing in _history)
          if (existing.evidence.isNotEmpty) existing.id: existing.evidence,
      };
      final merged = items.map((item) {
        final localEvidence = localEvidenceById[item.id];
        if (localEvidence == null || item.evidence.isNotEmpty) return item;
        return FeedingSubmission(
          id: item.id,
          feedingRecordRef: item.feedingRecordRef,
          spot: item.spot,
          createdAt: item.createdAt,
          status: item.status,
          rewardStatus: item.rewardStatus,
          rewardCapped: item.rewardCapped,
          foodType: item.foodType,
          quantity: item.quantity,
          evidence: localEvidence,
          evidenceUrls: item.evidenceUrls,
          notes: item.notes,
          catId: item.catId,
          potentialPoints: item.potentialPoints,
          creditedPoints: item.creditedPoints,
          reason: item.reason,
          appealStatus: item.appealStatus,
          appealReason: item.appealReason,
        );
      }).toList();
      _history
        ..clear()
        ..addAll(merged);
    } catch (e) {
      final statusCode = _statusCodeOf(e);
      if (statusCode == 401 && _history.isNotEmpty) {
        _history.clear();
      }
      if (!(silentAuthError && statusCode == 401)) {
        _historyErrorMessage = _extractErrorMessage(e);
      }
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  /// Mengurutkan spot terdekat di sisi klien (HP) tanpa mengirim atau menyimpan
  /// koordinat GPS pengguna ke server (sesuai Aturan Keras #8 & AFS-02).
  /// Jika izin lokasi tidak diberikan, otomatis fallback ke urutan alfabetis.
  Future<void> _sortSpotsClientSide() async {
    if (_spots.isEmpty) return;
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _sortAlphabetically();
        return;
      }

      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        _sortAlphabetically();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 4),
        ),
      );

      _spots = _spots.map((spot) {
        final distance = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          spot.latitude,
          spot.longitude,
        );
        return spot.copyWith(distanceMeters: distance);
      }).toList()
        ..sort(
          (a, b) => (a.distanceMeters ?? double.infinity).compareTo(
            b.distanceMeters ?? double.infinity,
          ),
        );
      notifyListeners();
    } catch (_) {
      _sortAlphabetically();
    }
  }

  void _sortAlphabetically() {
    _spots = [..._spots]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
  }

  void clearSession() {
    if (session == null) return;
    session = null;
    notifyListeners();
  }

  Future<FeedingSession> openSession(
    String rawToken, {
    String? expectedSpotId,
    String? catId,
  }) async {
    final token = rawToken.trim();
    if (token.isEmpty) throw StateError('Masukkan token QR spot yang valid.');
    await fetchSpots();

    if (!isDemo) {
      try {
        final data = await _service.openSession(qrToken: token);
        final spotJson = data['spot'] as Map<String, dynamic>?;
        final activityId =
            (data['id'] ?? data['activity_id'])?.toString() ?? '';
        final spotId =
            (data['spot_id'] ?? spotJson?['id'])?.toString() ?? '';
        if (expectedSpotId != null &&
            expectedSpotId.isNotEmpty &&
            spotId != expectedSpotId &&
            spotJson?['code']?.toString() != expectedSpotId) {
          throw StateError(
            'QR ini milik spot lain. Pindai QR di spot yang dipilih.',
          );
        }

        await _service.confirmIntent(activityId);

        final matchedSpot = spotJson != null
            ? FeedingSpotModel.fromJson(spotJson)
            : (spotById(spotId) ?? await _service.getSpotDetail(spotId));

        final now = DateTime.now();
        final startedAt = data['scanned_at'] != null
            ? DateTime.tryParse(data['scanned_at'].toString()) ?? now
            : now;

        final intentDeadlineAt = data['intent_deadline_at'] != null
            ? DateTime.tryParse(data['intent_deadline_at'].toString())
            : startedAt.add(const Duration(minutes: 15));
        final finalizeDeadlineAt = data['finalize_deadline_at'] != null
            ? DateTime.tryParse(data['finalize_deadline_at'].toString())
            : null;

        session = FeedingSession(
          id: activityId,
          feedingRecordRef: data['feeding_record_ref']?.toString(),
          spot: matchedSpot,
          startedAt: startedAt,
          expiresAt: finalizeDeadlineAt ?? intentDeadlineAt ?? now.add(const Duration(minutes: 15)),
          intentDeadlineAt: intentDeadlineAt,
          finalizeDeadlineAt: finalizeDeadlineAt,
        );
        if (catId != null && catId.trim().isNotEmpty) {
          session!.catId = catId.trim();
        }
        notifyListeners();
        return session!;
      } catch (e) {
        throw StateError(_extractErrorMessage(e));
      }
    }

    final parsed = parseQr(token);
    if (parsed.kind == QrKind.cat || token.toUpperCase().startsWith('CAT')) {
      throw StateError(
        'QR_WRONG_TYPE: Kode QR yang dipindai adalah QR kalung kucing, bukan QR feeding spot. Pindai QR spot resmi (MTP1.S.*).',
      );
    }
    if (token.startsWith('MTP1.') && parsed.kind == QrKind.unknown) {
      throw StateError(
        'QR_INVALID: Format QR tidak dikenali. Gunakan QR resmi titik pakan (MTP1.S.*) atau kode manual spot.',
      );
    }

    FeedingSpotModel? match;
    for (final spot in spots) {
      if (spot.qrToken == token ||
          spot.qrToken == 'MTP1.S.${parsed.value}' ||
          'SPOT:${spot.code}' == token.toUpperCase() ||
          'MTP1.S.${spot.code}' == token.toUpperCase() ||
          spot.code.toUpperCase() == token.toUpperCase() ||
          spot.code.toUpperCase() == parsed.value.toUpperCase()) {
        match = spot;
      }
    }
    if (match == null) {
      // Apabila pengguna memindai QR asli hasil generate admin (MTP1.S.<token acak>)
      // saat masih dalam mode pratinjau namun server lokal aktif & pengguna sudah login,
      // coba resolusi melalui /api/v1/scan/resolve.
      try {
        final resolved = await _service.resolveScan(token);
        final resolvedType = resolved['type']?.toString();
        final resolvedId = resolved['id']?.toString() ?? '';
        if (resolvedType == 'cat') {
          throw StateError(
            'QR_WRONG_TYPE: Kode QR yang dipindai adalah QR kalung kucing, bukan QR feeding spot. Pindai QR spot resmi (MTP1.S.*).',
          );
        }
        if (resolvedType == 'spot' && resolvedId.isNotEmpty) {
          match = spotById(resolvedId) ?? await fetchSpotDetail(resolvedId);
        }
      } catch (e) {
        final msg = _extractErrorMessage(e);
        if (msg.contains('QR_REVOKED') || msg.contains('QR_WRONG_TYPE')) {
          throw StateError(msg);
        }
      }
    }
    if (match == null) {
      throw StateError(
        'QR_INVALID: Kode QR atau kode manual spot tidak terdaftar. Gunakan QR resmi di lokasi atau periksa kembali kode manual spot.',
      );
    }
    if (expectedSpotId != null &&
        expectedSpotId.isNotEmpty &&
        match.id != expectedSpotId &&
        match.code != expectedSpotId) {
      throw StateError(
        'QR ini milik spot lain. Pindai QR di spot yang dipilih.',
      );
    }
    if (!match.isActive) {
      throw StateError(
        'Spot ini sedang tidak tersedia. Pilih spot aktif lainnya.',
      );
    }
    final now = DateTime.now();
    session = FeedingSession(
      id: '01JAFS${now.microsecondsSinceEpoch.toString().padLeft(20, '0')}',
      feedingRecordRef: 'FD-${now.millisecondsSinceEpoch}',
      spot: match,
      startedAt: now,
      expiresAt: now.add(const Duration(minutes: 15)),
    );
    if (catId != null && catId.trim().isNotEmpty) {
      session!.catId = catId.trim();
    }
    notifyListeners();
    return session!;
  }

  Future<void> addExampleEvidence({int? replaceIndex}) async {
    if (!isDemo) {
      throw StateError('Foto contoh hanya tersedia dalam mode pratinjau.');
    }
    final data = await rootBundle.load('assets/images/figma/feeding-proof.png');
    addEvidence(
      FeedingEvidence(
        bytes: data.buffer.asUint8List(),
        capturedAt: DateTime.now(),
        isExample: true,
      ),
      replaceIndex: replaceIndex,
    );
  }

  void addEvidence(FeedingEvidence photo, {int? replaceIndex}) {
    final current = session;
    if (current == null || current.isExpired) {
      throw StateError('Sesi berakhir. Pindai ulang QR spot.');
    }
    if (photo.bytes.isEmpty || photo.bytes.length > 5 * 1024 * 1024) {
      throw StateError('Foto tidak valid atau lebih besar dari 5 MB.');
    }
    if (replaceIndex != null &&
        replaceIndex >= 0 &&
        replaceIndex < current.evidence.length) {
      current.evidence[replaceIndex] = photo;
    } else {
      if (current.evidence.length >= 3) {
        throw StateError('Maksimal tiga foto per pengajuan.');
      }
      current.evidence.add(photo);
    }
    notifyListeners();
  }

  void removeEvidence(int index) {
    session?.evidence.removeAt(index);
    notifyListeners();
  }

  Future<FeedingSubmission> submitSession() async {
    final current = session;
    if (current == null) throw StateError('Pindai QR spot terlebih dahulu.');
    for (final item in _history) {
      if (item.id == current.id) return item;
    }
    if (!current.canSubmit) {
      throw StateError(
        'Sesi harus aktif dan minimal satu foto wajib tersedia.',
      );
    }

    if (!isDemo) {
      try {
        final mediaIds = <String>[];
        for (var i = 0; i < current.evidence.length; i++) {
          final evidence = current.evidence[i];
          final mediaId =
              evidence.mediaId ??
              await _service.uploadEvidence(
                evidence.bytes,
                filename: 'feeding-${current.id}-${i + 1}.jpg',
              );
          mediaIds.add(mediaId);
        }

        final data = await _service.finalizeSession(
          activityId: current.id,
          mediaIds: mediaIds,
          foodType: current.foodType,
          foodAmount: current.quantity,
          notes: current.notes.trim(),
          catId: current.catId,
          catCode: current.catCode,
        );

        final submission = FeedingSubmission.fromJson(
          data,
          fallbackSpot: current.spot,
          localEvidence: List.unmodifiable(current.evidence),
        );
        _history.insert(0, submission);
        notifyListeners();
        return submission;
      } catch (e) {
        throw StateError(_extractErrorMessage(e));
      }
    }

    final now = DateTime.now();
    final item = FeedingSubmission(
      id: current.id,
      feedingRecordRef: current.feedingRecordRef,
      spot: current.spot,
      createdAt: now,
      status: FeedingStatus.underReview,
      rewardStatus: 'PENDING',
      foodType: current.foodType,
      quantity: current.quantity,
      evidence: List.unmodifiable(current.evidence),
      notes: current.notes.trim(),
      catId: current.catId,
      potentialPoints: 10,
    );
    _history.insert(0, item);
    notifyListeners();
    return item;
  }

  /// Ajukan banding atas aktivitas pemberian pakan yang ditolak (AFS-12).
  Future<FeedingSubmission> appealSubmission(
    String activityId,
    String reason,
  ) async {
    final trimmed = reason.trim();
    if (trimmed.length < 10) {
      throw StateError('Alasan banding minimal 10 karakter.');
    }

    final idx = _history.indexWhere((s) => s.id == activityId);
    if (idx < 0) {
      throw StateError('Aktivitas tidak ditemukan.');
    }

    if (!isDemo) {
      try {
        await _service.appealActivity(activityId: activityId, reason: trimmed);
      } catch (e) {
        throw StateError(_extractErrorMessage(e));
      }
    }

    final old = _history[idx];
    final updated = FeedingSubmission(
      id: old.id,
      feedingRecordRef: old.feedingRecordRef,
      spot: old.spot,
      createdAt: old.createdAt,
      status: FeedingStatus.underReview,
      rewardStatus: 'PENDING',
      rewardCapped: old.rewardCapped,
      foodType: old.foodType,
      quantity: old.quantity,
      evidence: old.evidence,
      evidenceUrls: old.evidenceUrls,
      notes: old.notes,
      catId: old.catId,
      potentialPoints: old.potentialPoints,
      creditedPoints: old.creditedPoints,
      reason: old.reason,
      appealStatus: 'PENDING',
      appealReason: trimmed,
    );
    _history[idx] = updated;
    notifyListeners();
    return updated;
  }

  @visibleForTesting
  String extractErrorMessageForTest(Object error) => _extractErrorMessage(error);

  String _extractErrorMessage(Object error) {
    ApiException? apiError;
    if (error is ApiException) {
      apiError = error;
    } else if (error is DioException) {
      if (error.error is ApiException) {
        apiError = error.error as ApiException;
      } else if (error.response?.data is Map<String, dynamic>) {
        apiError = ApiException.fromJson(
          error.response!.data as Map<String, dynamic>,
          error.response?.statusCode,
        );
      } else if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'Tidak dapat terhubung ke server backend. Pastikan server Laravel aktif dan alamat API sesuai.';
      }
    }

    if (apiError != null) {
      if (apiError.statusCode == 401) {
        return 'Sesi login diperlukan. Silakan login terlebih dahulu untuk memindai QR dan mengirim bukti pakan.';
      }
      switch (apiError.code) {
        case 'SESSION_EXPIRED':
          return 'Sesi pemberian makan telah kedaluwarsa. Silakan pindai ulang QR di spot.';
        case 'QR_WRONG_TYPE':
          return 'QR_WRONG_TYPE: Kode QR yang dipindai adalah QR kalung kucing, bukan QR titik pakan. Pastikan Anda memindai kode QR resmi titik pakan (MTP1.S.*).';
        case 'QR_REVOKED':
          return 'QR_REVOKED: Kode QR spot ini sudah dicabut atau diganti oleh admin. Silakan pindai stiker QR terbaru di lokasi atau masukkan kode manual spot.';
        case 'QR_INVALID':
          return 'QR_INVALID: Kode QR atau kode manual spot tidak valid. Pastikan Anda memindai QR resmi Meowtopia atau periksa kode manual spot.';
        case 'SPOT_UNAVAILABLE':
        case 'SPOT_NOT_FOUND':
          return 'SPOT_UNAVAILABLE: Spot pakan ini sedang dalam perawatan atau sementara tidak tersedia.';
        case 'DAILY_CAP_REACHED':
          return 'Batas reward harian Anda telah tercapai. Anda tetap dapat memberi makan, namun poin tidak bertambah hari ini.';
        case 'IDEMPOTENCY_CONFLICT':
          return 'Permintaan sedang diproses atau sudah tercatat sebelumnya. Muat ulang halaman.';
        default:
          return apiError.message;
      }
    }
    final raw = error.toString();
    return raw.replaceFirst('Bad state: ', '').replaceFirst('Exception: ', '');
  }
}
