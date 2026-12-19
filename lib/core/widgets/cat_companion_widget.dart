import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/meow_style.dart';
import 'meow_widgets.dart';

/// Palet pendukung halus untuk aksen kartu & garis pemisah hangat.
const Color kMeowCanvas = MeowStyle.background;
const Color kMeowCardBorder = Color(0xFFEDE6F2);
const Color kMeowSoftTint = Color(0xFFFFEFE3);
const Color kMeowWarmShadow = Color(0x149D4300);

/// Kartu frosted glass lembut yang mengikuti karakter desain awal Meowtopia.
class CatSurfaceCard extends StatelessWidget {
  const CatSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor = const Color(0xFFEBE2D7),
    this.radius = 24,
    this.elevated = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color borderColor;
  final double radius;
  final bool elevated;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: Color(0x07231914),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Pil filter stadium bergaya frosted glass Meowtopia.
class MeowFilterPill extends StatelessWidget {
  const MeowFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFE05E0F) : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? const Color(0xFFE05E0F)
                    : const Color(0xFFEBE2D7),
              ),
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : const Color(0xFF4A3A30),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum CatCompanionMood { curious, happy, looking }

/// Maskot kartun 2D Meowtopia dengan rig layer terpisah (Live2D-style, 60 FPS):
/// - Kepala, telinga, kumis, mulut, & tangan kiri menggunakan ilustrasi kartun
///   asli (`mascot_rig_head.png`) tanpa pergantian/crossfade gambar utuh.
/// - Mata digerakkan mulus 60 FPS (pupil mengikuti serangga, kedip organik,
///   senyum melengkung saat dielus, dan mata spiral muter-muter + bintang pusing
///   saat di-spam klik).
/// - Tangan kanan (`mascot_rig_paw_right.png`) terangkat mulus dari posisi diam,
///   benar-benar menjangkau & menepuk serangga hingga terpental, lalu kembali.
class LivingMeowMascot extends StatefulWidget {
  const LivingMeowMascot({
    super.key,
    this.size = 114,
    this.onPetted,
    this.onDizzy,
    this.mood = CatCompanionMood.curious,
  });

  final double size;
  final VoidCallback? onPetted;
  final VoidCallback? onDizzy;
  final CatCompanionMood mood;

  @override
  State<LivingMeowMascot> createState() => _LivingMeowMascotState();
}

class _LivingMeowMascotState extends State<LivingMeowMascot>
    with TickerProviderStateMixin {
  static const _headRigAsset = 'assets/images/mascot_rig_head.png';
  static const _rightPawRigAsset = 'assets/images/mascot_rig_paw_right.png';
  static const _eyesOpenRigAsset = 'assets/images/mascot_rig_eyes_open.png';
  static const _eyesHappyRigAsset = 'assets/images/mascot_rig_eyes_happy.png';
  static const _happyFxRigAsset = 'assets/images/mascot_rig_happy_fx.png';

  late final AnimationController _lifeController;
  late final AnimationController _petController;
  late final AnimationController _happyBlendController;
  late final AnimationController _dizzyBlendController;
  late final AnimationController _dizzySpinController;

  final List<DateTime> _recentTapTimes = [];
  Timer? _happyTimer;
  Timer? _dizzyTimer;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _lifeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
    _petController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    _happyBlendController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.mood == CatCompanionMood.happy ? 1.0 : 0.0,
    );
    _dizzyBlendController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 0.0,
    );
    _dizzySpinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didUpdateWidget(covariant LivingMeowMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood && _dizzyBlendController.value < 0.1) {
      if (widget.mood == CatCompanionMood.happy) {
        _happyBlendController.animateTo(1.0, curve: Curves.easeOutCubic);
      } else if (_happyTimer == null || !(_happyTimer!.isActive)) {
        _happyBlendController.animateTo(0.0, curve: Curves.easeInOutCubic);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(_headRigAsset), context);
      precacheImage(const AssetImage(_rightPawRigAsset), context);
      precacheImage(const AssetImage(_eyesOpenRigAsset), context);
      precacheImage(const AssetImage(_eyesHappyRigAsset), context);
      precacheImage(const AssetImage(_happyFxRigAsset), context);
    }
  }

  @override
  void dispose() {
    _happyTimer?.cancel();
    _dizzyTimer?.cancel();
    _lifeController.dispose();
    _petController.dispose();
    _happyBlendController.dispose();
    _dizzyBlendController.dispose();
    _dizzySpinController.dispose();
    super.dispose();
  }

  void _handleTap() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final now = DateTime.now();
    _recentTapTimes.removeWhere(
      (t) => now.difference(t) > const Duration(milliseconds: 2200),
    );
    _recentTapTimes.add(now);

    if (_recentTapTimes.length >= 5) {
      // Spam klik -> masuk mode pusing (mata spiral muter-muter + bintang)!
      _happyTimer?.cancel();
      _dizzyTimer?.cancel();
      if (reduceMotion) {
        _happyBlendController.value = 0.0;
        _dizzyBlendController.value = 1.0;
      } else {
        _happyBlendController.animateTo(0.0, curve: Curves.easeOutCubic);
        _dizzyBlendController.animateTo(1.0, curve: Curves.easeOutCubic);
        if (!_dizzySpinController.isAnimating) {
          _dizzySpinController.repeat();
        }
        _petController.forward(from: 0);
      }
      widget.onDizzy?.call();
      _dizzyTimer = Timer(const Duration(milliseconds: 3200), () {
        if (!mounted) return;
        _recentTapTimes.clear();
        if (reduceMotion) {
          _dizzyBlendController.value = 0.0;
        } else {
          _dizzyBlendController
              .animateTo(0.0, curve: Curves.easeInOutCubic)
              .whenComplete(() {
                if (mounted && _dizzyBlendController.value <= 0.01) {
                  _dizzySpinController.stop();
                }
              });
        }
      });
      return;
    }

    // Ketukan normal -> senang & mata melengkung gembira
    if (_dizzyBlendController.value > 0.2) return;
    _happyTimer?.cancel();
    if (reduceMotion) {
      _happyBlendController.value = 1.0;
    } else {
      _petController.forward(from: 0);
      _happyBlendController.animateTo(1.0, curve: Curves.easeOutCubic);
    }
    widget.onPetted?.call();
    _happyTimer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      if (widget.mood == CatCompanionMood.happy) return;
      if (reduceMotion) {
        _happyBlendController.value = 0.0;
      } else {
        _happyBlendController.animateTo(0.0, curve: Curves.easeInOutCubic);
      }
    });
  }

  /// Kurva lonceng C¹-halus (kecepatan = 0 di awal & akhir).
  double _smoothBell(double t, double start, double end) {
    if (t <= start || t >= end) return 0.0;
    final u = (t - start) / (end - start);
    return 0.5 - 0.5 * math.cos(2.0 * math.pi * u);
  }

  /// Kurva S halus 0 -> 1.
  double _smoothStep(double edge0, double edge1, double x) {
    final u = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return u * u * (3.0 - 2.0 * u);
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final canInteract = widget.onPetted != null || widget.onDizzy != null;

    return Semantics(
      button: canInteract,
      label: 'Maskot kucing Meowtopia',
      child: GestureDetector(
        onTap: canInteract ? _handleTap : null,
        behavior: HitTestBehavior.opaque,
        child: RepaintBoundary(
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _lifeController,
                _petController,
                _happyBlendController,
                _dizzyBlendController,
                _dizzySpinController,
              ]),
              builder: (context, _) {
                final t = reduceMotion ? 0.0 : _lifeController.value;
                final pet = reduceMotion ? 0.0 : _petController.value;
                final happyBlend = _happyBlendController.value;
                final dizzyBlend = _dizzyBlendController.value;
                final dizzySpin =
                    reduceMotion ? 0.0 : _dizzySpinController.value;
                final calmFactor =
                    ((1.0 - happyBlend) * (1.0 - dizzyBlend)).clamp(0.0, 1.0);

                // Skala koordinat ruang rig asli 560x560 -> ukuran widget
                final s = widget.size / 560.0;

                // 1. Napas kontinu mulus (C∞)
                final breatheScale = 1.0 +
                    (reduceMotion
                        ? 0.0
                        : math.sin(t * 2.0 * math.pi * 5.0) * 0.015);

                // 2. Kedip kelopak 60 FPS yang organik (0 = terbuka penuh, 1 = tertutup)
                final blinkClose = reduceMotion
                    ? 0.0
                    : math.max(
                        math.max(
                          _smoothBell(t, 0.125, 0.152),
                          _smoothBell(t, 0.330, 0.352),
                        ),
                        math.max(
                          _smoothBell(t, 0.362, 0.384),
                          _smoothBell(t, 0.835, 0.860),
                        ),
                      ) *
                      calmFactor;

                // 3. Menoleh kiri/kanan alami saat idle (tanpa patah)
                final idleLookX = reduceMotion
                    ? 0.0
                    : -_smoothBell(t, 0.04, 0.22) * 0.85 +
                        _smoothBell(t, 0.24, 0.40) * 0.90 -
                        _smoothBell(t, 0.85, 0.97) * 0.65;
                final idleLookY = reduceMotion
                    ? 0.0
                    : -_smoothBell(t, 0.24, 0.40) * 0.30;

                // 4. Skenario serangga + tangan kanan MENJANGKAU & MENEPUK serangga secara kontinu!
                final bugInWindow = !reduceMotion && t >= 0.43 && t <= 0.80;
                double bugU = 0.0;
                double bugWeight = 0.0;
                double bugOpacity = 0.0;
                Offset? bugPosRig; // dalam koordinat 560x560
                double impactSpark = 0.0;
                double pawReach = 0.0;
                Offset pawDeltaRig = Offset.zero;
                double pawAngle = 0.0;
                double bugGazeX = 0.0;
                double bugGazeY = 0.0;

                if (bugInWindow) {
                  bugU = (t - 0.43) / 0.37; // ~5.5 detik yang mulus!
                  bugWeight = _smoothStep(0.0, 0.14, bugU) *
                      (1.0 - _smoothStep(0.86, 1.0, bugU)) *
                      calmFactor;
                  bugOpacity = _smoothStep(0.0, 0.10, bugU) *
                      (1.0 - _smoothStep(0.88, 1.0, bugU)) *
                      calmFactor;

                  // Lintasan serangga: masuk dari kiri atas -> turun mendekat tepat di atas cakar kanan ->
                  // tepat di bugU = 0.55 ditepuk lembut ("bap!") -> mental ke kanan atas!
                  const hitU = 0.55;
                  double bx;
                  double by;
                  if (bugU <= hitU) {
                    final f = bugU / hitU;
                    final easedF = Curves.easeInOutSine.transform(f);
                    bx = _lerp(82.0, 392.0, easedF) +
                        math.sin(f * math.pi * 3.0) * 11.0;
                    by = _lerp(136.0, 376.0, easedF) -
                        math.sin(f * math.pi * 2.0) * 18.0;
                  } else {
                    final f = (bugU - hitU) / (1.0 - hitU);
                    final fOut = Curves.easeOutCubic.transform(f);
                    bx = _lerp(392.0, 536.0, fOut) +
                        math.sin(f * math.pi * 4.0) * 8.0;
                    by = _lerp(376.0, 74.0, fOut) -
                        math.sin(f * math.pi) * 28.0;
                  }
                  bugPosRig = Offset(bx, by);

                  // Mata mengikuti tepat ke arah posisi serangga
                  bugGazeX = ((bx - 302.0) / 185.0).clamp(-1.0, 1.0);
                  bugGazeY = ((by - 290.0) / 155.0).clamp(-1.0, 0.85);

                  // Cakar kanan mungil tetap menempel di tepi & melakukan lonjakan "bap!" pendek yang gemas
                  // (tanpa lengan tambahan dan tanpa memanjang!)
                  final reachUp = _smoothStep(0.36, hitU, bugU);
                  final retractDown = 1.0 - _smoothStep(hitU + 0.04, 0.79, bugU);
                  pawReach = (reachUp * retractDown * calmFactor).clamp(0.0, 1.0);

                  final swipeArcX = math.sin(pawReach * math.pi) * 6.0;
                  final strikeTargetDx = -10.0 * pawReach + swipeArcX;
                  final strikeTargetDy = -26.0 * pawReach;
                  pawDeltaRig = Offset(strikeTargetDx, strikeTargetDy);
                  pawAngle = -0.22 * pawReach;

                  // Percikan halus tepat di titik tepukan (392, 376)
                  impactSpark =
                      _smoothBell(bugU, hitU - 0.04, hitU + 0.14) * calmFactor;
                }

                // 5. Gabungkan gaze, tilt, & sway dari idle + bug + happy + dizzy (SEMUA C¹ halus!)
                final gazeX = _lerp(idleLookX, bugGazeX, bugWeight) * calmFactor;
                final gazeY = _lerp(idleLookY, bugGazeY, bugWeight) * calmFactor;

                final activeTilt = gazeX * 0.072;
                final happyTilt = reduceMotion
                    ? -0.025
                    : -0.025 + math.sin(t * 2.0 * math.pi * 6.0) * 0.036;
                final dizzyTilt = reduceMotion
                    ? 0.0
                    : math.sin(dizzySpin * 2.0 * math.pi) * 0.11;
                final dizzyShiftX = reduceMotion
                    ? 0.0
                    : math.cos(dizzySpin * 2.0 * math.pi) * 4.2;
                final dizzyShiftY = reduceMotion
                    ? 0.0
                    : math.sin(dizzySpin * 4.0 * math.pi) * 1.8;

                double tiltAngle = _lerp(activeTilt, happyTilt, happyBlend);
                tiltAngle = _lerp(tiltAngle, dizzyTilt, dizzyBlend);

                double leanX = _lerp(gazeX * 3.8, 0.0, happyBlend);
                leanX = _lerp(leanX, dizzyShiftX, dizzyBlend);

                final petBounceY =
                    pet > 0 ? -math.sin(pet * math.pi) * 5.2 : 0.0;
                final bodyY = petBounceY + dizzyShiftY * dizzyBlend;
                final totalScale = breatheScale + happyBlend * 0.035;

                // Bobot opacity untuk layer mata asli studio (60 FPS, mulus tanpa kedip kasar)
                final openBlinkFade = 1.0 - _smoothStep(0.45, 0.85, blinkClose);
                final blinkArchFade = _smoothStep(0.45, 0.88, blinkClose);
                final openEyesOpacity =
                    (calmFactor * openBlinkFade).clamp(0.0, 1.0);
                final happyEyesOpacity =
                    (happyBlend * (1.0 - dizzyBlend) +
                            calmFactor * blinkArchFade)
                        .clamp(0.0, 1.0);
                final eyeScaleY = (1.0 - blinkClose * 0.84).clamp(0.16, 1.0);
                final happyFxPop =
                    0.72 + 0.28 * Curves.easeOutBack.transform(happyBlend);
                final happyFxFloatY = reduceMotion
                    ? 0.0
                    : math.sin(t * 2.0 * math.pi * 4.0) * 4.5 * s;

                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    // 1. Kepala + tangan kiri + mata asli studio 60 FPS (bergerak serempak)
                    Transform.translate(
                      offset: Offset(leanX, bodyY),
                      child: Transform.rotate(
                        angle: tiltAngle,
                        alignment: Alignment.bottomCenter,
                        child: Transform.scale(
                          scale: totalScale,
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(
                            width: widget.size,
                            height: widget.size,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // Base ilustrasi kartun asli (tanpa mata & tanpa tangan kanan)
                                Image.asset(
                                  _headRigAsset,
                                  width: widget.size,
                                  height: widget.size,
                                  cacheWidth: (widget.size * 2).round(),
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                ),
                                // Pipi merona hangat + mata spiral pusing (hanya aktif saat spam klik)
                                CustomPaint(
                                  size: Size(widget.size, widget.size),
                                  painter: _LiveCartoonFaceLayerPainter(
                                    happyBlend: happyBlend,
                                    dizzyBlend: dizzyBlend,
                                    dizzySpin: dizzySpin,
                                  ),
                                ),
                                // Mata melek ASLI studio (melirik & berkedip halus 60 FPS)
                                if (openEyesOpacity > 0.01)
                                  Opacity(
                                    opacity: openEyesOpacity,
                                    child: Transform.translate(
                                      offset: Offset(
                                        gazeX * 5.2 * s,
                                        gazeY * 4.0 * s,
                                      ),
                                      child: Transform.scale(
                                        scaleX: 1.0,
                                        scaleY: eyeScaleY,
                                        origin: Offset(
                                          (301.0 - 280.0) * s,
                                          (290.0 - 280.0) * s,
                                        ),
                                        child: Image.asset(
                                          _eyesOpenRigAsset,
                                          width: widget.size,
                                          height: widget.size,
                                          cacheWidth: (widget.size * 2).round(),
                                          fit: BoxFit.contain,
                                          gaplessPlayback: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                // Mata melengkung gembira ASLI studio (saat dielus atau puncak kedip)
                                if (happyEyesOpacity > 0.01)
                                  Opacity(
                                    opacity: happyEyesOpacity,
                                    child: Image.asset(
                                      _eyesHappyRigAsset,
                                      width: widget.size,
                                      height: widget.size,
                                      cacheWidth: (widget.size * 2).round(),
                                      fit: BoxFit.contain,
                                      gaplessPlayback: true,
                                    ),
                                  ),
                                // Hati coral & 3 kilau kuning ASLI studio saat senang
                                if (happyBlend > 0.02 && dizzyBlend < 0.5)
                                  Opacity(
                                    opacity: (happyBlend * (1.0 - dizzyBlend))
                                        .clamp(0.0, 1.0),
                                    child: Transform.translate(
                                      offset: Offset(0, -happyFxFloatY),
                                      child: Transform.scale(
                                        scale: happyFxPop,
                                        alignment: Alignment.topCenter,
                                        child: Image.asset(
                                          _happyFxRigAsset,
                                          width: widget.size,
                                          height: widget.size,
                                          cacheWidth: (widget.size * 2).round(),
                                          fit: BoxFit.contain,
                                          gaplessPlayback: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                // Tangan kanan ASLI yang menepuk pendek & gemas tanpa lengan memanjang!
                                Transform.translate(
                                  offset: Offset(
                                    pawDeltaRig.dx * s,
                                    pawDeltaRig.dy * s,
                                  ),
                                  child: Transform.rotate(
                                    angle: pawAngle,
                                    origin: Offset(
                                      (404.0 - 280.0) * s,
                                      (472.0 - 280.0) * s,
                                    ),
                                    child: Transform.scale(
                                      scaleX: 1.0 - 0.04 * pawReach,
                                      scaleY: 1.0 + 0.07 * pawReach,
                                      origin: Offset(
                                        (404.0 - 280.0) * s,
                                        (480.0 - 280.0) * s,
                                      ),
                                      child: Image.asset(
                                        _rightPawRigAsset,
                                        width: widget.size,
                                        height: widget.size,
                                        cacheWidth: (widget.size * 2).round(),
                                        fit: BoxFit.contain,
                                        gaplessPlayback: true,
                                      ),
                                    ),
                                  ),
                                ),
                                // Bintang berputar di atas kepala saat pusing (spam klik)
                                if (dizzyBlend > 0.02)
                                  CustomPaint(
                                    size: Size(widget.size, widget.size),
                                    painter: _DizzyStarsPainter(
                                      blend: dizzyBlend,
                                      spin: dizzySpin,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // 2. Serangga kartun kecil + percikan halus saat kena tepuk
                    if (bugPosRig != null && bugOpacity > 0.01)
                      Positioned(
                        left: bugPosRig.dx * s - 12,
                        top: bugPosRig.dy * s - 12,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: bugOpacity.clamp(0.0, 1.0),
                            child: CustomPaint(
                              size: const Size(24, 24),
                              painter: _CartoonBugPainter(
                                wingPhase: bugU * math.pi * 28,
                                tumbleAngle: bugU > 0.55
                                    ? (bugU - 0.55) * math.pi * 7.0
                                    : 0.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (impactSpark > 0.02)
                      Positioned(
                        left: 392.0 * s - 16,
                        top: 376.0 * s - 16,
                        child: IgnorePointer(
                          child: CustomPaint(
                            size: const Size(32, 32),
                            painter: _BoopSparkPainter(progress: impactSpark),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Menggambar pipi merona lembut & mata spiral pusing (`@ @`) tepat di koordinat rig `560x560`.
/// Mata normal dan mata senang dirender langsung dari aset studio asli (`mascot_rig_eyes_*.png`).
class _LiveCartoonFaceLayerPainter extends CustomPainter {
  const _LiveCartoonFaceLayerPainter({
    required this.happyBlend,
    required this.dizzyBlend,
    required this.dizzySpin,
  });

  final double happyBlend;
  final double dizzyBlend;
  final double dizzySpin;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 560.0;
    canvas.save();
    canvas.scale(s);

    const leftCenter = Offset(218, 304);
    const rightCenter = Offset(384, 274);

    // Pipi merona hangat memakai RadialGradient ringan (tanpa MaskFilter.blur per frame)
    final blushAlpha =
        (0.12 + happyBlend * 0.26 + dizzyBlend * 0.28).clamp(0.0, 0.48);
    for (final center in const [Offset(170, 344), Offset(432, 314)]) {
      final rect = Rect.fromCenter(center: center, width: 76, height: 42);
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Color.fromRGBO(255, 132, 108, blushAlpha),
              Color.fromRGBO(255, 132, 108, 0.0),
            ],
          ).createShader(rect),
      );
    }

    // Mata pusing spiral muter-muter (@ @) saat di-spam klik!
    if (dizzyBlend > 0.02) {
      final angle = dizzySpin * 2.0 * math.pi;
      _drawSpiralEye(
        canvas,
        center: leftCenter,
        radius: 34.0,
        rotation: angle,
        alpha: dizzyBlend,
      );
      _drawSpiralEye(
        canvas,
        center: rightCenter,
        radius: 34.0,
        rotation: -angle,
        alpha: dizzyBlend,
      );
    }

    canvas.restore();
  }

  void _drawSpiralEye(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double rotation,
    required double alpha,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // Latar lingkaran krem tipis agar spiral selalu tegas terbaca
    canvas.drawCircle(
      Offset.zero,
      radius + 2,
      Paint()..color = const Color(0xFFFFF8F2).withValues(alpha: 0.85 * alpha),
    );

    // Kurva spiral Archimedean kartun 2.35 putaran
    final path = Path();
    const turns = 2.35;
    const steps = 64;
    for (var i = 0; i <= steps; i++) {
      final u = i / steps;
      final theta = u * turns * 2.0 * math.pi;
      final r = radius * u;
      final x = math.cos(theta) * r;
      final y = math.sin(theta) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF53230E).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LiveCartoonFaceLayerPainter oldDelegate) =>
      happyBlend != oldDelegate.happyBlend ||
      dizzyBlend != oldDelegate.dizzyBlend ||
      dizzySpin != oldDelegate.dizzySpin;
}

/// 3 bintang keemasan kartun yang mengorbit di atas kepala kucing saat pusing.
class _DizzyStarsPainter extends CustomPainter {
  const _DizzyStarsPainter({required this.blend, required this.spin});

  final double blend;
  final double spin;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 560.0;
    canvas.save();
    canvas.scale(s);

    const orbitCenter = Offset(290, 96);
    const rx = 148.0;
    const ry = 34.0;

    // Garis orbit tipis lembut
    canvas.drawOval(
      Rect.fromCenter(center: orbitCenter, width: rx * 2, height: ry * 2),
      Paint()
        ..color = const Color(0xFFFFD166).withValues(alpha: 0.35 * blend)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );

    for (var i = 0; i < 3; i++) {
      final theta = spin * 2.0 * math.pi + i * (2.0 * math.pi / 3.0);
      final x = orbitCenter.dx + math.cos(theta) * rx;
      final y = orbitCenter.dy + math.sin(theta) * ry;
      final depthScale = 0.78 + 0.32 * (0.5 + 0.5 * math.sin(theta));
      _drawStar(
        canvas,
        center: Offset(x, y),
        outerRadius: 21.0 * depthScale * blend,
        rotation: theta * 1.4,
        alpha: blend,
      );
    }

    canvas.restore();
  }

  void _drawStar(
    Canvas canvas, {
    required Offset center,
    required double outerRadius,
    required double rotation,
    required double alpha,
  }) {
    if (outerRadius <= 1) return;
    final innerRadius = outerRadius * 0.46;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = rotation + i * (math.pi / 5.0) - math.pi / 2.0;
      final r = i.isEven ? outerRadius : innerRadius;
      final px = center.dx + math.cos(a) * r;
      final py = center.dy + math.sin(a) * r;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFFFFC93C).withValues(alpha: alpha),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFEB7322).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _DizzyStarsPainter oldDelegate) =>
      blend != oldDelegate.blend || spin != oldDelegate.spin;
}

class _BoopSparkPainter extends CustomPainter {
  const _BoopSparkPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = const Color(0xFFFFD166).withValues(alpha: progress.clamp(0.0, 1.0))
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 6; i++) {
      final a = i * (math.pi / 3.0) + 0.3;
      final r0 = 4.0 + progress * 4.0;
      final r1 = 8.0 + progress * 7.5;
      canvas.drawLine(
        Offset(c.dx + math.cos(a) * r0, c.dy + math.sin(a) * r0),
        Offset(c.dx + math.cos(a) * r1, c.dy + math.sin(a) * r1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BoopSparkPainter oldDelegate) =>
      progress != oldDelegate.progress;
}

class _CartoonBugPainter extends CustomPainter {
  const _CartoonBugPainter({
    required this.wingPhase,
    this.tumbleAngle = 0.0,
  });

  final double wingPhase;
  final double tumbleAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final flap = math.sin(wingPhase) * 2.4;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(tumbleAngle);

    canvas.drawCircle(
      Offset.zero,
      8.5,
      Paint()
        ..color = const Color(0x45FFD166)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final wingStroke = Paint()
      ..color = const Color(0xFFEB7322)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final wingFill = Paint()..color = const Color(0xFFFFF6D6);

    for (final dir in const [-1.0, 1.0]) {
      final oval = Rect.fromCenter(
        center: Offset(dir * 4.4, -1.8 - flap * dir * 0.45),
        width: 7.4,
        height: 5.0,
      );
      canvas.drawOval(oval, wingFill);
      canvas.drawOval(oval, wingStroke);
    }

    canvas.drawCircle(
      const Offset(0, 0.5),
      2.8,
      Paint()..color = const Color(0xFFFFB703),
    );
    canvas.drawCircle(
      const Offset(0, 0.5),
      2.8,
      Paint()
        ..color = const Color(0xFF5D2D16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CartoonBugPainter oldDelegate) =>
      wingPhase != oldDelegate.wingPhase ||
      tumbleAngle != oldDelegate.tumbleAngle;
}

/// Maskot kartun interaktif Meowtopia untuk Profil & Modal Lokasi.
class InteractiveCatCompanion extends StatefulWidget {
  const InteractiveCatCompanion({
    super.key,
    this.size = 86,
    this.onPetted,
    this.mood = CatCompanionMood.curious,
    this.circular = false,
  });

  final double size;
  final VoidCallback? onPetted;
  final CatCompanionMood mood;
  final bool circular;

  @override
  State<InteractiveCatCompanion> createState() =>
      _InteractiveCatCompanionState();
}

class _InteractiveCatCompanionState extends State<InteractiveCatCompanion>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _petController;
  Timer? _happyTimer;
  bool _showHappy = false;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _petController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  @override
  void dispose() {
    _happyTimer?.cancel();
    _idleController.dispose();
    _petController.dispose();
    super.dispose();
  }

  void _handleTap() {
    _happyTimer?.cancel();
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _petController.forward(from: 0);
    }
    setState(() => _showHappy = true);
    widget.onPetted?.call();
    _happyTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _showHappy = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isHappy = _showHappy || widget.mood == CatCompanionMood.happy;
    final asset = isHappy
        ? 'assets/images/mascot_cartoon_happy.png'
        : 'assets/images/mascot_cartoon_idle.png';
    final borderRadius = BorderRadius.circular(
      widget.circular ? widget.size / 2 : widget.size * 0.28,
    );

    return Semantics(
      button: widget.onPetted != null,
      label: 'Maskot kucing Meowtopia',
      child: GestureDetector(
        onTap: widget.onPetted != null ? _handleTap : null,
        behavior: HitTestBehavior.opaque,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_idleController, _petController]),
            builder: (context, child) {
              final idle = reduceMotion ? 0.0 : _idleController.value;
              final pet = reduceMotion ? 0.0 : _petController.value;
              final floatY = math.sin(idle * 2 * math.pi) * 2.0;
              final bounce = pet > 0 ? math.sin(pet * math.pi) * 0.10 : 0.0;
              return Transform.translate(
                offset: Offset(0, floatY - bounce * 14),
                child: Transform.scale(scale: 1 + bounce, child: child),
              );
            },
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4EA),
                borderRadius: borderRadius,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: 2.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x209D4300),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              padding: EdgeInsets.all(widget.size * 0.08),
              child: ClipRRect(
                borderRadius: borderRadius,
                child: Image.asset(
                  asset,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cakar kucing kartun 2D asli yang melambai ramah untuk status kosong / fitur belum dimuat
/// (berbeda dari aset kucing utama).
class WavingCatPaw extends StatefulWidget {
  const WavingCatPaw({super.key, this.size = 86});

  final double size;

  @override
  State<WavingCatPaw> createState() => _WavingCatPawState();
}

class _WavingCatPawState extends State<WavingCatPaw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF4EA), Color(0xFFFFE5D0)],
        ),
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x189D4300),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _waveController,
            builder: (context, child) {
              final t = reduceMotion ? 0.0 : _waveController.value;
              final u = t < 0.76 ? (t / 0.76) : 0.0;
              final env =
                  t < 0.76 ? (0.5 - 0.5 * math.cos(2.0 * math.pi * u)) : 0.0;
              final wave = env * math.sin(u * math.pi * 4.0) * 0.18;
              final lift = env * 2.8;
              return Transform.translate(
                offset: Offset(0, -lift + 4),
                child: Transform.rotate(
                  angle: wave,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: EdgeInsets.all(widget.size * 0.09),
              child: Image.asset(
                'assets/images/mascot_cartoon_paw.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tampilan kosong frosted glass dengan cakar kucing kartun melambai.
class CatEmptyState extends StatelessWidget {
  const CatEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const WavingCatPaw(size: 86),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: MeowStyle.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: MeowStyle.brown,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            MeowButton(
              label: actionLabel!,
              icon: Icons.arrow_forward_rounded,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
