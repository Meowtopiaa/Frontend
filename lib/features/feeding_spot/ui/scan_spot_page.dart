import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/scanner/qr_parser.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../logic/feeding_spot_provider.dart';

/// Mencegah pemindai kamera mengirim permintaan berulang untuk QR yang sama
/// saat gagal (misalnya QR kucing `QR_WRONG_TYPE`, `QR_REVOKED`, atau `QR_INVALID`).
class QrScanCooldown {
  QrScanCooldown({this.cooldown = const Duration(milliseconds: 2500)});

  final Duration cooldown;
  String? _lastFailedToken;
  DateTime? _lastFailedAt;

  bool shouldIgnore(String rawToken, {DateTime? now}) {
    final normalized = rawToken.trim();
    if (normalized.isEmpty ||
        _lastFailedToken == null ||
        _lastFailedAt == null) {
      return false;
    }
    if (normalized != _lastFailedToken) return false;
    final current = now ?? DateTime.now();
    return current.difference(_lastFailedAt!) < cooldown;
  }

  void recordFailure(String rawToken, {DateTime? now}) {
    final normalized = rawToken.trim();
    if (normalized.isEmpty) return;
    _lastFailedToken = normalized;
    _lastFailedAt = now ?? DateTime.now();
  }

  void reset() {
    _lastFailedToken = null;
    _lastFailedAt = null;
  }
}

/// Memetakan kode error `mobile_scanner` ke pesan ramah pengguna dan aksi lanjutan (MEOW-27).
({String title, String message, bool showOpenSettings})
describeCameraScannerError(MobileScannerErrorCode code) {
  switch (code) {
    case MobileScannerErrorCode.permissionDenied:
      return (
        title: 'Izin Kamera Ditolak',
        message:
            'Akses kamera dibutuhkan untuk memindai QR spot. Aktifkan izin kamera di Pengaturan atau gunakan input kode manual spot.',
        showOpenSettings: true,
      );
    case MobileScannerErrorCode.unsupported:
      return (
        title: 'Kamera Tidak Tersedia',
        message:
            'Perangkat ini tidak mendukung pemindai kamera langsung. Gunakan input kode manual spot di bawah.',
        showOpenSettings: false,
      );
    default:
      return (
        title: 'Kamera Tidak Dapat Dibuka',
        message:
            'Kamera belum siap digunakan. Coba muat ulang kamera atau masukkan kode manual spot.',
        showOpenSettings: true,
      );
  }
}

class ScanSpotPage extends StatefulWidget {
  const ScanSpotPage({
    super.key,
    this.expectedSpotId,
    this.initialCatId,
    this.initialQrToken,
  });

  final String? expectedSpotId;
  final String? initialCatId;
  final String? initialQrToken;

  @override
  State<ScanSpotPage> createState() => _ScanSpotPageState();
}

class _ScanSpotPageState extends State<ScanSpotPage>
    with WidgetsBindingObserver {
  final _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );
  final _scanCooldown = QrScanCooldown();
  bool _cameraEnabled = false;
  bool _busy = false;
  bool _torch = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialToken = widget.initialQrToken?.trim();
    if (initialToken != null && initialToken.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openToken(initialToken);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_cameraEnabled) return;
    if (state == AppLifecycleState.inactive) _controller.stop();
    if (state == AppLifecycleState.resumed && !_busy) _controller.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openToken(String rawToken, {bool fromCamera = false}) async {
    final trimmed = rawToken.trim();
    if (_busy || trimmed.isEmpty) return;
    if (fromCamera && _scanCooldown.shouldIgnore(trimmed)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final parsed = parseQr(trimmed);
      final normalizedToken = switch (parsed.kind) {
        QrKind.spot => 'MTP1.S.${parsed.value}',
        QrKind.cat => 'MTP1.C.${parsed.value}',
        QrKind.unknown => trimmed,
      };

      await context.read<FeedingSpotProvider>().openSession(
        normalizedToken,
        expectedSpotId: widget.expectedSpotId,
        catId: widget.initialCatId,
      );
      _scanCooldown.reset();
      if (_cameraEnabled) await _controller.stop();
      if (mounted) context.pushReplacement('/feeding/record');
    } catch (e) {
      if (fromCamera) {
        _scanCooldown.recordFailure(trimmed);
      }
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Bad state: ', '');
          _busy = false;
        });
      }
    }
  }

  Future<void> _openAppSettings() async {
    try {
      final opened = await Geolocator.openAppSettings();
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Buka Pengaturan perangkat lalu izinkan akses Kamera untuk Meowtopia.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Gunakan input kode manual spot bila pengaturan tidak bisa dibuka otomatis.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _retryCamera() async {
    _scanCooldown.reset();
    setState(() {
      _error = null;
      _cameraEnabled = true;
    });
    try {
      await _controller.start();
    } catch (_) {}
  }

  Future<void> _manualInput() async {
    final token = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualSpotCodeDialog(),
    );
    if (token != null && mounted) {
      _scanCooldown.reset();
      await _openToken(token, fromCamera: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedingSpotProvider>();
    final selected = widget.expectedSpotId == null
        ? null
        : provider.spotById(widget.expectedSpotId!);
    final screenH = MediaQuery.sizeOf(context).height;
    final viewportHeight = (screenH * 0.52).clamp(300.0, 460.0);

    return MeowPage(
      title: 'Pindai QR Spot',
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 8, bottom: 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: viewportHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _cameraEnabled
                        ? MobileScanner(
                            controller: _controller,
                            onDetect: (capture) {
                              if (capture.barcodes.isNotEmpty) {
                                final value = capture.barcodes.first.rawValue;
                                if (value != null) {
                                  _openToken(value, fromCamera: true);
                                }
                              }
                            },
                            errorBuilder: (context, error, child) {
                              final info = describeCameraScannerError(
                                error.errorCode,
                              );
                              return Container(
                                color: const Color(0xFF231914),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.no_photography_outlined,
                                      color: MeowStyle.peach,
                                      size: 38,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      info.title,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      info.message,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFE8DED4),
                                        fontSize: 12.5,
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        if (info.showOpenSettings)
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.white,
                                              side: const BorderSide(
                                                color: MeowStyle.peach,
                                              ),
                                            ),
                                            onPressed: _openAppSettings,
                                            icon: const Icon(
                                              Icons.settings_outlined,
                                              size: 17,
                                            ),
                                            label: const Text(
                                              'Buka Pengaturan',
                                            ),
                                          ),
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor: MeowStyle.peach,
                                          ),
                                          onPressed: _busy
                                              ? null
                                              : _retryCamera,
                                          icon: const Icon(
                                            Icons.refresh_rounded,
                                            size: 17,
                                          ),
                                          label: const Text('Coba Lagi'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          )
                        : Material(
                            color: const Color(0xFF231914),
                            child: InkWell(
                              onTap: _busy
                                  ? null
                                  : () => setState(() => _cameraEnabled = true),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        color: MeowStyle.orange.withValues(
                                          alpha: 0.18,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.qr_code_scanner_rounded,
                                        size: 34,
                                        color: MeowStyle.peach,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const Text(
                                      'Ketuk untuk membuka kamera',
                                      style: TextStyle(
                                        color: Color(0xFFEAE0D6),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (_cameraEnabled)
                    IgnorePointer(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(44, 54, 44, 62),
                        child: CustomPaint(
                          painter: _ScanFramePainter(),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  if (_cameraEnabled)
                    Positioned(
                      top: 14,
                      right: 14,
                      child: IconButton.filled(
                        tooltip: _torch ? 'Matikan flash' : 'Nyalakan flash',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.52),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(44, 44),
                        ),
                        onPressed: () async {
                          try {
                            await _controller.toggleTorch();
                            if (mounted) setState(() => _torch = !_torch);
                          } catch (_) {
                            if (mounted) {
                              setState(
                                () => _error =
                                    'Flash tidak tersedia di perangkat ini.',
                              );
                            }
                          }
                        },
                        icon: Icon(
                          _torch
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                  if (_cameraEnabled)
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 84,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0xB31B130E),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: IgnorePointer(
                      child: Text(
                        selected == null
                            ? 'Arahkan ke QR di spot pakan'
                            : 'Pindai QR ${selected.name}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (_busy)
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Colors.black54,
                        child: LoadingIndicator(
                          message: 'Memeriksa QR spot',
                          onDark: true,
                          compact: true,
                          size: 124,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            FeedingError(_error!),
          ],
          const SizedBox(height: 14),
          if (!_cameraEnabled) ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: MeowStyle.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(double.infinity, 48),
                shape: const StadiumBorder(),
              ),
              onPressed: _busy
                  ? null
                  : () => setState(() => _cameraEnabled = true),
              icon: const Icon(Icons.camera_alt_outlined, size: 19),
              label: const Text('Aktifkan Kamera'),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: MeowStyle.ink,
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFEBE2D7)),
              minimumSize: const Size(double.infinity, 48),
              shape: const StadiumBorder(),
            ),
            onPressed: _busy ? null : _manualInput,
            icon: const Icon(
              Icons.pin_outlined,
              color: MeowStyle.orangeDark,
              size: 19,
            ),
            label: const Text('Input kode manual spot'),
          ),
          if (provider.isDemo) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => _openToken(selected?.qrToken ?? 'MTP1.S.SPOT-TULT-01'),
              icon: const Icon(Icons.science_outlined, size: 18),
              label: const Text('Coba QR contoh'),
            ),
          ],
        ],
      ),
    );
  }
}

class FeedingError extends StatelessWidget {
  const FeedingError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFECEA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: MeowStyle.danger,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: MeowStyle.danger,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = MeowStyle.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    const length = 26.0;
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      final sx = corner.dx < size.width / 2 ? 1.0 : -1.0;
      final sy = corner.dy < size.height / 2 ? 1.0 : -1.0;
      canvas.drawLine(corner, corner.translate(sx * length, 0), paint);
      canvas.drawLine(corner, corner.translate(0, sy * length), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ManualSpotCodeDialog extends StatefulWidget {
  const _ManualSpotCodeDialog();

  @override
  State<_ManualSpotCodeDialog> createState() => _ManualSpotCodeDialogState();
}

class _ManualSpotCodeDialogState extends State<_ManualSpotCodeDialog> {
  final TextEditingController _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFFFFBF7),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text(
        'Input Kode Manual Spot',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: MeowStyle.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Ketik kode yang tertera di poster spot pakan (contoh: SPOT-TULT-01).',
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: MeowStyle.brown,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _input,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              labelText: 'Kode spot',
              hintText: 'Contoh: SPOT-TULT-01',
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFEBE2D7)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: MeowStyle.orange,
                  width: 1.4,
                ),
              ),
            ),
            onSubmitted: (value) => Navigator.pop(context, value),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: MeowStyle.orange,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: const StadiumBorder(),
          ),
          onPressed: () => Navigator.pop(context, _input.text),
          child: const Text('Gunakan Kode'),
        ),
      ],
    );
  }
}
