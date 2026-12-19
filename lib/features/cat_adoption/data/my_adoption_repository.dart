import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'adoption_constants.dart';
import 'adoption_enums.dart';
import 'adoption_model.dart';
import 'mock_adoption_repository.dart';
import 'my_adoption_model.dart';

/// Lokasi saat serah terima pengembalian (opsional, ADP-12). Koordinat presisi
/// disimpan privat oleh server dan tidak ditampilkan kembali.
class ReturnLocation {
  final double lat;
  final double lng;
  final double? accuracyM;

  const ReturnLocation({required this.lat, required this.lng, this.accuracyM});

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        if (accuracyM != null) 'accuracy_m': accuracyM,
      };
}

/// Sumber data Kucing Saya (EN-20), laporan kendala (EN-23), dan
/// pengembalian (EN-22).
abstract class MyAdoptionRepository {
  /// GET /adoption/mine. Adopsi yang belum ditutup, termasuk yang sedang
  /// proses pengembalian (ADP-08, ADP-12).
  Future<List<MyAdoption>> getMyAdoptions();

  /// Pengembalian dibuka pengelola (adoption.return_enabled, OQ-08). Pada
  /// jalur API nilainya dari meta respons [getMyAdoptions] terakhir.
  bool get returnEnabled;

  /// Akhir masa tunggu 30 hari setelah pengembalian diverifikasi (ADP-12).
  /// Null bila tidak sedang menunggu. Pada jalur API nilainya dari meta
  /// respons [getMyAdoptions] terakhir.
  DateTime? get rehomeCooldownUntil;

  /// POST /adoption/{id}/returns (ADP-11). Jenis biasa/darurat ditentukan server.
  Future<MyReturnRequest> requestReturn({
    required String adoptionId,
    required String reason,
    required String idempotencyKey,
  });

  /// POST /media dengan purpose adoption_evidence. Mengembalikan media_id.
  Future<String> uploadReturnPhoto({
    required String photoPath,
    required String idempotencyKey,
  });

  /// POST /adoption/{id}/returns/evidence (ADP-12). Bukti berarti menunggu
  /// verifikasi admin, bukan pengembalian selesai.
  Future<MyReturnRequest> submitReturnEvidence({
    required String adoptionId,
    required String catCode,
    required String proofMediaId,
    required String idempotencyKey,
    ReturnLocation? location,
  });

  /// GET /adoption/applications/mine. Terbaru di urutan pertama.
  Future<List<MyEligibility>> getMyEligibility();

  /// POST /adoption/{id}/issues (ADP-13). [idempotencyKey] dipakai ulang
  /// saat pengguna mengirim ulang isian yang sama.
  Future<AdoptionIssueResult> reportIssue({
    required String adoptionId,
    required AdoptionIssueCategory category,
    required String description,
    required bool requestIncident,
    required String idempotencyKey,
    String? photo,
  });

  /// Lampiran foto hanya bisa dikirim bila sudah ada media_id dari
  /// POST /media (Core). Selama itu belum ada, jalur API tidak menerima foto.
  bool get supportsPhoto;

  /// Halaman lama (detail pengajuan) masih memakai id angka dan data tiruan,
  /// jadi hanya bisa dibuka di mode demo.
  bool get supportsLegacyPages;
}

typedef MyAdoptionGet = Future<Response> Function(
  String path, {
  Map<String, dynamic>? queryParameters,
});

typedef MyAdoptionPost = Future<Response> Function(
  String path, {
  dynamic data,
  Map<String, dynamic>? headers,
});

/// Membuat isi multipart dari path foto kamera. Dapat diganti di tes.
typedef MyAdoptionFileReader = Future<MultipartFile> Function(String path);

Future<MultipartFile> _readFile(String path) =>
    MultipartFile.fromFile(path, filename: path.split(RegExp(r'[\\/]')).last);

class ApiMyAdoptionRepository implements MyAdoptionRepository {
  final MyAdoptionGet _get;
  final MyAdoptionPost _post;
  final MyAdoptionFileReader _readPhoto;
  final String _baseUrl;
  bool _returnEnabled = false;
  DateTime? _rehomeCooldownUntil;

  /// [get], [post], [readFile], dan [baseUrl] dapat diganti di tes; bawaannya
  /// memakai ApiClient Core.
  ApiMyAdoptionRepository({
    MyAdoptionGet? get,
    MyAdoptionPost? post,
    MyAdoptionFileReader? readFile,
    String? baseUrl,
  })  : _get = get ?? ApiClient().get,
        _post = post ?? ApiClient().post,
        _readPhoto = readFile ?? _readFile,
        _baseUrl = baseUrl ?? ApiClient().dio.options.baseUrl;

  @override
  bool get returnEnabled => _returnEnabled;

  @override
  DateTime? get rehomeCooldownUntil => _rehomeCooldownUntil;

  /// Foto rujukan kucing lewat route publik modul Cat:
  /// GET /cats/{id}/photos/{mediaId} (hanya foto kucing, bukan data pribadi).
  String? _photoUrl(MyAdoption a) {
    final mediaId = a.catPhotoMediaId;
    if (mediaId == null) return null;
    final base = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    return '$base/cats/${Uri.encodeComponent(a.catId)}'
        '/photos/${Uri.encodeComponent(mediaId)}';
  }

  @override
  bool get supportsPhoto => false;

  @override
  bool get supportsLegacyPages => false;

  @override
  Future<List<MyEligibility>> getMyEligibility() async {
    final body = await _send(
      () => _get('/adoption/applications/mine'),
      fallback: 'Status kelayakan belum bisa dimuat.',
    );
    final data = body['data'];
    if (data is! List) {
      throw ApiException(message: 'Respons status kelayakan tidak dikenali.');
    }
    return data
        .whereType<Map<String, dynamic>>()
        .map(MyEligibility.tryParse)
        .whereType<MyEligibility>()
        .toList(growable: false);
  }

  @override
  Future<List<MyAdoption>> getMyAdoptions() async {
    final body = await _send(
      () => _get('/adoption/mine'),
      fallback: 'Kucing Saya belum bisa dimuat.',
    );
    final data = body['data'];
    if (data is! List) {
      throw ApiException(message: 'Respons Kucing Saya tidak dikenali.');
    }
    final meta = body['meta'];
    _returnEnabled = meta is Map && meta['return_enabled'] == true;
    final cooldown = meta is Map ? meta['rehome_cooldown_until'] : null;
    _rehomeCooldownUntil =
        cooldown is String ? DateTime.tryParse(cooldown) : null;
    // Server sudah menyaring; aplikasi tetap membuang adopsi yang sudah
    // ditutup atau berstatus tidak dikenal (ADP-08).
    return data
        .whereType<Map<String, dynamic>>()
        .map(MyAdoption.tryParse)
        .whereType<MyAdoption>()
        .where((a) => a.isOpen)
        .map((a) => a.withPhotoUrl(_photoUrl(a)))
        .toList(growable: false);
  }

  @override
  Future<AdoptionIssueResult> reportIssue({
    required String adoptionId,
    required AdoptionIssueCategory category,
    required String description,
    required bool requestIncident,
    required String idempotencyKey,
    String? photo,
  }) async {
    if (photo != null) {
      throw ApiException(
        message: 'Lampiran foto belum bisa dikirim. Kirim laporan tanpa foto.',
      );
    }
    final wantsIncident =
        requestIncident && issueCategoryAllowsIncident(category);
    final body = await _send(
      () => _post(
        '/adoption/${Uri.encodeComponent(adoptionId)}/issues',
        data: {
          'category': category.name,
          'description': description,
          'request_incident': wantsIncident,
        },
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      fallback: 'Laporan kendala belum terkirim. Coba lagi.',
    );
    final data = body['data'];
    if (data is! Map<String, dynamic>) {
      throw ApiException(message: 'Respons laporan kendala tidak dikenali.');
    }
    return AdoptionIssueResult.fromJson(data, incidentRequested: wantsIncident);
  }

  @override
  Future<MyReturnRequest> requestReturn({
    required String adoptionId,
    required String reason,
    required String idempotencyKey,
  }) async {
    final body = await _send(
      () => _post(
        '/adoption/${Uri.encodeComponent(adoptionId)}/returns',
        data: {'reason': reason},
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      fallback: 'Pengajuan pengembalian belum terkirim. Coba lagi.',
    );
    return _parseReturn(body, 'Respons pengajuan pengembalian tidak dikenali.');
  }

  @override
  Future<String> uploadReturnPhoto({
    required String photoPath,
    required String idempotencyKey,
  }) async {
    final MultipartFile file;
    try {
      file = await _readPhoto(photoPath);
    } catch (_) {
      throw ApiException(message: 'Foto tidak bisa dibaca. Ambil ulang foto.');
    }
    final body = await _send(
      () => _post(
        '/media',
        data: FormData.fromMap({'purpose': 'adoption_evidence', 'file': file}),
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      fallback: 'Foto bukti belum terunggah. Coba lagi.',
    );
    final data = body['data'];
    final id = data is Map ? data['id']?.toString().trim() ?? '' : '';
    if (id.isEmpty) {
      throw ApiException(message: 'Server tidak mengonfirmasi foto bukti.');
    }
    return id;
  }

  @override
  Future<MyReturnRequest> submitReturnEvidence({
    required String adoptionId,
    required String catCode,
    required String proofMediaId,
    required String idempotencyKey,
    ReturnLocation? location,
  }) async {
    final body = await _send(
      () => _post(
        '/adoption/${Uri.encodeComponent(adoptionId)}/returns/evidence',
        data: {
          'cat_code': catCode,
          'proof_media_id': proofMediaId,
          if (location != null) 'location': location.toJson(),
        },
        headers: {'Idempotency-Key': idempotencyKey},
      ),
      fallback: 'Bukti pengembalian belum terkirim. Coba lagi.',
    );
    return _parseReturn(body, 'Respons bukti pengembalian tidak dikenali.');
  }

  MyReturnRequest _parseReturn(Map<String, dynamic> body, String error) {
    final parsed = MyReturnRequest.tryParse(body['data']);
    if (parsed == null) throw ApiException(message: error);
    return parsed;
  }

  /// Menjalankan permintaan dan memastikan bentuk { success: true, ... }.
  Future<Map<String, dynamic>> _send(
    Future<Response> Function() request, {
    required String fallback,
  }) async {
    final Response response;
    try {
      response = await request();
    } on DioException catch (e) {
      final error = e.error;
      throw error is ApiException ? error : ApiException(message: fallback);
    }
    final body = response.data;
    if (body is! Map<String, dynamic> || body['success'] != true) {
      throw ApiException(message: fallback);
    }
    return body;
  }
}

/// Data tiruan untuk mode demo. Memakai [MockAdoptionRepository] yang sama
/// dengan provider supaya kucing hasil pengambilan ikut muncul.
/// Keputusan pengurus yang bisa disimulasikan di mode demo, sama dengan
/// aksi admin di backend (AdminAdoptionController).
enum DemoReturnDecision {
  approve('Setujui'),
  requestChanges('Minta perbaikan'),
  reject('Tolak'),
  requestNewEvidence('Minta bukti baru'),
  verify('Verifikasi'),
  cancel('Batalkan pengembalian');

  final String label;
  const DemoReturnDecision(this.label);
}

class MockMyAdoptionRepository implements MyAdoptionRepository {
  final MockAdoptionRepository _source;
  int _ticketSeq = 0;

  MockMyAdoptionRepository(this._source);

  @override
  bool get supportsPhoto => true;

  @override
  bool get supportsLegacyPages => true;

  @override
  bool get returnEnabled => kAdoptionReturnEnabled;

  /// Keputusan tiruan terakhir per adopsi: status pengajuan dan catatannya.
  final Map<int, (ReturnRequestStatus, String?, DateTime)> _decisions = {};
  DateTime? _cooldownUntil;

  /// Terisi setelah simulasi verifikasi (ADP-12, 30 hari).
  @override
  DateTime? get rehomeCooldownUntil => _cooldownUntil;

  /// Meniru keputusan pengurus adopsi di mode demo. Transisinya sama dengan
  /// backend: setujui/minta perbaikan/tolak dari RETURN_REQUESTED, minta
  /// bukti baru/verifikasi dari RETURN_EVIDENCE_PENDING.
  Future<void> simulateReturnDecision(
    String adoptionId,
    DemoReturnDecision decision,
  ) async {
    final adoption = await _findMock(adoptionId);
    final allowed = switch (decision) {
      DemoReturnDecision.approve ||
      DemoReturnDecision.requestChanges ||
      DemoReturnDecision.reject =>
        adoption.status == ActiveAdoptionStatus.RETURN_REQUESTED,
      DemoReturnDecision.requestNewEvidence ||
      DemoReturnDecision.verify ||
      DemoReturnDecision.cancel =>
        adoption.status == ActiveAdoptionStatus.RETURN_EVIDENCE_PENDING,
    };
    if (!allowed) {
      throw ApiException(
        message: 'Keputusan ini tidak berlaku untuk status sekarang.',
        code: 'CONFLICT',
        statusCode: 409,
      );
    }
    final now = DateTime.now();
    final (status, adoptionStatus, note) = switch (decision) {
      DemoReturnDecision.approve => (
          ReturnRequestStatus.APPROVED,
          ActiveAdoptionStatus.RETURN_APPROVED,
          'Silakan bawa kucing ke pos adopsi kampus.',
        ),
      DemoReturnDecision.requestChanges => (
          ReturnRequestStatus.CHANGES_REQUESTED,
          ActiveAdoptionStatus.ACTIVE,
          'Ceritakan lebih rinci kenapa kucing perlu dikembalikan.',
        ),
      DemoReturnDecision.reject => (
          ReturnRequestStatus.REJECTED,
          ActiveAdoptionStatus.ACTIVE,
          'Alasan belum memenuhi ketentuan pengembalian.',
        ),
      DemoReturnDecision.requestNewEvidence => (
          ReturnRequestStatus.APPROVED,
          ActiveAdoptionStatus.RETURN_APPROVED,
          'Foto kurang jelas. Ambil ulang foto serah terima.',
        ),
      DemoReturnDecision.verify => (
          ReturnRequestStatus.VERIFIED,
          ActiveAdoptionStatus.CLOSED_RETURNED,
          null,
        ),
      DemoReturnDecision.cancel => (
          ReturnRequestStatus.REJECTED,
          ActiveAdoptionStatus.ACTIVE,
          'Kucing tidak jadi diserahkan. Adopsi tetap berjalan.',
        ),
    };
    _source.demoUpdateActiveAdoption(
      adoption.id,
      (a) => a.copyWith(
        status: adoptionStatus,
        returnApprovedAt:
            decision == DemoReturnDecision.approve ? now : a.returnApprovedAt,
      ),
    );
    _decisions[adoption.id] = (status, note, now);
    if (decision == DemoReturnDecision.verify) {
      _cooldownUntil = now.add(const Duration(days: 30));
    }
  }

  Future<ActiveAdoptionModel> _findMock(String adoptionId) async {
    final id = int.tryParse(adoptionId);
    final adoption =
        id == null ? null : await _source.getActiveAdoptionById(id);
    if (adoption == null) {
      throw ApiException(message: 'Adopsi tidak ditemukan.', statusCode: 404);
    }
    return adoption;
  }

  @override
  Future<MyReturnRequest> requestReturn({
    required String adoptionId,
    required String reason,
    required String idempotencyKey,
  }) async {
    final adoption = await _findMock(adoptionId);
    if (adoption.status != ActiveAdoptionStatus.ACTIVE) {
      throw ApiException(
        message:
            'Adopsi ini sudah dalam proses pengembalian atau sudah ditutup.',
        code: 'CONFLICT',
        statusCode: 409,
      );
    }
    final type = _trialEnds(adoption).isBefore(DateTime.now())
        ? ReturnReasonType.NORMAL
        : ReturnReasonType.EMERGENCY;
    final updated = await _guardMock(() => _source.requestReturn(
          adoptionId: adoption.id,
          reasonType: type,
          reason: reason,
        ));
    _decisions.remove(adoption.id);
    return _returnFromMock(updated)!;
  }

  @override
  Future<String> uploadReturnPhoto({
    required String photoPath,
    required String idempotencyKey,
  }) async =>
      photoPath;

  @override
  Future<MyReturnRequest> submitReturnEvidence({
    required String adoptionId,
    required String catCode,
    required String proofMediaId,
    required String idempotencyKey,
    ReturnLocation? location,
  }) async {
    final adoption = await _findMock(adoptionId);
    if (adoption.status != ActiveAdoptionStatus.RETURN_APPROVED) {
      throw ApiException(
        message:
            'Bukti hanya dapat dikirim setelah pengembalian disetujui admin.',
        code: 'CONFLICT',
        statusCode: 409,
      );
    }
    if (catCode.trim().isEmpty) {
      throw ApiException(
        message: 'Pindai QR kalung kucing dulu.',
        code: 'VALIDATION_ERROR',
        statusCode: 422,
      );
    }
    final updated = await _guardMock(() => _source.submitReturnEvidence(
          adoptionId: adoption.id,
          returnEvidencePath: proofMediaId,
        ));
    return _returnFromMock(updated)!;
  }

  /// Pesan Exception dari repository tiruan dijadikan ApiException.
  static Future<T> _guardMock<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: e.toString().replaceAll('Exception: ', ''));
    }
  }

  static DateTime _trialEnds(ActiveAdoptionModel a) => DateTime(
        a.adoptedAt.year,
        a.adoptedAt.month + 3,
        a.adoptedAt.day,
        a.adoptedAt.hour,
        a.adoptedAt.minute,
      );

  /// Pengajuan tiruan dibentuk dari kolom pengembalian di model lama dan
  /// keputusan simulasi terakhir.
  MyReturnRequest? _returnFromMock(ActiveAdoptionModel a) {
    if (a.returnRequestedAt == null) return null;
    final decision = _decisions[a.id];
    final status = decision?.$1 ??
        switch (a.status) {
          ActiveAdoptionStatus.RETURN_REQUESTED => ReturnRequestStatus.PENDING,
          ActiveAdoptionStatus.CLOSED_RETURNED => ReturnRequestStatus.VERIFIED,
          ActiveAdoptionStatus.ACTIVE => ReturnRequestStatus.REJECTED,
          _ => ReturnRequestStatus.APPROVED,
        };
    return MyReturnRequest(
      id: 'demo-return-${a.id}',
      type: a.returnReasonType == ReturnReasonType.NORMAL
          ? ReturnType.REGULAR
          : ReturnType.EMERGENCY,
      status: status,
      reason: a.returnReason ?? '',
      decisionNote: decision?.$2,
      decidedAt: decision?.$3 ?? a.returnApprovedAt,
      evidenceSubmittedAt: a.returnEvidenceSubmittedAt,
    );
  }

  @override
  Future<List<MyEligibility>> getMyEligibility() async {
    final apps = await _source.getMyApplications();
    return apps
        .map((a) => MyEligibility(
              id: a.id.toString(),
              status: a.status,
              adminNote: a.adminNotes,
              submittedAt: a.submittedAt,
            ))
        .toList(growable: false);
  }

  @override
  Future<List<MyAdoption>> getMyAdoptions() async {
    final adoptions = await _source.getMyActiveAdoptions();
    final result = <MyAdoption>[];
    for (final a in adoptions.where((a) => !a.isClosedReturned)) {
      result.add(_fromMock(a, await _source.getFollowups(a.id)));
    }
    return result;
  }

  @override
  Future<AdoptionIssueResult> reportIssue({
    required String adoptionId,
    required AdoptionIssueCategory category,
    required String description,
    required bool requestIncident,
    required String idempotencyKey,
    String? photo,
  }) async {
    final adoption = await _findMock(adoptionId);
    final report = await _source.reportIssue(
      adoptionId: adoption.id,
      catId: adoption.catId,
      category: category,
      description: description,
      photoPath: photo,
    );
    final wantsIncident =
        requestIncident && issueCategoryAllowsIncident(category);
    return AdoptionIssueResult(
      id: report.id,
      status: 'OPEN',
      incidentRequested: wantsIncident,
      incident: wantsIncident
          ? IssueIncidentTicket(
              ticketCode:
                  'DEMO-INC-${(++_ticketSeq).toString().padLeft(4, '0')}',
              status: 'RECEIVED',
            )
          : null,
    );
  }

  MyAdoption _fromMock(
    ActiveAdoptionModel a,
    List<AdoptionFollowupModel> recorded,
  ) {
    final total =
        a.totalFollowups > 0 ? a.totalFollowups : kTotalFollowupCycles;
    final byCycle = {for (final f in recorded) f.cycleNumber: f};
    final periods = List.generate(total, (i) {
      final no = i + 1;
      final f = byCycle[no];
      return MyFollowupPeriod(
        periodNo: no,
        status: f?.status ?? FollowupStatus.PENDING,
        dueAt: f?.dueDate ??
            a.adoptedAt.add(Duration(days: kFollowupCycleDays * no)),
        submittedAt: f?.submittedAt,
      );
    });
    final cat = a.cat;
    return MyAdoption(
      id: a.id.toString(),
      catId: a.catId.toString(),
      status: a.status,
      catName: cat?.name ?? 'Kucing adopsi',
      catGender: switch (cat?.gender.toLowerCase()) {
        'male' => 'MALE',
        'female' => 'FEMALE',
        _ => null,
      },
      catPhotoUrl: cat?.primaryPhotoUrl,
      pickedUpAt: a.adoptedAt,
      trialEndsAt: _trialEnds(a),
      followups: periods,
      latestReturn: _returnFromMock(a),
    );
  }
}
