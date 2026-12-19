import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../cat/data/cat_model.dart';
import '../data/adoption_catalog_model.dart';
import '../data/adoption_catalog_repository.dart';
import '../data/adoption_enums.dart';
import '../data/adoption_model.dart';
import '../data/adoption_repository.dart';
import '../data/adoption_service.dart';
import '../data/mock_adoption_repository.dart';
import '../data/my_adoption_model.dart';
import '../data/my_adoption_repository.dart';

/// State Management Modul Adopsi Kucing (E-Nigma)
/// Mengikuti pola ChangeNotifier yang digunakan pada feeding_spot & modul lainnya.
class AdoptionProvider extends ChangeNotifier {
  final AdoptionService _service;

  // Data states
  List<CatModel> _readyCats = [];
  List<AdoptionApplicationModel> _myApplications = [];
  List<ActiveAdoptionModel> _myActiveAdoptions = [];
  List<AdoptionFollowupModel> _currentFollowups = [];
  AdoptionPickupLockModel? _currentPickupLock;

  // Katalog adopsi (EN-12): sumber data dan state terpisah dari data tiruan lain.
  late final AdoptionCatalogRepository _catalogRepository;
  List<AdoptionCatalogCat> _catalogCats = [];
  AdoptionCatalogFilter _catalogFilter = const AdoptionCatalogFilter();
  bool _isCatalogLoading = false;
  String? _catalogError;

  // Kucing Saya (EN-20) dan laporan kendala (EN-23).
  late final MyAdoptionRepository _myAdoptionRepository;
  List<MyAdoption> _myAdoptions = [];
  bool _isMyAdoptionsLoading = false;
  String? _myAdoptionsError;
  bool _isIssueSubmitting = false;
  String? _issueError;
  bool _isReturnSubmitting = false;
  String? _returnError;
  List<MyEligibility> _myEligibility = [];
  bool _isEligibilityLoading = false;
  String? _eligibilityError;

  // Loading & error states
  bool _isLoading = false;
  bool _isActionLoading = false;
  String? _errorMessage;
  String? _actionSuccessMessage;

  // User type simulasi (default: 'mahasiswa')
  String _userType = 'mahasiswa';
  String _userName = 'M. Helmi Afriza';
  String _userEmail = 'helmi.afriza@student.telkomuniversity.ac.id';

  AdoptionProvider({
    AdoptionService? service,
    AdoptionRepository? repository,
    AdoptionCatalogRepository? catalogRepository,
    MyAdoptionRepository? myAdoptionRepository,
  }) : _service = service ??
            AdoptionService(
              repository: repository ?? MockAdoptionRepository(),
            ) {
    _catalogRepository = catalogRepository ?? _defaultCatalogRepository();
    _myAdoptionRepository =
        myAdoptionRepository ?? _defaultMyAdoptionRepository();
    // Muat data awal secara otomatis
    fetchInitialData();
  }

  /// Mode demo memakai data tiruan; selain itu katalog diambil dari API.
  AdoptionCatalogRepository _defaultCatalogRepository() {
    final source = _service.repository;
    if (AppConstants.demoMode && source is MockAdoptionRepository) {
      return MockAdoptionCatalogRepository(source);
    }
    return ApiAdoptionCatalogRepository();
  }

  /// Sama seperti katalog: data tiruan di mode demo, selain itu dari API.
  MyAdoptionRepository _defaultMyAdoptionRepository() {
    final source = _service.repository;
    if (AppConstants.demoMode && source is MockAdoptionRepository) {
      return MockMyAdoptionRepository(source);
    }
    return ApiMyAdoptionRepository();
  }

  /// Adopsi ACTIVE milik pengguna untuk halaman Kucing Saya (ADP-08).
  List<MyAdoption> get myAdoptions => List.unmodifiable(_myAdoptions);
  bool get isMyAdoptionsLoading => _isMyAdoptionsLoading;
  String? get myAdoptionsError => _myAdoptionsError;
  bool get isIssueSubmitting => _isIssueSubmitting;
  String? get issueError => _issueError;
  bool get issuePhotoSupported => _myAdoptionRepository.supportsPhoto;
  bool get legacyPagesSupported => _myAdoptionRepository.supportsLegacyPages;

  /// Pengajuan kelayakan milik pengguna, terbaru lebih dulu (ADP-08).
  List<MyEligibility> get myEligibility => List.unmodifiable(_myEligibility);
  bool get isEligibilityLoading => _isEligibilityLoading;
  String? get eligibilityError => _eligibilityError;

  /// Memuat status kelayakan dari GET /adoption/applications/mine.
  /// Gagal memuat tidak dianggap "belum ada pengajuan".
  Future<void> fetchMyEligibility() async {
    _isEligibilityLoading = true;
    _eligibilityError = null;
    notifyListeners();

    try {
      _myEligibility = await _myAdoptionRepository.getMyEligibility();
    } catch (e) {
      _eligibilityError = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isEligibilityLoading = false;
      notifyListeners();
    }
  }

  /// Memuat Kucing Saya dari GET /adoption/mine (EN-20).
  Future<void> fetchMyAdoptions() async {
    _isMyAdoptionsLoading = true;
    _myAdoptionsError = null;
    notifyListeners();

    try {
      _myAdoptions = await _myAdoptionRepository.getMyAdoptions();
    } catch (e) {
      _myAdoptionsError = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isMyAdoptionsLoading = false;
      notifyListeners();
    }
  }

  /// Mengirim laporan kendala (EN-23, ADP-13). Mengembalikan null bila gagal;
  /// pesan ada di [issueError]. Adopsi tidak ditutup oleh laporan ini.
  Future<AdoptionIssueResult?> submitAdoptionIssue({
    required String adoptionId,
    required AdoptionIssueCategory category,
    required String description,
    required bool requestIncident,
    required String idempotencyKey,
    String? photo,
  }) async {
    if (_isIssueSubmitting) return null;
    _isIssueSubmitting = true;
    _issueError = null;
    notifyListeners();

    try {
      return await _myAdoptionRepository.reportIssue(
        adoptionId: adoptionId,
        category: category,
        description: description,
        requestIncident: requestIncident,
        idempotencyKey: idempotencyKey,
        photo: photo,
      );
    } catch (e) {
      _issueError = e.toString().replaceAll('Exception: ', '');
      return null;
    } finally {
      _isIssueSubmitting = false;
      notifyListeners();
    }
  }

  /// Kucing katalog setelah filter aplikasi diterapkan.
  List<AdoptionCatalogCat> get catalogCats =>
      List.unmodifiable(_catalogCats.where(_catalogFilter.matches));
  AdoptionCatalogFilter get catalogFilter => _catalogFilter;
  bool get isCatalogLoading => _isCatalogLoading;
  String? get catalogError => _catalogError;

  /// Mengganti filter katalog. Penyaringan dilakukan di aplikasi, tanpa memuat ulang.
  void setCatalogFilter(AdoptionCatalogFilter filter) {
    _catalogFilter = filter;
    notifyListeners();
  }

  /// Memuat katalog kucing READY dari server atau data tiruan (EN-12).
  Future<void> fetchCatalog() async {
    _isCatalogLoading = true;
    _catalogError = null;
    notifyListeners();

    try {
      _catalogCats = await _catalogRepository.getCatalog();
    } catch (e) {
      _catalogError = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isCatalogLoading = false;
      notifyListeners();
    }
  }

  // Getters
  List<CatModel> get readyCats => List.unmodifiable(_readyCats);
  List<AdoptionApplicationModel> get myApplications =>
      List.unmodifiable(_myApplications);
  List<ActiveAdoptionModel> get myActiveAdoptions =>
      List.unmodifiable(_myActiveAdoptions);
  List<AdoptionFollowupModel> get currentFollowups =>
      List.unmodifiable(_currentFollowups);
  AdoptionPickupLockModel? get currentPickupLock => _currentPickupLock;

  bool get isLoading => _isLoading;
  bool get isActionLoading => _isActionLoading;
  String? get errorMessage => _errorMessage;
  String? get actionSuccessMessage => _actionSuccessMessage;

  String get userType => _userType;
  String get userName => _userName;
  String get userEmail => _userEmail;
  bool get isStudent => _userType.toLowerCase() == 'mahasiswa';

  /// Pengembalian dibuka pengelola. Jalur API membaca meta dari server.
  bool get isReturnEnabled => _myAdoptionRepository.returnEnabled;

  /// Akhir masa tunggu adopsi ulang (ADP-12), null bila sudah lewat.
  DateTime? get rehomeCooldownUntil {
    final until = _myAdoptionRepository.rehomeCooldownUntil;
    return until != null && until.isAfter(DateTime.now()) ? until : null;
  }

  bool get isReturnSubmitting => _isReturnSubmitting;
  String? get returnError => _returnError;

  /// Ubah tipe user untuk demonstrasi/testing (mis. menguji pesan NOT_STUDENT pada dosen/staf)
  void setUserType(String type, {String? name, String? email}) {
    _userType = type;
    if (name != null) _userName = name;
    if (email != null) _userEmail = email;
    if (_service.repository is MockAdoptionRepository) {
      final mock = _service.repository as MockAdoptionRepository;
      mock.currentUserType = type;
      if (name != null) mock.currentUserName = name;
      if (email != null) mock.currentUserEmail = email;
    }
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();
  }

  /// Memuat seluruh data awal
  Future<void> fetchInitialData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _readyCats = await _service.getReadyCats();
      _myApplications = await _service.getMyApplications();
      _myActiveAdoptions = await _service.getMyActiveAdoptions();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Memuat daftar kucing siap adopsi (ADP-05)
  Future<void> fetchReadyCats() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _readyCats = await _service.getReadyCats();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Memuat daftar pengajuan kelayakan milik user (ADP-03..04)
  Future<void> fetchMyApplications() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _myApplications = await _service.getMyApplications();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Memuat daftar adopsi aktif (HANYA status ACTIVE) (ADP-08)
  Future<void> fetchMyActiveAdoptions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _myActiveAdoptions = await _service.getMyActiveAdoptions();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Simpan formulir sebagai DRAFT (ADP-02: bisa tanpa memilih kucing)
  Future<AdoptionApplicationModel?> saveDraft({
    int? applicationId,
    int? catId,
    String? catName,
    required String housingType,
    required bool financialReadiness,
    required bool familyPermission,
    String? longTermPlan,
    String? homePhotoPath,
    bool commitmentAccepted = false,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();

    try {
      final draft = await _service.saveDraft(
        applicationId: applicationId,
        catId: catId,
        catName: catName,
        applicantName: _userName,
        applicantEmail: _userEmail,
        applicantUserType: _userType,
        housingType: housingType,
        financialReadiness: financialReadiness,
        familyPermission: familyPermission,
        longTermPlan: longTermPlan,
        homePhotoPath: homePhotoPath,
        commitmentAccepted: commitmentAccepted,
      );

      _myApplications = await _service.getMyApplications();
      _isActionLoading = false;
      _actionSuccessMessage = 'Draf formulir berhasil disimpan.';
      notifyListeners();
      return draft;
    } catch (e) {
      _isActionLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  /// Mengirimkan formulir kelayakan adopsi untuk review admin (ADP-02..03)
  Future<AdoptionApplicationModel?> submitApplication({
    int? applicationId,
    int? catId,
    String? catName,
    required String housingType,
    required bool financialReadiness,
    required bool familyPermission,
    required String longTermPlan,
    required String homePhotoPath,
    required bool commitmentAccepted,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();

    try {
      final submitted = await _service.submitApplication(
        applicationId: applicationId,
        catId: catId,
        catName: catName,
        applicantName: _userName,
        applicantEmail: _userEmail,
        applicantUserType: _userType,
        housingType: housingType,
        financialReadiness: financialReadiness,
        familyPermission: familyPermission,
        longTermPlan: longTermPlan,
        homePhotoPath: homePhotoPath,
        commitmentAccepted: commitmentAccepted,
      );

      _myApplications = await _service.getMyApplications();
      _isActionLoading = false;
      _actionSuccessMessage =
          'Formulir berhasil dikirim! Menunggu pemeriksaan awal dan persetujuan admin.';
      notifyListeners();
      return submitted;
    } catch (e) {
      _isActionLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  /// Mengirim ulang pengajuan yang diminta revisi oleh admin (ADP-04)
  Future<AdoptionApplicationModel?> resubmitApplication({
    required int applicationId,
    required String housingType,
    required bool financialReadiness,
    required bool familyPermission,
    required String longTermPlan,
    required String homePhotoPath,
    required bool commitmentAccepted,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();

    try {
      final updated = await _service.resubmitApplication(
        applicationId: applicationId,
        housingType: housingType,
        financialReadiness: financialReadiness,
        familyPermission: familyPermission,
        longTermPlan: longTermPlan,
        homePhotoPath: homePhotoPath,
        commitmentAccepted: commitmentAccepted,
      );

      _myApplications = await _service.getMyApplications();
      _isActionLoading = false;
      _actionSuccessMessage =
          'Perbaikan formulir berhasil dikirim ulang ke admin.';
      notifyListeners();
      return updated;
    } catch (e) {
      _isActionLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  /// Memuat data penahanan kucing untuk pengambilan (48 jam) (ADP-06..07)
  Future<void> fetchPickupLock(int applicationId, int catId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentPickupLock = await _service.getPickupLock(applicationId, catId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Menyelesaikan proses pengambilan kucing (ADP-06..07)
  Future<ActiveAdoptionModel?> completePickup({
    required int applicationId,
    required int catId,
    required String scannedQrToken,
    required String collarPhotoPath,
    required bool confirmedResponsibility,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();

    try {
      final active = await _service.completePickup(
        applicationId: applicationId,
        catId: catId,
        scannedQrToken: scannedQrToken,
        collarPhotoPath: collarPhotoPath,
        confirmedResponsibility: confirmedResponsibility,
      );

      _readyCats = await _service.getReadyCats();
      _myApplications = await _service.getMyApplications();
      _myActiveAdoptions = await _service.getMyActiveAdoptions();
      _isActionLoading = false;
      _actionSuccessMessage =
          'Pengambilan berhasil diverifikasi! Kucing kini berstatus Adopsi Aktif.';
      notifyListeners();
      return active;
    } catch (e) {
      _isActionLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  /// Memuat riwayat dan jadwal follow-up (ADP-09)
  Future<void> fetchFollowups(int adoptionId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentFollowups = await _service.getFollowups(adoptionId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  /// Mengirim laporan follow-up 2-mingguan (ADP-09..10)
  Future<AdoptionFollowupModel?> submitFollowup({
    required int adoptionId,
    required int cycleNumber,
    required String photoPath,
    required String condition,
    String? notes,
    String? issues,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();

    try {
      final followup = await _service.submitFollowup(
        adoptionId: adoptionId,
        cycleNumber: cycleNumber,
        photoPath: photoPath,
        condition: condition,
        notes: notes,
        issues: issues,
      );

      _currentFollowups = await _service.getFollowups(adoptionId);
      _myActiveAdoptions = await _service.getMyActiveAdoptions();
      _isActionLoading = false;
      _actionSuccessMessage =
          'Laporan kondisi follow-up berhasil dikirim ke pengelola.';
      notifyListeners();
      return followup;
    } catch (e) {
      _isActionLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  /// Mengajukan pengembalian (EN-22, ADP-11). Mengembalikan null bila gagal;
  /// pesan ada di [returnError]. Kucing Saya dimuat ulang agar status terbaru
  /// dari server yang tampil.
  Future<MyReturnRequest?> requestAdoptionReturn({
    required String adoptionId,
    required String reason,
    required String idempotencyKey,
  }) =>
      _runReturn(() => _myAdoptionRepository.requestReturn(
            adoptionId: adoptionId,
            reason: reason,
            idempotencyKey: idempotencyKey,
          ));

  /// Mengunggah foto bukti serah terima. Mengembalikan media_id atau null.
  Future<String?> uploadReturnPhoto({
    required String photoPath,
    required String idempotencyKey,
  }) =>
      _runReturn(
        () => _myAdoptionRepository.uploadReturnPhoto(
          photoPath: photoPath,
          idempotencyKey: idempotencyKey,
        ),
        refresh: false,
      );

  /// Mengirim bukti serah terima (EN-22, ADP-12). Adopsi tetap berjalan sampai
  /// admin memverifikasi.
  Future<MyReturnRequest?> submitAdoptionReturnEvidence({
    required String adoptionId,
    required String catCode,
    required String proofMediaId,
    required String idempotencyKey,
    ReturnLocation? location,
  }) =>
      _runReturn(() => _myAdoptionRepository.submitReturnEvidence(
            adoptionId: adoptionId,
            catCode: catCode,
            proofMediaId: proofMediaId,
            idempotencyKey: idempotencyKey,
            location: location,
          ));

  /// Simulasi keputusan pengurus hanya ada di data tiruan (mode demo).
  bool get canSimulateReturnDecision =>
      _myAdoptionRepository is MockMyAdoptionRepository;

  /// Meniru keputusan pengurus adopsi di mode demo, lalu memuat ulang
  /// Kucing Saya. Di jalur API keputusan dibuat lewat panel admin.
  Future<bool> simulateReturnDecision(
    String adoptionId,
    DemoReturnDecision decision,
  ) async {
    final repo = _myAdoptionRepository;
    if (repo is! MockMyAdoptionRepository) return false;
    final result = await _runReturn(() async {
      await repo.simulateReturnDecision(adoptionId, decision);
      return true;
    });
    return result ?? false;
  }

  /// Menghapus pesan gagal lama saat halaman pengembalian dibuka ulang.
  void clearReturnError() {
    if (_returnError == null) return;
    _returnError = null;
    notifyListeners();
  }

  Future<T?> _runReturn<T>(
    Future<T> Function() run, {
    bool refresh = true,
  }) async {
    if (_isReturnSubmitting) return null;
    _isReturnSubmitting = true;
    _returnError = null;
    notifyListeners();

    try {
      final result = await run();
      if (refresh) await fetchMyAdoptions();
      return result;
    } catch (e) {
      _returnError = e.toString().replaceAll('Exception: ', '');
      return null;
    } finally {
      _isReturnSubmitting = false;
      notifyListeners();
    }
  }

  /// Melaporkan kendala darurat / medis kucing (ADP-13)
  Future<AdoptionIssueReportModel?> reportIssue({
    required int adoptionId,
    required int catId,
    required AdoptionIssueCategory category,
    required String description,
    String? photoPath,
  }) async {
    _isActionLoading = true;
    _errorMessage = null;
    _actionSuccessMessage = null;
    notifyListeners();

    try {
      final report = await _service.reportIssue(
        adoptionId: adoptionId,
        catId: catId,
        category: category,
        description: description,
        photoPath: photoPath,
      );

      _isActionLoading = false;
      _actionSuccessMessage =
          'Laporan kendala tercatat. Pengurus adopsi akan meninjaunya.';
      notifyListeners();
      return report;
    } catch (e) {
      _isActionLoading = false;
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
      return null;
    }
  }
}
