import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/scanner/qr_parser.dart';
import '../../../core/theme/meow_style.dart';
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
            'QR ini milik titik pakan (feeding spot), bukan QR kalung kucing.';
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
        title: const Text('Input Kode Kalung Kucing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan kode alfanumerik yang tercetak pada kalung kucing atau token QR resmi (MTP1.C.*).',
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: input,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode kalung / Token QR',
                hintText: 'Contoh: CAT-001 atau MTP1.C.…',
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
            child: const Text('Kenali kucing'),
          ),
        ],
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 300), input.dispose);
    if (token != null && mounted) await _identify(token, fromCamera: false);
  }

  @override
  Widget build(BuildContext context) => MeowPage(
    back: false,
    child: ListView(
      padding: MeowPage.scrollPadding(context, top: 20, bottom: 28),
      children: [
        const Text(
          'Kenali Kucing',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w700,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Pindai QR kalung resmi untuk membuka profil lengkap kucing kampus.',
          style: TextStyle(fontSize: 13, color: MeowStyle.brown),
        ),
        const SizedBox(height: 22),
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: AspectRatio(
            aspectRatio: 1,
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
                                'Kamera belum tersedia. Izinkan akses kamera atau masukkan kode kalung manual.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ),
                        )
                      : const ColoredBox(color: MeowStyle.slate),
                ),
                if (!_cameraEnabled)
                  const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 68,
                          color: MeowStyle.peach,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'QR di kalung kucing',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Format resmi MTP1.C.* atau kode manual kalung.',
                          style: TextStyle(color: Colors.white70, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                if (_cameraEnabled)
                  IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.all(48),
                      child: CustomPaint(
                        painter: _CatScanFramePainter(),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                Positioned(
                  top: 16,
                  left: 16,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      MeowPill(
                        _processing
                            ? 'MEMERIKSA QR…'
                            : _cameraEnabled
                            ? 'SIAP MEMINDAI'
                            : 'PINDAI KUCING',
                        color: MeowStyle.orange,
                        foreground: Colors.white,
                        icon: Icons.pets_rounded,
                      ),
                      if (_cameraEnabled)
                        IconButton.filled(
                          tooltip: _torch ? 'Matikan flash' : 'Nyalakan flash',
                          style: IconButton.styleFrom(
                            backgroundColor: MeowStyle.slate.withValues(
                              alpha: 0.85,
                            ),
                            foregroundColor: MeowStyle.peach,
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
                            size: 19,
                          ),
                        ),
                    ],
                  ),
                ),
                if (_processing)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black54,
                      child: LoadingIndicator(
                        message: 'Mengenali kucing...',
                        onDark: true,
                        compact: true,
                        size: 132,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        MeowButton(
          label: _cameraEnabled ? 'Pindai ulang' : 'Aktifkan kamera',
          icon: Icons.qr_code_scanner_rounded,
          onPressed: _processing
              ? null
              : () {
                  _lastFailedToken = null;
                  _lastFailedAt = null;
                  if (_cameraEnabled) _controller.start();
                  setState(() {
                    _cameraEnabled = true;
                    _error = null;
                    _detectedSpotToken = null;
                  });
                },
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _processing ? null : _manualInput,
          icon: const Icon(Icons.keyboard_alt_outlined),
          label: const Text('Masukkan kode kalung manual'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFE9E8),
                borderRadius: BorderRadius.circular(16),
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
                            height: 1.5,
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
                        icon: const Icon(Icons.restaurant_rounded, size: 16),
                        label: const Text('Buka di Pemindai Spot Makan'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle(
                'Kalung tidak terbaca?',
                icon: Icons.pets_outlined,
              ),
              const SizedBox(height: 10),
              const Text(
                'Coba foto kucing atau jawab pertanyaan tentang ciri fisiknya.',
                style: TextStyle(
                  color: MeowStyle.brown,
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 14),
              MeowButton(
                label: 'Kenali lewat foto',
                icon: Icons.photo_camera_outlined,
                secondary: true,
                onPressed: () => context.push('/identify/photo'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => context.push('/identify/question'),
                child: const Text('Jawab ciri fisik →'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CatScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = MeowStyle.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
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
