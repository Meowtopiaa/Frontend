import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/scanner/qr_parser.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../cat/logic/cat_provider.dart';
import '../logic/identification_provider.dart';

class ScanQrPage extends StatefulWidget {
  const ScanQrPage({super.key});

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage> with WidgetsBindingObserver {
  final _controller = MobileScannerController(
    formats: [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _cameraEnabled = false;
  bool _processing = false;
  bool _active = true;
  bool _torch = false;
  String? _error;
  String? _detectedSpotToken;
  String? _lastFailedToken;
  DateTime? _lastFailedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_active != active && _cameraEnabled) {
      if (active && !_processing) {
        _controller.start();
      } else {
        _controller.stop();
      }
    }
    _active = active;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_cameraEnabled) return;
    if (state == AppLifecycleState.inactive) _controller.stop();
    if (state == AppLifecycleState.resumed && _active && !_processing) {
      _controller.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  bool _isInCooldown(String token) {
    if (_lastFailedToken != token || _lastFailedAt == null) return false;
    return DateTime.now().difference(_lastFailedAt!) <
        const Duration(milliseconds: 2500);
  }

  void _activateCamera() {
    _lastFailedToken = null;
    _lastFailedAt = null;
    if (_cameraEnabled) _controller.start();
    setState(() {
      _cameraEnabled = true;
      _error = null;
      _detectedSpotToken = null;
    });
  }

  Future<void> _identify(String rawToken, {bool fromCamera = false}) async {
    final token = rawToken.trim();
    if (_processing || token.isEmpty) return;
    if (fromCamera && _isInCooldown(token)) return;

    final parsed = parseQr(token);
    if (parsed.kind == QrKind.spot ||
        token.toUpperCase().startsWith('SPOT-') ||
        token.toUpperCase().startsWith('SPOT:')) {
      if (fromCamera) {
        _lastFailedToken = token;
        _lastFailedAt = DateTime.now();
      }
      setState(() {
        _detectedSpotToken = token;
        _error =
            'QR ini milik spot pakan, bukan kalung kucing.';
      });
      return;
    }

    setState(() {
      _processing = true;
      _error = null;
      _detectedSpotToken = null;
    });
    if (_cameraEnabled) await _controller.stop();
    if (!mounted) return;

    final provider = context.read<IdentificationProvider>();
    final success = await provider.identifyByQr(token);
    if (!mounted) return;

    if (success && provider.matchedCat != null) {
      _lastFailedToken = null;
      _lastFailedAt = null;
      final cat = provider.matchedCat!;
      context.read<CatProvider>().setSelectedCat(cat);
      setState(() => _processing = false);
      await context.push('/cats/${cat.id}');
      if (mounted && _cameraEnabled && _active) {
        _controller.start();
      }
      return;
    }

    if (fromCamera) {
      _lastFailedToken = token;
      _lastFailedAt = DateTime.now();
    }
    setState(() {
      _detectedSpotToken = provider.errorCode == 'QR_WRONG_TYPE' ? token : null;
      _error =
          provider.errorMessage ??
          'Kucing belum dapat dikenali. Silakan coba lagi.';
      _processing = false;
    });
    if (_cameraEnabled && _active) {
      _controller.start();
    }
  }

  Future<void> _manualInput() async {
    final input = TextEditingController();
    final token = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Masukkan Kode Kalung'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ketik kode yang tertera di kalung kucing.',
              style: TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: input,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode kalung',
                hintText: 'Contoh: CAT-001',
              ),
              onSubmitted: (value) => Navigator.pop(dialog, value),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, input.text),
            child: const Text('Cari'),
          ),
        ],
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 300), input.dispose);
    if (token != null && mounted) await _identify(token, fromCamera: false);
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final viewportHeight = (screenH * 0.44).clamp(260.0, 380.0);

    return MeowPage(
      back: false,
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 16, bottom: 28),
        children: [
          const Text(
            'Pindai QR Kalung',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
              color: MeowStyle.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Arahkan kamera ke QR di kalung untuk membuka profil kucing.',
            style: TextStyle(fontSize: 13, color: MeowStyle.brown),
          ),
          const SizedBox(height: 18),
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
                                final token = capture.barcodes.first.rawValue;
                                if (token != null) {
                                  _identify(token, fromCamera: true);
                                }
                              }
                            },
                            errorBuilder: (context, error, child) => const Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'Kamera belum dapat dibuka. Izinkan akses kamera atau masukkan kode manual.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Material(
                            color: const Color(0xFF1F2430),
                            child: InkWell(
                              onTap: _processing ? null : _activateCamera,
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
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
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
                        padding: const EdgeInsets.all(42),
                        child: CustomPaint(
                          painter: _CatScanFramePainter(),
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
                          } catch (_) {}
                        },
                        icon: Icon(
                          _torch
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          size: 20,
                        ),
                      ),
                    ),
                  if (_processing)
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Colors.black54,
                        child: LoadingIndicator(
                          message: 'Mengenali kucing',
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
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 310;
              final cameraBtn = FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: MeowStyle.orange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _processing ? null : _activateCamera,
                icon: const Icon(Icons.camera_alt_outlined, size: 19),
                label: Text(
                  _cameraEnabled ? 'Pindai Ulang' : 'Aktifkan Kamera',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              final manualBtn = OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: MeowStyle.ink,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFE7D3C2)),
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _processing ? null : _manualInput,
                icon: const Icon(Icons.keyboard_alt_outlined, size: 19),
                label: const Text(
                  'Kode Manual',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cameraBtn,
                    const SizedBox(height: 8),
                    manualBtn,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: cameraBtn),
                  const SizedBox(width: 10),
                  manualBtn,
                ],
              );
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFECEA),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                            _error!,
                            style: const TextStyle(
                              color: MeowStyle.danger,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_detectedSpotToken != null) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: MeowStyle.orangeDark,
                          ),
                          onPressed: () {
                            final spotToken = _detectedSpotToken!;
                            context.push(
                              '/feeding/scan?qr_token=${Uri.encodeQueryComponent(spotToken)}',
                            );
                          },
                          icon: const Icon(Icons.rice_bowl_rounded, size: 16),
                          label: const Text('Buka di Pemindai Spot'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          CatSurfaceCard(
            radius: 18,
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kucing tidak pakai kalung?',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 260;
                    final photoBtn = OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MeowStyle.ink,
                        side: const BorderSide(color: Color(0xFFEEDFD3)),
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.push('/identify/photo'),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text(
                        'Lewat Foto',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                    final traitBtn = OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MeowStyle.ink,
                        side: const BorderSide(color: Color(0xFFEEDFD3)),
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => context.push('/identify/question'),
                      icon: const Icon(Icons.checklist_rounded, size: 18),
                      label: const Text(
                        'Ciri Fisik',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                    if (narrow) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          photoBtn,
                          const SizedBox(height: 8),
                          traitBtn,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: photoBtn),
                        const SizedBox(width: 10),
                        Expanded(child: traitBtn),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CatScanFramePainter extends CustomPainter {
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
