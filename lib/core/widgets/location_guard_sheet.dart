import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../features/feeding_spot/logic/feeding_spot_provider.dart';
import '../theme/meow_style.dart';
import 'cat_companion_widget.dart';

enum LocationAccessStatus {
  granted,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
}

typedef LocationStatusChecker = Future<LocationAccessStatus> Function();
typedef LocationActionHandler = Future<LocationAccessStatus> Function(
  LocationAccessStatus currentStatus,
);

/// Mengecek status layanan lokasi dan izin lokasi secara lokal di perangkat.
/// Koordinat GPS tidak pernah dikirim atau disimpan ke server.
Future<LocationAccessStatus> defaultCheckLocationStatus() async {
  try {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAccessStatus.serviceDisabled;
    }
    final permission = await Geolocator.checkPermission();
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse =>
        LocationAccessStatus.granted,
      LocationPermission.deniedForever =>
        LocationAccessStatus.permissionDeniedForever,
      _ => LocationAccessStatus.permissionDenied,
    };
  } on MissingPluginException {
    // Dalam environment unit/widget test tanpa plugin platform, jangan menggantung.
    return LocationAccessStatus.granted;
  } catch (_) {
    return LocationAccessStatus.permissionDenied;
  }
}

/// Menjalankan tindakan untuk mengaktifkan layanan atau izin lokasi sesuai statusnya.
Future<LocationAccessStatus> defaultRequestLocationAccess(
  LocationAccessStatus status,
) async {
  try {
    if (status == LocationAccessStatus.serviceDisabled) {
      if (!kIsWeb) {
        await Geolocator.openLocationSettings();
      } else {
        await Geolocator.requestPermission();
      }
      return await defaultCheckLocationStatus();
    }
    if (status == LocationAccessStatus.permissionDeniedForever) {
      if (!kIsWeb) {
        await Geolocator.openAppSettings();
      }
      return await defaultCheckLocationStatus();
    }
    final requested = await Geolocator.requestPermission();
    if (requested == LocationPermission.always ||
        requested == LocationPermission.whileInUse) {
      final enabled = await Geolocator.isLocationServiceEnabled();
      return enabled
          ? LocationAccessStatus.granted
          : LocationAccessStatus.serviceDisabled;
    }
    if (requested == LocationPermission.deniedForever) {
      return LocationAccessStatus.permissionDeniedForever;
    }
    return LocationAccessStatus.permissionDenied;
  } on MissingPluginException {
    return LocationAccessStatus.granted;
  } catch (_) {
    return defaultCheckLocationStatus();
  }
}

/// Wrapper yang memastikan Modal Bottom Sheet wajib lokasi selalu tampil
/// dan tidak bisa ditutup sampai pengguna benar-benar mengaktifkan lokasi.
class LocationGuardHost extends StatefulWidget {
  const LocationGuardHost({
    super.key,
    required this.child,
    this.checkStatus = defaultCheckLocationStatus,
    this.requestAccess = defaultRequestLocationAccess,
    this.onLocationGranted,
  });

  final Widget child;
  final LocationStatusChecker checkStatus;
  final LocationActionHandler requestAccess;
  final VoidCallback? onLocationGranted;

  @override
  State<LocationGuardHost> createState() => _LocationGuardHostState();
}

class _LocationGuardHostState extends State<LocationGuardHost>
    with WidgetsBindingObserver {
  bool _sheetOpen = false;
  bool _checking = false;
  final ValueNotifier<LocationAccessStatus> _statusNotifier =
      ValueNotifier<LocationAccessStatus>(LocationAccessStatus.granted);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _verifyLocation();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statusNotifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verifyLocation();
    }
  }

  Future<void> _verifyLocation() async {
    if (_checking || !mounted) return;
    _checking = true;
    try {
      final status = await widget.checkStatus();
      if (!mounted) return;
      _statusNotifier.value = status;
      if (status != LocationAccessStatus.granted && !_sheetOpen) {
        _openPersistentSheet();
      } else if (status == LocationAccessStatus.granted && _sheetOpen) {
        final nav = Navigator.of(context, rootNavigator: true);
        if (nav.canPop()) {
          nav.pop();
        }
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _openPersistentSheet() async {
    if (_sheetOpen || !mounted) return;
    _sheetOpen = true;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x991C1410),
      builder: (sheetContext) => LocationRequirementSheet(
        statusListenable: _statusNotifier,
        checkStatus: widget.checkStatus,
        requestAccess: widget.requestAccess,
        onGranted: () {
          if (Navigator.of(sheetContext).canPop()) {
            Navigator.of(sheetContext).pop();
          }
          widget.onLocationGranted?.call();
          _refreshNearbySpots();
        },
      ),
    );
    _sheetOpen = false;

    // Pengaman ganda: jika sheet tertutup karena alasan apa pun padahal lokasi masih mati,
    // tampilkan kembali segera agar tidak pernah hilang sebelum lokasi aktif.
    if (mounted) {
      final recheck = await widget.checkStatus();
      if (mounted && recheck != LocationAccessStatus.granted) {
        _statusNotifier.value = recheck;
        _openPersistentSheet();
      }
    }
  }

  void _refreshNearbySpots() {
    if (!mounted) return;
    try {
      context.read<FeedingSpotProvider>().fetchSpots(refresh: true);
    } catch (_) {
      // Provider opsional saat dipakai terpisah di pengujian widget.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Modal Bottom Sheet persisten untuk meminta aktivasi lokasi pengguna.
class LocationRequirementSheet extends StatefulWidget {
  const LocationRequirementSheet({
    super.key,
    required this.statusListenable,
    required this.checkStatus,
    required this.requestAccess,
    required this.onGranted,
  });

  final ValueNotifier<LocationAccessStatus> statusListenable;
  final LocationStatusChecker checkStatus;
  final LocationActionHandler requestAccess;
  final VoidCallback onGranted;

  @override
  State<LocationRequirementSheet> createState() =>
      _LocationRequirementSheetState();
}

class _LocationRequirementSheetState extends State<LocationRequirementSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _busy = false;
  String? _inlineFeedback;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handleActivate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _inlineFeedback = null;
    });
    try {
      final current = widget.statusListenable.value;
      final next = await widget.requestAccess(current);
      if (!mounted) return;
      widget.statusListenable.value = next;
      if (next == LocationAccessStatus.granted) {
        widget.onGranted();
        return;
      }
      setState(() {
        _inlineFeedback = _feedbackFor(next);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleRecheck() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _inlineFeedback = null;
    });
    try {
      final next = await widget.checkStatus();
      if (!mounted) return;
      widget.statusListenable.value = next;
      if (next == LocationAccessStatus.granted) {
        widget.onGranted();
        return;
      }
      setState(() {
        _inlineFeedback = _feedbackFor(next);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _feedbackFor(LocationAccessStatus status) => switch (status) {
    LocationAccessStatus.serviceDisabled =>
      'GPS perangkat masih mati. Nyalakan Lokasi di pengaturan lalu cek lagi.',
    LocationAccessStatus.permissionDeniedForever =>
      'Izin lokasi diblokir. Aktifkan izin Lokasi di pengaturan browser atau aplikasi.',
    LocationAccessStatus.permissionDenied =>
      'Izin lokasi belum diberikan. Ketuk tombol di atas lalu pilih Izinkan.',
    LocationAccessStatus.granted => '',
  };

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return PopScope(
      canPop: false,
      child: ValueListenableBuilder<LocationAccessStatus>(
        valueListenable: widget.statusListenable,
        builder: (context, status, _) {
          final isServiceOff = status == LocationAccessStatus.serviceDisabled;
          final isForeverDenied =
              status == LocationAccessStatus.permissionDeniedForever;
          final primaryLabel = isServiceOff
              ? 'Nyalakan Layanan Lokasi'
              : isForeverDenied
              ? 'Buka Pengaturan Lokasi'
              : 'Aktifkan Lokasi Sekarang';

          return SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  padding: EdgeInsets.fromLTRB(22, 22, 22, 18 + bottomInset * 0.25),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBF7),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFFF3DEC9),
                      width: 1.2,
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Visual Oyen mencari lokasi dengan gelombang pin halus
                        SizedBox(
                          width: 112,
                          height: 100,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (!reduceMotion)
                                AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, _) {
                                    final v = _pulseController.value;
                                    return Container(
                                      width: 58 + v * 46,
                                      height: 58 + v * 46,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: MeowStyle.orange.withValues(
                                          alpha: (1 - v) * 0.18,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                Container(
                                  width: 86,
                                  height: 86,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFFFFEFE2),
                                  ),
                                  child: const Center(
                                    child: InteractiveCatCompanion(
                                      size: 80,
                                      circular: true,
                                      mood: CatCompanionMood.looking,
                                    ),
                                  ),
                                ),
                              Positioned(
                                right: 8,
                                top: 6,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: MeowStyle.orange,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.location_on_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Aktifkan Lokasi Dulu, Yuk',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: MeowStyle.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isServiceOff
                              ? 'Oyen butuh layanan lokasi aktif supaya bisa mengurutkan spot pakan terdekat di sekitar kampus.'
                              : 'Lokasi hanya dipakai di perangkatmu untuk mencari spot pakan terdekat dan peta kampus, tidak dikirim ke server.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: MeowStyle.brown,
                            height: 1.5,
                          ),
                        ),
                        if (_inlineFeedback != null &&
                            _inlineFeedback!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFECEA),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _inlineFeedback!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: MeowStyle.danger,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: MeowStyle.orange,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: _busy ? null : _handleActivate,
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    isServiceOff || isForeverDenied
                                        ? Icons.settings_rounded
                                        : Icons.my_location_rounded,
                                    size: 20,
                                  ),
                            label: Text(primaryLabel),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: MeowStyle.orangeDark,
                              minimumSize: const Size(double.infinity, 44),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _busy ? null : _handleRecheck,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text(
                              'Saya Sudah Mengaktifkan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
