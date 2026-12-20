import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../../core/network/api_exception.dart';
import '../../approach_session/views/tame_splash_screen.dart';
import '../../cat_dex/data/models/cat_model.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimensions.dart';
import '../../logic/cat_hunter_provider.dart';
import '../../ui/cat_dex_page.dart';
import '../../widgets/app_header_bar.dart';
import '../../widgets/demo_debug_sheet.dart';
import '../../widgets/primary_button.dart';
import 'widgets/animal_welfare_card.dart';

class QrScanScreen extends StatefulWidget {
  final String? initialCatId;

  const QrScanScreen({super.key, this.initialCatId});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MobileScannerController _scannerController = MobileScannerController(
    formats: [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
    autoStart: false,
  );
  late AnimationController _scannerAnimController;
  late Animation<double> _scanLineAnimation;
  final TextEditingController _manualCodeController = TextEditingController();

  bool _cameraEnabled = false;
  bool _active = true;
  bool _isFlashOn = false;
  bool _isChecking = false;
  String? _selectedCatId;
  String? _lastFailedToken;
  DateTime? _lastFailedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final provider = context.read<CatHunterProvider>();
    final cats = provider.allCats;
    if (widget.initialCatId != null && cats.isNotEmpty) {
      _selectedCatId = provider.getCatById(widget.initialCatId!).id;
    } else if (cats.isNotEmpty) {
      _selectedCatId = cats.first.id;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      provider.loadAll();
    });

    _scannerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _scanLineAnimation = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(
        parent: _scannerAnimController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (_active != active && _cameraEnabled) {
      if (active && !_isChecking) {
        _scannerController.start();
      } else {
        _scannerController.stop();
      }
    }
    _active = active;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_cameraEnabled) return;
    if (state == AppLifecycleState.paused) {
      if (_scannerController.value.isRunning &&
          !_scannerController.value.isStarting) {
        _scannerController.stop();
      }
    } else if (state == AppLifecycleState.resumed &&
        _active &&
        !_isChecking &&
        !_scannerController.value.isRunning &&
        !_scannerController.value.isStarting) {
      _scannerController.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();
    _manualCodeController.dispose();
    _scannerAnimController.dispose();
    super.dispose();
  }

  bool _isInFailureCooldown(String token) {
    if (_lastFailedToken != token || _lastFailedAt == null) return false;
    return DateTime.now().difference(_lastFailedAt!) <
        const Duration(milliseconds: 2500);
  }

  Future<void> _toggleCamera() async {
    if (_cameraEnabled) {
      await _scannerController.stop();
      if (!mounted) return;
      setState(() {
        _cameraEnabled = false;
        _isFlashOn = false;
      });
    } else {
      setState(() => _cameraEnabled = true);
      try {
        await _scannerController.start();
      } catch (_) {
        // Error ditangani oleh errorBuilder MobileScanner.
      }
    }
  }

  Future<void> _toggleFlash() async {
    if (!_cameraEnabled) {
      _showErrorSnackBar('Aktifkan kamera terlebih dahulu untuk menyalakan flash.');
      return;
    }
    try {
      await _scannerController.toggleTorch();
      if (!mounted) return;
      setState(() => _isFlashOn = !_isFlashOn);
    } catch (_) {
      if (!mounted) return;
      _showErrorSnackBar('Flash tidak tersedia pada perangkat ini.');
    }
  }

  Future<void> _handleCameraQrDetected(String rawToken) async {
    final token = rawToken.trim();
    if (_isChecking || token.isEmpty || _isInFailureCooldown(token)) return;

    final provider = context.read<CatHunterProvider>();
    final matchedCat = provider.getCatByQr(token);
    if (mounted) {
      setState(() {
        _selectedCatId = matchedCat.id;
        _manualCodeController.text = token;
      });
    }
    await _handleScanDetected(
      matchedCat,
      overrideQrCode: token,
      fromCamera: true,
    );
  }

  Future<void> _handleScanDetected(
    CatModel selectedCat, {
    String? overrideQrCode,
    bool fromCamera = false,
  }) async {
    if (_isChecking) return;

    final provider = context.read<CatHunterProvider>();
    final manualInput = (overrideQrCode ?? _manualCodeController.text).trim();
    final codeToCheck = manualInput.isNotEmpty ? manualInput : selectedCat.qrHash;

    setState(() => _isChecking = true);
    if (_cameraEnabled) {
      await _scannerController.stop();
    }
    if (!mounted) return;

    try {
      final result = await provider.checkScan(
        selectedCat.id,
        qrCode: codeToCheck,
      );
      if (!mounted) return;

      if (!result.isAvailable) {
        if (fromCamera) {
          _lastFailedToken = codeToCheck;
          _lastFailedAt = DateTime.now();
        }
        _showErrorSnackBar(
          'Kucing ini sedang tidak berada di kampus atau sedang dalam perawatan.',
        );
        return;
      }

      if (!result.canScanToday) {
        if (fromCamera) {
          _lastFailedToken = codeToCheck;
          _lastFailedAt = DateTime.now();
        }
        _showAlreadyScannedDialog(result.cat);
        return;
      }

      _lastFailedToken = null;
      _lastFailedAt = null;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TameSplashScreen(catId: result.cat.id),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (fromCamera) {
        _lastFailedToken = codeToCheck;
        _lastFailedAt = DateTime.now();
      }
      _showErrorSnackBar(e.message);
    } catch (_) {
      if (!mounted) return;
      if (fromCamera) {
        _lastFailedToken = codeToCheck;
        _lastFailedAt = DateTime.now();
      }
      _showErrorSnackBar('Gagal memverifikasi QR kalung kucing. Coba lagi ya.');
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
        if (_cameraEnabled && _active) {
          _scannerController.start();
        }
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.missRed,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showAlreadyScannedDialog(CatModel cat) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.cardBg(dialogContext),
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusModal),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  cat.sadPoseAsset,
                  height: 150,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.pets_rounded,
                    size: 72,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Kamu sudah menyapa kucing ini hari ini, coba lagi besok!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(dialogContext),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Lihat Profil Kucing',
                  icon: Icons.menu_book_rounded,
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        // CatDexPage (bukan CatDexTabScreen langsung) agar
                        // sub-tab Peta Zona tetap tersedia setelah "Kunjungi".
                        builder: (_) => CatDexPage(
                          initialIndex: 0,
                          initialCatDexTab: 1,
                          openCatProfileId: cat.id,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCameraViewfinder() {
    return Container(
      height: 290,
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: _cameraEnabled
                  ? MobileScanner(
                      controller: _scannerController,
                      onDetect: (capture) {
                        if (capture.barcodes.isNotEmpty) {
                          final token = capture.barcodes.first.rawValue;
                          if (token != null) {
                            _handleCameraQrDetected(token);
                          }
                        }
                      },
                      errorBuilder: (context, error) => const ColoredBox(
                        color: Color(0xFF1E1E24),
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Kamera belum tersedia. Izinkan akses kamera atau gunakan pilihan dropdown / kode manual di bawah.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : const ColoredBox(
                      color: Color(0xFF1E1E24),
                      child: Opacity(
                        opacity: 0.15,
                        child: GridPaper(
                          color: Colors.white,
                          divisions: 2,
                          subdivisions: 1,
                        ),
                      ),
                    ),
            ),

            // Viewfinder framing & scan line overlay
            IgnorePointer(
              child: SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.primary, width: 4),
                            left: BorderSide(color: AppColors.primary, width: 4),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.primary, width: 4),
                            right: BorderSide(color: AppColors.primary, width: 4),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.primary, width: 4),
                            left: BorderSide(color: AppColors.primary, width: 4),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: AppColors.primary, width: 4),
                            right: BorderSide(color: AppColors.primary, width: 4),
                          ),
                        ),
                      ),
                    ),
                    if (_cameraEnabled)
                      AnimatedBuilder(
                        animation: _scanLineAnimation,
                        builder: (context, child) {
                          return Positioned(
                            top: _scanLineAnimation.value * 200,
                            left: 8,
                            right: 8,
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.8),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),

            // Center CTA to enable camera when camera is off
            if (!_cameraEnabled)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 44,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _toggleCamera,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                    icon: const Icon(Icons.videocam_rounded, size: 18),
                    label: const Text(
                      'Aktifkan Kamera QR',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),

            // Top-left camera stop button when active
            if (_cameraEnabled)
              Positioned(
                top: 14,
                left: 14,
                child: GestureDetector(
                  onTap: _toggleCamera,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusFull),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.videocam_off_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Matikan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Top-right flash/torch button
            Positioned(
              top: 14,
              right: 14,
              child: GestureDetector(
                onTap: _toggleFlash,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _isFlashOn
                        ? AppColors.primary
                        : Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isFlashOn
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),

            // Bottom helper pill
            Positioned(
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                ),
                child: Text(
                  _cameraEnabled
                      ? 'Arahkan kamera ke kalung QR kucing kampus'
                      : 'Aktifkan kamera atau pilih kucing dari dropdown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatHunterProvider>();
    final allCats = provider.allCats;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    if (allCats.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.scaffoldBg(context),
        appBar: const AppHeaderBar(
          title: 'Kucing Kampus',
          subtitle: 'Meowtopia Game • Pemindai QR',
          showBackButton: true,
        ),
        body: Center(
          child: provider.isLoading
              ? const CircularProgressIndicator(color: AppColors.primary)
              : const Text('Belum ada kucing kampus yang tersedia.'),
        ),
      );
    }

    final resolvedId = (_selectedCatId != null &&
            allCats.any((c) => c.id == _selectedCatId))
        ? _selectedCatId!
        : allCats.first.id;
    final selectedCat = provider.getCatById(resolvedId);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      appBar: AppHeaderBar(
        title: 'Kucing Kampus',
        subtitle: 'Meowtopia Game • Pemindai QR',
        statusText: provider.isOfflineFallback ? 'Mode Demo' : 'Aktif',
        showBackButton: true,
        onTitleHoldTwoSeconds: () => showDemoDebugSheet(
          context,
          initialCatId: selectedCat.id,
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.marginHorizontal,
            AppDimensions.spaceMd,
            AppDimensions.marginHorizontal,
            110 + bottomInset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Verification Status Banner (QR Collar Only, no GPS verification)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.sweetSpotGreenBg,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusFull),
                  border: Border.all(
                    color: AppColors.sweetSpotGreen.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 16,
                      color: AppColors.sweetSpotGreen,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Siap Pindai Kalung QR Kucing Kampus Tel-U',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.sweetSpotGreen,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppDimensions.spaceMd),

              // Live MobileScanner Camera Viewfinder Card
              _buildCameraViewfinder(),

              const SizedBox(height: AppDimensions.spaceMd),

              // Target Selector (Dropdown) & Optional Manual QR Code Input
              Container(
                padding: const EdgeInsets.all(AppDimensions.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.cardBg(context),
                  borderRadius:
                      BorderRadius.circular(AppDimensions.radiusCard),
                  border: Border.all(color: AppColors.borderOf(context)),
                  boxShadow: AppDimensions.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kucing yang Terdeteksi:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondaryOf(context),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.peachBgOf(context),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            selectedCat.qrHash,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.peachTextOf(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: resolvedId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: AppColors.subtleBg(context),
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusSm),
                          borderSide: BorderSide(
                            color: AppColors.borderInteractiveOf(context),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusSm),
                          borderSide: BorderSide(
                            color: AppColors.borderInteractiveOf(context),
                          ),
                        ),
                      ),
                      items: allCats.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat.id,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.pets_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${cat.name} (${cat.zone})',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimaryOf(context),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (catId) {
                        if (catId != null) {
                          setState(() {
                            _selectedCatId = catId;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _manualCodeController,
                      decoration: InputDecoration(
                        hintText:
                            'Opsional: Kode QR kalung (MTP1.C.... / ${selectedCat.qrHash})',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: AppColors.textTertiaryOf(context),
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: AppColors.subtleBg(context),
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusSm),
                          borderSide: BorderSide(
                            color: AppColors.borderInteractiveOf(context),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusSm),
                          borderSide: BorderSide(
                            color: AppColors.borderInteractiveOf(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppDimensions.spaceMd),

              const AnimalWelfareCard(),

              const SizedBox(height: AppDimensions.spaceLg),

              PrimaryButton(
                label: 'Pindai Kalung: ${selectedCat.name}',
                icon: Icons.qr_code_scanner_rounded,
                isLoading: _isChecking || provider.isSubmitting,
                onPressed: () => _handleScanDetected(selectedCat),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
