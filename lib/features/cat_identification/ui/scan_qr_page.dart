import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/scanner/qr_parser.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../cat/logic/cat_provider.dart';
import '../../feeding_spot/logic/feeding_spot_provider.dart';
import '../logic/identification_provider.dart';

class ScanQrPage extends StatefulWidget {
  const ScanQrPage({super.key});

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage> with WidgetsBindingObserver {
  late MobileScannerController _controller;
  int _scannerKey = 0;
  bool _cameraEnabled = false;
  bool _restarting = false;
  bool _autoRetriedLock = false;
  bool _processing = false;
  bool _active = true;
  bool _torch = false;
  String? _error;
  String? _lastFailedToken;
  DateTime? _lastFailedAt;

  MobileScannerController _createController() => MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  @override
  void initState() {
    super.initState();
    _controller = _createController();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_active != active && _cameraEnabled && !_restarting) {
      if (active && !_processing) {
        if (_controller.value.error != null) {
          _restartCamera();
        } else if (_controller.value.isInitialized &&
            !_controller.value.isRunning &&
            !_controller.value.isStarting) {
          _controller.start();
        }
      } else if (!active &&
          _controller.value.isRunning &&
          !_controller.value.isStarting) {
        _controller.stop();
      }
    }
    _active = active;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_cameraEnabled || _restarting) return;
    if (state == AppLifecycleState.paused) {
      if (_controller.value.isRunning && !_controller.value.isStarting) {
        _controller.stop();
      }
      return;
    }
    if (state == AppLifecycleState.resumed && _active && !_processing) {
      if (_controller.value.isStarting) return;
      if (_controller.value.error != null) {
        _restartCamera();
      } else if (_controller.value.isInitialized && !_controller.value.isRunning) {
        _controller.start();
      }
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

  Future<void> _restartCamera() async {
    if (_restarting) return;
    _restarting = true;
    _lastFailedToken = null;
    _lastFailedAt = null;
    final oldController = _controller;
    if (mounted) {
      setState(() {
        _cameraEnabled = false;
        _torch = false;
        _error = null;
      });
    }
    try {
      await oldController.dispose();
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) {
      _restarting = false;
      return;
    }
    _controller = _createController();
    _scannerKey++;
    _restarting = false;
    setState(() => _cameraEnabled = true);
  }

  Future<void> _activateCamera() async {
    if (_processing || _restarting) return;
    _lastFailedToken = null;
    _lastFailedAt = null;
    _autoRetriedLock = false;
    if (_cameraEnabled || _controller.value.error != null) {
      await _restartCamera();
      return;
    }
    setState(() {
      _cameraEnabled = true;
      _error = null;
    });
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
    } catch (_) {}
  }

  bool _isLikelySpotCode(String token, QrPayload parsed) {
    final upper = token.toUpperCase();
    return parsed.kind == QrKind.spot ||
        upper.startsWith('SPOT-') ||
        upper.startsWith('SPOT:') ||
        upper.startsWith('FS-');
  }

  Future<void> _openSpotScanner(String token, {bool stopCamera = true}) async {
    _lastFailedToken = null;
    _lastFailedAt = null;
    setState(() {
      _processing = true;
      _error = null;
    });
    if (stopCamera && _cameraEnabled && _controller.value.isRunning) {
      await _controller.stop();
    }
    if (!mounted) return;
    try {
      final parsed = parseQr(token);
      final normalizedToken = switch (parsed.kind) {
        QrKind.spot => 'MTP1.S.${parsed.value}',
        QrKind.cat => 'MTP1.C.${parsed.value}',
        QrKind.unknown => token.trim(),
      };
      await context.read<FeedingSpotProvider>().openSession(normalizedToken);
      if (!mounted) return;
      setState(() => _processing = false);
      await context.push('/feeding/record');
    } catch (e) {
      _lastFailedToken = token;
      _lastFailedAt = DateTime.now();
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Bad state: ', '');
          _processing = false;
        });
      }
    } finally {
      if (mounted) {
        if (_processing) {
          setState(() => _processing = false);
        }
        if (_cameraEnabled &&
            _active &&
            !_controller.value.isRunning &&
            !_controller.value.isStarting) {
          _controller.start();
        }
      }
    }
  }

  Future<void> _identify(String rawToken, {bool fromCamera = false}) async {
    final token = rawToken.trim();
    if (_processing || token.isEmpty) return;
    if (fromCamera && _isInCooldown(token)) return;

    final parsed = parseQr(token);
    if (_isLikelySpotCode(token, parsed)) {
      await _openSpotScanner(token);
      return;
    }

    setState(() {
      _processing = true;
      _error = null;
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

    if (provider.errorCode == 'QR_WRONG_TYPE') {
      await _openSpotScanner(token, stopCamera: false);
      return;
    }

    if (fromCamera) {
      _lastFailedToken = token;
      _lastFailedAt = DateTime.now();
    }
    final errorMessage = switch (provider.errorCode) {
      'UNAUTHENTICATED' =>
        'Silakan masuk ke akun terlebih dahulu untuk memindai QR.',
      'QR_INVALID' =>
        'Kode QR atau kode manual tidak terdaftar. Periksa kembali kode kucing atau spot pakan.',
      _ =>
        provider.errorMessage ?? 'Kode belum dapat dikenali. Silakan coba lagi.',
    };
    setState(() {
      _error = errorMessage;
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
        title: const Text('Masukkan Kode Manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ketik kode yang tertera di kalung kucing atau spot pakan.',
              style: TextStyle(fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: input,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode kucing atau spot',
                hintText: 'Contoh: CAT001 atau SPOT-TULT-01',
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
            'Pindai QR',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
              color: MeowStyle.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Arahkan kamera ke QR kalung kucing atau spot pakan.',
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
                            key: ValueKey(_scannerKey),
                            controller: _controller,
                            onDetect: (capture) {
                              if (capture.barcodes.isNotEmpty) {
                                final token = capture.barcodes.first.rawValue;
                                if (token != null) {
                                  _identify(token, fromCamera: true);
                                }
                              }
                            },
                            errorBuilder: (context, error) {
                              if ((error.errorCode ==
                                          MobileScannerErrorCode
                                              .controllerAlreadyInitialized ||
                                      error.errorCode ==
                                          MobileScannerErrorCode
                                              .controllerInitializing) &&
                                  !_autoRetriedLock) {
                                _autoRetriedLock = true;
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  if (mounted) _restartCamera();
                                });
                                return const ColoredBox(
                                  color: Color(0xFF1F2430),
                                  child: Center(
                                    child: LoadingIndicator(
                                      message: 'Menyiapkan kamera',
                                      onDark: true,
                                      compact: true,
                                    ),
                                  ),
                                );
                              }
                              final denied =
                                  error.errorCode ==
                                  MobileScannerErrorCode.permissionDenied;
                              return Container(
                                color: const Color(0xFF1F2430),
                                alignment: Alignment.center,
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.no_photography_outlined,
                                      color: MeowStyle.peach,
                                      size: 36,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      denied
                                          ? 'Izin Kamera Belum Aktif'
                                          : 'Kamera Belum Dapat Dibuka',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      denied
                                          ? 'Izinkan akses kamera saat diminta atau aktifkan di Pengaturan perangkat.'
                                          : 'Coba muat ulang kamera atau gunakan input kode manual di bawah.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFE8DED4),
                                        fontSize: 12.5,
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: MeowStyle.orange,
                                            foregroundColor: Colors.white,
                                          ),
                                          onPressed: _processing
                                              ? null
                                              : _restartCamera,
                                          icon: const Icon(
                                            Icons.refresh_rounded,
                                            size: 17,
                                          ),
                                          label: Text(
                                            denied
                                                ? 'Izinkan Kamera'
                                                : 'Coba Lagi',
                                          ),
                                        ),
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
                                          label: const Text('Buka Pengaturan'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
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
                          message: 'Memverifikasi kode',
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
                  ],
                ),
              ),
            ),
          ],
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
