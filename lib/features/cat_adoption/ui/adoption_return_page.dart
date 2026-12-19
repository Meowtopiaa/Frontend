import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/camera/camera_capture_page.dart';
import '../../../core/scanner/scanner_page.dart';
import '../data/adoption_enums.dart';
import '../data/my_adoption_model.dart';
import '../data/my_adoption_repository.dart';
import '../logic/adoption_provider.dart';
import 'adoption_theme.dart';
import 'adoption_widgets.dart';

/// Membaca lokasi saat ini untuk bukti serah terima. Dapat diganti di tes.
typedef ReturnLocationReader = Future<ReturnLocation> Function();

/// Layar 7: pengembalian kucing (EN-22, ADP-11, ADP-12).
///
/// Status diambil dari GET /adoption/mine. Pengajuan dan bukti tidak menutup
/// adopsi; hanya verifikasi pengurus adopsi yang menutupnya.
class AdoptionReturnPage extends StatefulWidget {
  final String adoptionId;
  final String catName;
  final ReturnLocationReader? readLocation;

  const AdoptionReturnPage({
    super.key,
    required this.adoptionId,
    required this.catName,
    this.readLocation,
  });

  @override
  State<AdoptionReturnPage> createState() => _AdoptionReturnPageState();
}

class _AdoptionReturnPageState extends State<AdoptionReturnPage> {
  static const _uuid = Uuid();
  static const _reasonMaxLength = 2000;

  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  bool _reasonPrefilled = false;

  /// Satu kunci per isian. Dipakai ulang saat kirim ulang isian yang sama,
  /// diganti saat isian berubah (sama seperti laporan kendala).
  String? _requestKey;
  String? _uploadKey;
  String? _evidenceKey;

  String? _catCode;
  String? _photoPath;

  /// media_id dari unggahan [_photoPath], supaya kirim ulang tidak
  /// mengunggah foto yang sama dua kali.
  String? _uploadedMediaId;

  ReturnLocation? _location;
  String? _locationError;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.adoptionId.isEmpty) return;
      final provider = context.read<AdoptionProvider>()..clearReturnError();
      if (_findAdoption(provider) == null && !provider.isMyAdoptionsLoading) {
        provider.fetchMyAdoptions();
      }
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  MyAdoption? _findAdoption(AdoptionProvider provider) =>
      provider.myAdoptions.where((a) => a.id == widget.adoptionId).firstOrNull;

  void _showSnack(String message, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AdoptionTheme.success : AdoptionTheme.danger,
      ),
    );
  }

  // ── Pengajuan ────────────────────────────────────────────────────────────

  Future<void> _onRequestReturn() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<AdoptionProvider>();
    _requestKey ??= _uuid.v4();

    final result = await provider.requestAdoptionReturn(
      adoptionId: widget.adoptionId,
      reason: _reasonController.text.trim(),
      idempotencyKey: _requestKey!,
    );
    if (!mounted || result == null) return;
    _requestKey = null;
    _showSnack(
        'Permohonan pengembalian terkirim. Tunggu keputusan pengurus adopsi.');
  }

  // ── Bukti serah terima ───────────────────────────────────────────────────

  Future<void> _scanCatQr() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const ScannerPage(purpose: ScanPurpose.returns),
      ),
    );
    if (!mounted || code == null || code.trim().isEmpty) return;
    setState(() {
      _catCode = code.trim();
      _evidenceKey = null;
    });
  }

  Future<void> _takePhoto() async {
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => const CameraCapturePage(
          mode: CameraCaptureMode.cameraOnly,
          maxFiles: 1,
          purpose: 'return_evidence',
        ),
      ),
    );
    if (!mounted || result == null || result.isEmpty) return;
    setState(() {
      _photoPath = result.first;
      _uploadedMediaId = null;
      _uploadKey = null;
      _evidenceKey = null;
    });
  }

  Future<void> _addLocation() async {
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      final location = await (widget.readLocation ?? _readDeviceLocation)();
      if (!mounted) return;
      setState(() {
        _location = location;
        _evidenceKey = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(
          () => _locationError = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  static Future<ReturnLocation> _readDeviceLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception(
          'Layanan lokasi mati. Bukti tetap bisa dikirim tanpa lokasi.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception(
          'Izin lokasi ditolak. Bukti tetap bisa dikirim tanpa lokasi.');
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return ReturnLocation(
      lat: pos.latitude,
      lng: pos.longitude,
      accuracyM: pos.accuracy,
    );
  }

  Future<void> _onSubmitEvidence() async {
    if (_catCode == null) {
      _showSnack('Pindai QR kalung kucing dulu.', success: false);
      return;
    }
    if (_photoPath == null) {
      _showSnack('Ambil foto serah terima dulu.', success: false);
      return;
    }
    final provider = context.read<AdoptionProvider>();

    if (_uploadedMediaId == null) {
      _uploadKey ??= _uuid.v4();
      final mediaId = await provider.uploadReturnPhoto(
        photoPath: _photoPath!,
        idempotencyKey: _uploadKey!,
      );
      if (!mounted || mediaId == null) return;
      _uploadedMediaId = mediaId;
    }

    _evidenceKey ??= _uuid.v4();
    final result = await provider.submitAdoptionReturnEvidence(
      adoptionId: widget.adoptionId,
      catCode: _catCode!,
      proofMediaId: _uploadedMediaId!,
      idempotencyKey: _evidenceKey!,
      location: _location,
    );
    if (!mounted || result == null) return;
    setState(() {
      _catCode = null;
      _photoPath = null;
      _uploadedMediaId = null;
      _location = null;
      _uploadKey = null;
      _evidenceKey = null;
    });
    _showSnack('Bukti terkirim. Menunggu pemeriksaan pengurus adopsi.');
  }

  // ── Tampilan ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdoptionProvider>();
    final adoption = _findAdoption(provider);

    return Scaffold(
      backgroundColor: AdoptionTheme.pageBg,
      appBar: const AdoptionAppBar(
        title: 'Pengembalian',
      ),
      body: _buildBody(provider, adoption),
    );
  }

  Widget _buildBody(AdoptionProvider provider, MyAdoption? adoption) {
    if (widget.adoptionId.isEmpty) return _notFound();
    if (adoption == null) {
      if (provider.isMyAdoptionsLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (provider.myAdoptionsError != null) {
        return AdoptionErrorState(
          message: provider.myAdoptionsError!,
          onRetry: provider.fetchMyAdoptions,
        );
      }
      // Adopsi yang sudah diverifikasi ditutup dan hilang dari Kucing Saya.
      final cooldown = provider.rehomeCooldownUntil;
      if (cooldown != null) return _finished(cooldown);
      return _notFound();
    }

    return Form(
      key: _formKey,
      child: AdoptionPageBody(
        children: [
          AdoptionHeader(
            overline: 'Pengembalian ${adoption.catName}',
            title: 'Mengembalikan kucing',
            subtitle:
                'Adopsimu tetap berjalan sampai pengurus adopsi memeriksa bukti serah terima.',
            icon: Icons.assignment_return_rounded,
          ),
          if (provider.returnError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: AdoptionBanner(
                variant: 'danger',
                icon: Icons.error_outline_rounded,
                title: 'Belum terkirim',
                message: provider.returnError!,
              ),
            ),
          ..._buildStep(provider, adoption),
          if (provider.canSimulateReturnDecision)
            _DemoDecisionPanel(
              status: adoption.status,
              busy: provider.isReturnSubmitting,
              onDecide: (decision) =>
                  provider.simulateReturnDecision(adoption.id, decision),
            ),
          const SizedBox(height: 16),
          const AdoptionSection(
            title: 'Ketentuan pengembalian',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RuleLine(
                  'Pengembalian biasa bisa diajukan setelah tiga bulan kalender sejak pengambilan.',
                ),
                _RuleLine(
                  'Sebelum tiga bulan, pengembalian hanya lewat jalur darurat dengan alasan yang jelas.',
                ),
                _RuleLine(
                  'Setelah pengembalian diverifikasi, ada masa tunggu 30 hari sebelum kamu bisa mengadopsi lagi.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _finished(DateTime cooldownUntil) => AdoptionPageBody(
        children: [
          AdoptionEmptyState(
            key: const Key('return_finished'),
            icon: Icons.verified_rounded,
            message: 'Pengembalian selesai',
            submessage:
                'Pengurus adopsi sudah memverifikasi serah terima. Terima kasih '
                'sudah merawat ${widget.catName}. Kamu bisa '
                'mengadopsi lagi mulai ${formatAdoptionDate(cooldownUntil)}.',
            action: AdoptionSecondaryButton(
              label: 'Ke Kucing Saya',
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.go('/adoption/my-cats'),
            ),
          ),
        ],
      );

  Widget _notFound() => AdoptionEmptyState(
        icon: Icons.search_off_rounded,
        message: 'Adopsi tidak ditemukan',
        submessage:
            'Adopsi ini mungkin sudah ditutup. Buka lagi dari halaman Kucing Saya.',
        action: AdoptionSecondaryButton(
          label: 'Kembali',
          onPressed: () => context.pop(),
        ),
      );

  List<Widget> _buildStep(AdoptionProvider provider, MyAdoption adoption) {
    final latest = adoption.latestReturn;
    switch (adoption.status) {
      case ActiveAdoptionStatus.RETURN_REQUESTED:
        return [
          const AdoptionBanner(
            title: 'Permohonan terkirim',
            icon: Icons.hourglass_top_rounded,
            message:
                'Pengurus adopsi sedang meninjau permohonanmu. Setelah disetujui, '
                'kamu diminta memindai QR kalung dan memfoto serah terima.',
          ),
          if (latest != null) _ReturnSummary(request: latest),
        ];
      case ActiveAdoptionStatus.RETURN_APPROVED:
        return _buildEvidenceStep(provider, adoption);
      case ActiveAdoptionStatus.RETURN_EVIDENCE_PENDING:
        return const [
          AdoptionBanner(
            title: 'Menunggu pemeriksaan',
            icon: Icons.fact_check_outlined,
            message:
                'Bukti serah terima sudah terkirim. Pengurus adopsi akan memeriksanya '
                'sebelum adopsi ditutup.',
          ),
        ];
      case ActiveAdoptionStatus.CLOSED_RETURNED:
        return const [
          AdoptionBanner(
            variant: 'success',
            title: 'Pengembalian selesai',
            message: 'Pengurus adopsi sudah memverifikasi pengembalian ini.',
          ),
        ];
      case ActiveAdoptionStatus.ACTIVE:
        if (!provider.isReturnEnabled) {
          return const [
            AdoptionBanner(
              variant: 'warning',
              title: 'Belum bisa diajukan lewat aplikasi',
              message:
                  'Kebijakan dan titik pengembalian di kampus belum disahkan pengelola. '
                  'Kalau kucing butuh bantuan segera, gunakan Laporkan kendala.',
            ),
          ];
        }
        return _buildRequestStep(provider, adoption);
    }
  }

  List<Widget> _buildRequestStep(
    AdoptionProvider provider,
    MyAdoption adoption,
  ) {
    final latest = adoption.latestReturn;
    final submitting = provider.isReturnSubmitting;
    final type = adoption.returnTypeAt(DateTime.now().toUtc());

    // Saat diminta perbaikan, alasan sebelumnya diisikan sekali sebagai awal.
    if (!_reasonPrefilled &&
        latest?.status == ReturnRequestStatus.CHANGES_REQUESTED) {
      _reasonPrefilled = true;
      _reasonController.text = latest!.reason;
    }

    return [
      if (latest?.status == ReturnRequestStatus.CHANGES_REQUESTED)
        _DecisionBanner(
          variant: 'warning',
          title: 'Pengurus adopsi meminta perbaikan',
          note: latest!.decisionNote,
          fallback: 'Perbaiki alasanmu lalu kirim lagi.',
        )
      else if (latest?.status == ReturnRequestStatus.REJECTED)
        _DecisionBanner(
          variant: 'danger',
          title: 'Permohonan sebelumnya ditolak',
          note: latest!.decisionNote,
          fallback: 'Kamu bisa mengajukan lagi bila keadaannya berubah.',
        ),
      AdoptionSection(
        title: 'Jenis pengembalian',
        child: type == ReturnType.REGULAR
            ? const _TypeInfo(
                icon: Icons.event_available_rounded,
                color: AdoptionTheme.success,
                title: 'Pengembalian biasa',
                description:
                    'Sudah lewat tiga bulan kalender sejak pengambilan.',
              )
            : _TypeInfo(
                icon: Icons.priority_high_rounded,
                color: AdoptionTheme.warning,
                title: 'Jalur darurat',
                description: adoption.trialEndsAt == null
                    ? 'Belum tiga bulan sejak pengambilan. Jelaskan alasan mendesaknya.'
                    : 'Belum tiga bulan (sampai ${formatAdoptionDate(adoption.trialEndsAt!)}). '
                        'Jelaskan alasan mendesaknya.',
              ),
      ),
      AdoptionSection(
        title: 'Alasan',
        description: type == ReturnType.EMERGENCY
            ? 'Ceritakan apa yang terjadi sehingga kucing perlu dikembalikan sekarang.'
            : 'Ceritakan alasan kamu mengembalikan kucing.',
        child: TextFormField(
          key: const Key('return_reason'),
          controller: _reasonController,
          enabled: !submitting,
          maxLines: 4,
          maxLength: _reasonMaxLength,
          onChanged: (_) => _requestKey = null,
          style:
              AdoptionTheme.bodyStyle.copyWith(color: AdoptionTheme.textMain),
          decoration: _inputDecoration,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Isi alasan pengembalian dulu.'
              : null,
        ),
      ),
      AdoptionPrimaryButton(
        label: 'Kirim permohonan',
        isLoading: submitting,
        onPressed: submitting ? null : _onRequestReturn,
      ),
    ];
  }

  List<Widget> _buildEvidenceStep(
    AdoptionProvider provider,
    MyAdoption adoption,
  ) {
    final submitting = provider.isReturnSubmitting;
    final latest = adoption.latestReturn;

    return [
      if (adoption.isNewEvidenceRequested)
        _DecisionBanner(
          variant: 'warning',
          title: 'Pengurus adopsi meminta bukti baru',
          note: latest?.decisionNote,
          fallback: 'Pindai QR dan ambil foto serah terima sekali lagi.',
        )
      else
        _DecisionBanner(
          variant: 'success',
          title: 'Permohonan disetujui',
          note: latest?.decisionNote,
          fallback:
              'Serahkan kucing ke pengurus adopsi, lalu kirim bukti serah terima.',
        ),
      AdoptionSection(
        title: '1. Pindai QR kalung',
        description:
            'Pastikan QR yang dipindai adalah kalung ${adoption.catName}.',
        child: _catCode == null
            ? AdoptionSecondaryButton(
                label: 'Pindai QR kalung',
                icon: Icons.qr_code_scanner_rounded,
                onPressed: submitting ? null : _scanCatQr,
              )
            : _DoneRow(
                text: 'QR kalung terpindai',
                actionLabel: 'Pindai ulang',
                onAction: submitting ? null : _scanCatQr,
              ),
      ),
      AdoptionSection(
        title: '2. Foto serah terima',
        description: 'Foto langsung dari kamera saat kucing diserahkan.',
        child: CameraPhotoSlot(
          localPath: _photoPath,
          hint: 'Ambil foto serah terima',
          onTap: submitting ? () {} : _takePhoto,
        ),
      ),
      AdoptionSection(
        title: '3. Lokasi (opsional)',
        description:
            'Lokasi hanya dilihat pengurus adopsi. Waktu dicatat oleh server.',
        child: _location != null
            ? _DoneRow(
                text: _location!.accuracyM == null
                    ? 'Lokasi tercatat'
                    : 'Lokasi tercatat (akurasi ±${_location!.accuracyM!.round()} m)',
                actionLabel: 'Hapus',
                onAction: submitting
                    ? null
                    : () => setState(() {
                          _location = null;
                          _evidenceKey = null;
                        }),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdoptionSecondaryButton(
                    label: _isLocating
                        ? 'Mencari lokasi...'
                        : 'Tambahkan lokasi saat ini',
                    icon: Icons.my_location_rounded,
                    onPressed:
                        (submitting || _isLocating) ? null : _addLocation,
                  ),
                  if (_locationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _locationError!,
                      style: AdoptionTheme.captionStyle
                          .copyWith(color: AdoptionTheme.danger),
                    ),
                  ],
                ],
              ),
      ),
      AdoptionPrimaryButton(
        label: 'Kirim bukti',
        icon: Icons.send_rounded,
        isLoading: submitting,
        onPressed: submitting ? null : _onSubmitEvidence,
      ),
    ];
  }
}

const _inputDecoration = InputDecoration(
  contentPadding: EdgeInsets.all(14),
  border: OutlineInputBorder(
    borderRadius: AdoptionTheme.borderMd,
    borderSide: BorderSide(color: AdoptionTheme.inputBorder),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: AdoptionTheme.borderMd,
    borderSide: BorderSide(color: AdoptionTheme.inputBorder),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: AdoptionTheme.borderMd,
    borderSide: BorderSide(color: AdoptionTheme.accent, width: 1.5),
  ),
  filled: true,
  fillColor: AdoptionTheme.cardBg,
);

/// Banner keputusan pengurus adopsi dengan catatan bila ada.
/// Hanya di mode demo: baris kecil yang membuka pilihan keputusan pengurus,
/// supaya seluruh alur pengembalian bisa dicoba tanpa panel admin web.
class _DemoDecisionPanel extends StatelessWidget {
  final ActiveAdoptionStatus status;
  final bool busy;
  final ValueChanged<DemoReturnDecision> onDecide;

  const _DemoDecisionPanel({
    required this.status,
    required this.busy,
    required this.onDecide,
  });

  List<DemoReturnDecision> get _decisions => switch (status) {
        ActiveAdoptionStatus.RETURN_REQUESTED => const [
            DemoReturnDecision.approve,
            DemoReturnDecision.requestChanges,
            DemoReturnDecision.reject,
          ],
        ActiveAdoptionStatus.RETURN_EVIDENCE_PENDING => const [
            DemoReturnDecision.verify,
            DemoReturnDecision.requestNewEvidence,
            DemoReturnDecision.cancel,
          ],
        _ => const <DemoReturnDecision>[],
      };

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<DemoReturnDecision>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Keputusan pengurus',
                  style: AdoptionTheme.sectionTitleStyle),
              const SizedBox(height: 4),
              const Text(
                'Mode demo. Di aplikasi sungguhan, pengurus memutuskan lewat '
                'panel admin web.',
                style: AdoptionTheme.captionStyle,
              ),
              const SizedBox(height: 8),
              for (final decision in _decisions)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_icon(decision), color: _color(decision)),
                  title:
                      Text(decision.label, style: AdoptionTheme.subtitleStyle),
                  onTap: () => Navigator.pop(ctx, decision),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onDecide(picked);
  }

  static IconData _icon(DemoReturnDecision d) => switch (d) {
        DemoReturnDecision.approve ||
        DemoReturnDecision.verify =>
          Icons.check_circle_outline_rounded,
        DemoReturnDecision.requestChanges ||
        DemoReturnDecision.requestNewEvidence =>
          Icons.edit_note_rounded,
        DemoReturnDecision.reject ||
        DemoReturnDecision.cancel =>
          Icons.cancel_outlined,
      };

  static Color _color(DemoReturnDecision d) => switch (d) {
        DemoReturnDecision.approve ||
        DemoReturnDecision.verify =>
          AdoptionTheme.success,
        DemoReturnDecision.reject ||
        DemoReturnDecision.cancel =>
          AdoptionTheme.danger,
        _ => AdoptionTheme.warning,
      };

  @override
  Widget build(BuildContext context) {
    if (_decisions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('demo_return_decision'),
          onPressed: busy ? null : () => _open(context),
          style: TextButton.styleFrom(
            foregroundColor: AdoptionTheme.textSub,
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          icon: const Icon(Icons.tune_rounded, size: 16),
          label: const Text('Mode demo: tiru keputusan pengurus'),
        ),
      ),
    );
  }
}

class _DecisionBanner extends StatelessWidget {
  final String variant;
  final String title;
  final String? note;
  final String fallback;

  const _DecisionBanner({
    required this.variant,
    required this.title,
    required this.note,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AdoptionBanner(
        variant: variant,
        title: title,
        message: note == null ? fallback : 'Catatan pengurus: $note',
      ),
    );
  }
}

/// Ringkasan permohonan yang sedang ditinjau.
class _ReturnSummary extends StatelessWidget {
  final MyReturnRequest request;

  const _ReturnSummary({required this.request});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: AdoptionSection(
        title: request.type.labelId,
        child: Text(
          request.reason.isEmpty ? '-' : request.reason,
          style:
              AdoptionTheme.bodyStyle.copyWith(color: AdoptionTheme.textMain),
        ),
      ),
    );
  }
}

class _TypeInfo extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  const _TypeInfo({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AdoptionTheme.bodyStyle.copyWith(
                  color: AdoptionTheme.textMain,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(description, style: AdoptionTheme.captionStyle),
            ],
          ),
        ),
      ],
    );
  }
}

/// Baris langkah yang sudah selesai, dengan aksi ulang.
class _DoneRow extends StatelessWidget {
  final String text;
  final String actionLabel;
  final VoidCallback? onAction;

  const _DoneRow({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle_rounded,
            size: 20, color: AdoptionTheme.success),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style:
                AdoptionTheme.bodyStyle.copyWith(color: AdoptionTheme.textMain),
          ),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}

class _RuleLine extends StatelessWidget {
  final String text;

  const _RuleLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: AdoptionTheme.bodyStyle),
    );
  }
}
