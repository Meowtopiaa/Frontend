import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/feeding_session.dart';

class CaptureEvidencePage extends StatefulWidget {
  const CaptureEvidencePage({super.key});
  @override
  State<CaptureEvidencePage> createState() => _CaptureEvidencePageState();
}

class _CaptureEvidencePageState extends State<CaptureEvidencePage>
    with WidgetsBindingObserver {
  final _picker = ImagePicker();
  CameraController? _camera;
  Future<void>? _disposeFuture;
  String? _error;
  bool _initializing = false;
  bool _capturing = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _disposeCamera() async {
    final previous = _camera;
    _camera = null;
    if (previous != null) {
      final task = previous.dispose().catchError((_) {});
      _disposeFuture = task;
      await task;
      if (_disposeFuture == task) _disposeFuture = null;
    }
  }

  Future<void> _initialize() async {
    final generation = ++_generation;
    _initializing = true;
    if (mounted) setState(() => _error = null);
    await _disposeFuture;
    await _disposeCamera();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted || generation != _generation) {
      _initializing = false;
      return;
    }

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('Kamera tidak ditemukan pada perangkat ini.');
      }
      if (!mounted || generation != _generation) return;
      final device = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        device,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted || generation != _generation) {
        await controller.dispose().catchError((_) {});
        return;
      }
      _camera = controller;
      setState(() => _error = null);
    } on CameraException catch (e) {
      await controller?.dispose().catchError((_) {});
      if (mounted && generation == _generation) {
        final denied = e.code.toLowerCase().contains('denied') ||
            e.code.toLowerCase().contains('permission');
        setState(
          () => _error = denied
              ? 'Izin kamera belum aktif. Aktifkan di Pengaturan atau buka kamera perangkat langsung.'
              : 'Pratinjau kamera gagal dimuat. Coba lagi atau buka kamera perangkat langsung.',
        );
      }
    } catch (_) {
      await controller?.dispose().catchError((_) {});
      if (mounted && generation == _generation) {
        setState(
          () => _error =
              'Pratinjau kamera gagal dimuat. Coba lagi atau buka kamera perangkat langsung.',
        );
      }
    } finally {
      if (generation == _generation) {
        _initializing = false;
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Jangan dispose saat inactive karena dialog izin Android memicu inactive di tengah initialize().
    if (state == AppLifecycleState.paused) {
      if (!_initializing && !_capturing && _camera != null) {
        _generation++;
        _disposeCamera();
        if (mounted) setState(() {});
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_camera == null && !_initializing && !_capturing) {
        _initialize();
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_capturing || !(_camera?.value.isInitialized ?? false)) return;
    setState(() => _capturing = true);
    try {
      final file = await _camera!.takePicture();
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw StateError(
          'Foto melebihi batas 5 MB. Ambil ulang dengan pencahayaan standar.',
        );
      }
      if (mounted) {
        Navigator.pop(
          context,
          FeedingEvidence(bytes: bytes, capturedAt: DateTime.now()),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is StateError
              ? e.message
              : 'Foto belum berhasil diambil. Coba ambil ulang.';
          _capturing = false;
        });
      }
    }
  }

  /// Fallback resmi hanya ke kamera perangkat (tanpa galeri) bila pratinjau CameraX gagal.
  Future<void> _captureWithSystemCamera() async {
    if (_capturing) return;
    setState(() {
      _capturing = true;
      _error = null;
    });
    _generation++;
    await _disposeCamera();
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        maxWidth: 1920,
        imageQuality: 85,
      );
      if (file == null) {
        if (mounted) {
          setState(() => _capturing = false);
          _initialize();
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw StateError(
          'Foto melebihi batas 5 MB. Ambil ulang dengan jarak normal.',
        );
      }
      if (mounted) {
        Navigator.pop(
          context,
          FeedingEvidence(bytes: bytes, capturedAt: DateTime.now()),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _capturing = false;
          _error = e is StateError
              ? e.message
              : 'Kamera perangkat tidak dapat dibuka. Pastikan izin kamera aktif di Pengaturan.';
        });
      }
    }
  }

  Future<void> _openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final ready = _camera?.value.isInitialized == true;
    return MeowPage(
      title: 'Ambil Bukti Foto',
      bottom: MeowButton(
        label: ready ? 'Ambil foto' : 'Buka Kamera Perangkat',
        icon: Icons.camera_alt_rounded,
        busy: _capturing,
        onPressed: _capturing
            ? null
            : (ready ? _capture : _captureWithSystemCamera),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Arahkan kamera ke mangkuk yang sudah terisi pakan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: MeowStyle.brown, fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  color: const Color(0xFF231914),
                  alignment: Alignment.center,
                  width: double.infinity,
                  child: ready
                      ? CameraPreview(_camera!)
                      : _error == null
                      ? const LoadingIndicator(onDark: true)
                      : Padding(
                          padding: const EdgeInsets.all(24),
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
                                _error!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  height: 1.55,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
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
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: MeowStyle.peach,
                                    ),
                                    onPressed: _initialize,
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
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
