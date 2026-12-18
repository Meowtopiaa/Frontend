import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../../core/widgets/walking_cat_loader.dart';
import '../data/feeding_session.dart';
import '../logic/feeding_spot_provider.dart';

class FeedingSubmissionPage extends StatefulWidget {
  const FeedingSubmissionPage({super.key, required this.submissionId});
  final String submissionId;

  @override
  State<FeedingSubmissionPage> createState() => _FeedingSubmissionPageState();
}

class _FeedingSubmissionPageState extends State<FeedingSubmissionPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FeedingSpotProvider>();
      if (!provider.isDemo &&
          provider.submissionById(widget.submissionId) == null) {
        provider.fetchMyActivities();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedingSpotProvider>();
    final item = provider.submissionById(widget.submissionId);
    if (item == null) {
      return MeowPage(
        title: 'Status Pengajuan',
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: provider.isLoadingHistory
              ? const Center(child: LoadingIndicator())
              : CatEmptyState(
                  title: 'Pengajuan tidak ditemukan',
                  subtitle: provider.historyErrorMessage ??
                      'Coba muat ulang dari halaman aktivitas.',
                  actionLabel: 'Lihat aktivitas',
                  onAction: () => context.go('/activity'),
                ),
        ),
      );
    }

    final verified = item.status == FeedingStatus.verified;
    final rejected = item.status == FeedingStatus.rejected;

    final (heroBgTop, heroBgBottom, heroBorder, heroTitle, heroSub, heroAccent) =
        verified
            ? (
                const Color(0xFFECF7F0),
                const Color(0xFFD5EEDF),
                const Color(0xFFB7DEC6),
                const Color(0xFF134A2B),
                const Color(0xFF2E6143),
                const Color(0xFF1F8248),
              )
            : rejected
            ? (
                const Color(0xFFFDEEEC),
                const Color(0xFFFADAD6),
                const Color(0xFFF0BCB6),
                const Color(0xFF7A1E19),
                const Color(0xFF8A3C37),
                const Color(0xFFD63A34),
              )
            : (
                const Color(0xFFFFF3E4),
                const Color(0xFFFDE2C4),
                const Color(0xFFF3CFA8),
                const Color(0xFF231914),
                const Color(0xFF6D4C35),
                const Color(0xFFE06214),
              );
    final (rewardTitle, rewardSub) = verified
        ? item.creditedPoints > 0
            ? (
                '+${item.creditedPoints} poin ${provider.isDemo ? 'contoh' : 'diterima'}',
                'Masuk ke saldo',
              )
            : item.rewardCapped
            ? ('0 poin', 'Batas harian tercapai')
            : ('Tidak berpoin', 'Aktivitas tercatat')
        : rejected
        ? (
            'Tidak ada poin',
            item.appealStatus == 'PENDING'
                ? 'Banding ditinjau'
                : 'Bisa ajukan banding',
          )
        : item.rewardCapped
        ? ('0 poin', 'Batas harian tercapai')
        : item.potentialPoints != null
        ? ('Estimasi +${item.potentialPoints} poin', 'Cair saat disetujui')
        : ('Poin menyusul', 'Cair saat disetujui');
    final hasPhoto = item.photo != null ||
        item.firstEvidenceUrl != null ||
        provider.isDemo;

    return MeowPage(
      title: 'Status Pengajuan',
      child: RefreshIndicator(
        color: MeowStyle.orange,
        onRefresh: () => provider.fetchMyActivities(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: MeowPage.scrollPadding(context, top: 6, bottom: 32),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [heroBgTop, heroBgBottom],
                  ),
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: heroBorder),
                ),
                child: Column(
                  children: [
                    _SubmissionCatStage(
                      status: item.status,
                      accent: heroAccent,
                      title: verified
                          ? 'Terverifikasi'
                          : rejected
                          ? 'Perlu diperiksa ulang'
                          : provider.isDemo
                          ? 'Pengajuan contoh dibuat'
                          : 'Bukti terkirim',
                      subtitle: verified
                          ? 'Terima kasih sudah merawat kucing kampus.'
                          : rejected
                          ? 'Cek catatan pemeriksaan di bawah.'
                          : 'Tim kami sedang memeriksa buktimu.',
                      titleColor: heroTitle,
                      subtitleColor: heroSub,
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.72),
                        border: Border(top: BorderSide(color: heroBorder)),
                      ),
                      child: Row(
                        children: [
                          FeatureArtwork.custom(
                            icon: Icons.stars_rounded,
                            color: verified ? MeowStyle.teal : heroAccent,
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 2,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  rewardTitle,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: heroTitle,
                                  ),
                                ),
                                Text(
                                  rewardSub,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: heroSub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 14),

          CatSurfaceCard(
            padding: const EdgeInsets.all(16),
            radius: 20,
            elevated: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan pengajuan',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
                if (hasPhoto) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: item.photo != null
                        ? Image.memory(
                            item.photo!.bytes,
                            height: 175,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          )
                        : item.firstEvidenceUrl != null
                        ? Image.network(
                            item.firstEvidenceUrl!,
                            height: 175,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              height: 120,
                              width: double.infinity,
                              color: const Color(0xFFF3EBE1),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.photo_outlined,
                                size: 30,
                                color: Color(0xFFB58C6A),
                              ),
                            ),
                          )
                        : Image.asset(
                            'assets/images/figma/feeding-proof-summary.png',
                            height: 175,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                  ),
                ],
                if (item.evidence.length > 1) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final photo in item.evidence.skip(1))
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              photo.bytes,
                              width: 68,
                              height: 58,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                    ],
                  ),
                ] else if (item.evidence.isEmpty &&
                    item.evidenceUrls.length > 1) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final url in item.evidenceUrls.skip(1))
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              url,
                              width: 68,
                              height: 58,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 68,
                                height: 58,
                                color: const Color(0xFFF3EBE1),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.photo_outlined,
                                  size: 20,
                                  color: Color(0xFFB58C6A),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                SizedBox(height: hasPhoto ? 10 : 6),
                _ReportLine(
                  label: 'Spot makan',
                  value: item.spot.name,
                  icon: Icons.location_on_outlined,
                ),
                _ReportLine(
                  label: 'Pakan',
                  value: '${item.foodLabel}\n${item.quantity}',
                  icon: Icons.restaurant_rounded,
                ),
                _ReportLine(
                  label: 'Waktu kirim',
                  value:
                      '${relativeTime(item.createdAt)}\n${wibTime(item.createdAt)}',
                  icon: Icons.schedule_rounded,
                  isLast: item.notes.isEmpty,
                ),
                if (item.notes.isNotEmpty)
                  _ReportLine(
                    label: 'Catatan',
                    value: item.notes,
                    icon: Icons.notes_rounded,
                    isLast: true,
                  ),
                if (rejected &&
                    item.reason != null &&
                    item.reason!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEFEF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      item.reason!,
                      style: const TextStyle(
                        color: MeowStyle.danger,
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
                if (item.appealStatus == 'PENDING' &&
                    item.appealReason != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Banding sedang ditinjau',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.appealReason!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF92400E),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (rejected && item.appealStatus != 'PENDING') ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.gavel_rounded, size: 17),
                      label: const Text('Ajukan Banding'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: MeowStyle.orangeDark,
                        side: const BorderSide(color: MeowStyle.orange),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => _openAppealDialog(context, item.id),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (provider.isDemo) ...[
            const SizedBox(height: 12),
            const Text(
              'Simulasi lokal · tidak mengubah saldo akun.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: MeowStyle.brown),
            ),
          ],

          const SizedBox(height: 22),
          MeowButton(
            label: 'Kembali ke Beranda',
            icon: Icons.home_outlined,
            onPressed: () => context.go('/home'),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => context.go('/activity'),
              child: const Text('Lihat riwayat aktivitas'),
            ),
          ),
        ],
        ),
      ),
    );
  }

  Future<void> _openAppealDialog(BuildContext context, String itemId) async {
    var draft = '';
    String? validationError;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFFFFFBF7),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Ajukan Banding',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: MeowStyle.ink,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Jelaskan mengapa pengajuan ini perlu ditinjau ulang (minimal 10 karakter):',
                style: TextStyle(
                  fontSize: 13,
                  color: MeowStyle.brown,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                maxLines: 3,
                maxLength: 500,
                onChanged: (value) {
                  draft = value;
                  if (validationError != null) {
                    setDialogState(() => validationError = null);
                  }
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  hintText:
                      'Contoh: Foto diambil langsung setelah mengisi mangkuk.',
                  errorText: validationError,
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
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: MeowStyle.danger),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: MeowStyle.danger,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: MeowStyle.orange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              onPressed: () {
                final trimmed = draft.trim();
                if (trimmed.length < 10) {
                  setDialogState(
                    () => validationError = 'Minimal 10 karakter.',
                  );
                  return;
                }
                Navigator.pop(ctx, trimmed);
              },
              child: const Text('Kirim Banding'),
            ),
          ],
        ),
      ),
    );
    if (reason == null || reason.isEmpty || !context.mounted) return;
    try {
      await context
          .read<FeedingSpotProvider>()
          .appealSubmission(itemId, reason);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Banding berhasil dikirim untuk ditinjau ulang.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Bad state: ', '')),
          ),
        );
      }
    }
  }
}

class _SubmissionCatStage extends StatefulWidget {
  const _SubmissionCatStage({
    required this.status,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.titleColor,
    required this.subtitleColor,
  });

  final FeedingStatus status;
  final Color accent;
  final String title;
  final String subtitle;
  final Color titleColor;
  final Color subtitleColor;

  @override
  State<_SubmissionCatStage> createState() => _SubmissionCatStageState();
}

class _SubmissionCatStageState extends State<_SubmissionCatStage>
    with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _tap;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
      vsync: this,
      duration: widget.status == FeedingStatus.underReview
          ? const Duration(seconds: 18)
          : const Duration(milliseconds: 3600),
      value: widget.status == FeedingStatus.underReview ? 0.08 : 0.0,
    )..repeat();
    _tap = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
  }

  @override
  void didUpdateWidget(covariant _SubmissionCatStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _loop.duration = widget.status == FeedingStatus.underReview
          ? const Duration(seconds: 18)
          : const Duration(milliseconds: 3600);
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _tap.dispose();
    super.dispose();
  }

  void _triggerHop() {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _tap.forward(from: 0);
  }

  static double _smoothStep(double edge0, double edge1, double x) {
    final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _triggerHop,
      child: Column(
        children: [
          SizedBox(
            height: 112,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                return RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_loop, _tap]),
                    builder: (context, _) {
                      final t = reduceMotion ? 0.21 : _loop.value;
                      final tapT = _tap.isAnimating ? _tap.value : 0.0;
                      final hopY = tapT > 0 ? -math.sin(math.pi * tapT) * 14 : 0.0;
                      final hopScaleX =
                          tapT > 0 ? 1.0 - 0.05 * math.sin(2 * math.pi * tapT) : 1.0;
                      final hopScaleY =
                          tapT > 0 ? 1.0 + 0.06 * math.sin(2 * math.pi * tapT) : 1.0;

                      if (widget.status == FeedingStatus.verified) {
                        return _buildMoodStage(
                          w: w,
                          t: t,
                          tapT: tapT,
                          hopY: hopY,
                          hopScaleX: hopScaleX,
                          hopScaleY: hopScaleY,
                          mood: WalkingCatMood.happy,
                          celebratory: true,
                        );
                      }
                      if (widget.status == FeedingStatus.rejected) {
                        return _buildMoodStage(
                          w: w,
                          t: t,
                          tapT: tapT,
                          hopY: hopY,
                          hopScaleX: hopScaleX,
                          hopScaleY: hopScaleY,
                          mood: WalkingCatMood.sad,
                          celebratory: false,
                        );
                      }
                      return _buildPatrolStage(
                        w: w,
                        t: t,
                        tapT: tapT,
                        hopY: hopY,
                        hopScaleX: hopScaleX,
                        hopScaleY: hopScaleY,
                      );
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            child: Column(
              children: [
                Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: widget.titleColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.35,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: widget.subtitleColor,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatrolStage({
    required double w,
    required double t,
    required double tapT,
    required double hopY,
    required double hopScaleX,
    required double hopScaleY,
  }) {
    const catW = 136.0;
    const catH = catW * 0.66;
    const groundY = 92.0;

    final passProgress = (t * 2.0) % 2.0;
    final facingLeft = passProgress >= 1.0;
    final u = passProgress % 1.0;

    final startX = -catW * 0.56;
    final midX = w * 0.45;
    final endX = w + catW * 0.56;

    double localX;
    double strideScale;
    double walkPhase;
    double headTilt = 0.0;
    double sniffDip = 0.0;
    double sniffGlow = 0.0;
    double leanScale = 1.0;
    Offset? butterfly;
    double wingFlap = math.sin(u * 28 * math.pi).abs();

    if (u < 0.34) {
      final p = u / 0.34;
      final e = 1.0 - math.pow(1.0 - p, 3).toDouble();
      localX = startX + (midX - startX) * e;
      strideScale = 1.0 - _smoothStep(0.72, 1.0, p);
      walkPhase = e * 1.1;
    } else if (u < 0.52) {
      // Pause near center: lean slightly toward the user and sniff curiously.
      final p = (u - 0.34) / 0.18;
      final bell = math.sin(math.pi * p);
      localX = midX;
      strideScale = 0.0;
      walkPhase = 1.1;
      leanScale = 1.0 + 0.07 * bell;
      sniffDip = bell * (0.4 + 0.6 * math.sin(p * 3 * 2 * math.pi).abs());
      headTilt = bell * 0.11;
      sniffGlow = bell;
    } else if (u < 0.68) {
      // Butterfly swoops in; Oyen tilts head up to track it.
      final p = (u - 0.52) / 0.16;
      final bell = math.sin(math.pi * p);
      localX = midX;
      strideScale = 0.0;
      walkPhase = 1.1;
      headTilt = -0.20 * bell - 0.04 * math.sin(p * 2 * math.pi);
      final bx = midX + 58 + math.sin(p * 2 * math.pi) * 14 + (1 - bell) * 46;
      final by = 38 - (1 - bell) * 26 + math.cos(p * 4 * math.pi) * 5;
      butterfly = Offset(bx, by);
    } else {
      final p = (u - 0.68) / 0.32;
      final e = p * p;
      localX = midX + (endX - midX) * e;
      strideScale = _smoothStep(0.0, 0.22, p);
      walkPhase = 1.1 + e * 1.2;
      headTilt = -0.10 * (1.0 - p);
      final bx = midX + 104 + p * (w * 0.68);
      final by = 34 - math.sin(p * math.pi) * 16 - p * 18;
      butterfly = Offset(bx, by);
    }

    final screenX = facingLeft ? w - localX : localX;
    final screenButterfly =
        butterfly == null ? null : Offset(facingLeft ? w - butterfly.dx : butterfly.dx, butterfly.dy);
    final noseLocalX = localX + catW * 0.28;
    final noseScreen = Offset(facingLeft ? w - noseLocalX : noseLocalX, groundY - 40);
    // Keep a gentle cycle tick while paused so tail, eyes, and ears stay alive.
    final cycle = (walkPhase + u * 0.24) % 1.0;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _StageBackdropPainter(
              accent: widget.accent,
              groundY: groundY,
              catLocalX: localX,
              facingLeft: facingLeft,
              sniffGlow: sniffGlow,
              nose: noseScreen,
              butterfly: screenButterfly,
              wingFlap: wingFlap,
              tapOrigin: Offset(
                w > 72 ? screenX.clamp(36.0, w - 36.0) : w / 2,
                groundY - 62,
              ),
              tapT: tapT,
            ),
          ),
        ),
        Positioned(
          left: screenX - catW / 2,
          top: groundY - catH * 0.81 + hopY,
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(
              (facingLeft ? -1.0 : 1.0) * leanScale * hopScaleX,
              leanScale * hopScaleY,
              1.0,
            ),
            child: WalkingCatSprite(
              cycleProgress: cycle,
              width: catW,
              showTrack: false,
              strideScale: strideScale,
              headTiltExtra: headTilt,
              sniffDip: sniffDip,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMoodStage({
    required double w,
    required double t,
    required double tapT,
    required double hopY,
    required double hopScaleX,
    required double hopScaleY,
    required WalkingCatMood mood,
    required bool celebratory,
  }) {
    const catW = 136.0;
    const catH = catW * 0.66;
    const groundY = 92.0;
    final tau = t * 2 * math.pi;
    final happy = mood == WalkingCatMood.happy;
    final bob = happy ? -math.sin(tau * 2).abs() * 3.5 : 0.0;
    final headTilt = happy
        ? -0.06 + math.sin(tau) * 0.03
        : 0.13 + math.sin(tau) * 0.025;
    final cycle = (t * (happy ? 1.5 : 0.7)) % 1.0;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _StageBackdropPainter(
              accent: widget.accent,
              groundY: groundY,
              celebratory: celebratory,
              sparklePhase: t,
              tapOrigin: Offset(w / 2 + 12, groundY - 62),
              tapT: tapT,
            ),
          ),
        ),
        Positioned(
          left: (w - catW) / 2,
          top: groundY - catH * 0.81 + bob + hopY,
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(hopScaleX, hopScaleY, 1.0),
            child: WalkingCatSprite(
              cycleProgress: cycle,
              width: catW,
              showTrack: false,
              strideScale: happy ? 0.42 : 0.0,
              headTiltExtra: headTilt,
              sniffDip: happy ? 0.0 : 0.18,
              mood: mood,
            ),
          ),
        ),
      ],
    );
  }
}

class _StageBackdropPainter extends CustomPainter {
  const _StageBackdropPainter({
    required this.accent,
    required this.groundY,
    this.catLocalX,
    this.facingLeft = false,
    this.sniffGlow = 0.0,
    this.nose,
    this.butterfly,
    this.wingFlap = 0.0,
    this.celebratory = false,
    this.sparklePhase = 0.0,
    required this.tapOrigin,
    required this.tapT,
  });

  final Color accent;
  final double groundY;
  final double? catLocalX;
  final bool facingLeft;
  final double sniffGlow;
  final Offset? nose;
  final Offset? butterfly;
  final double wingFlap;
  final bool celebratory;
  final double sparklePhase;
  final Offset tapOrigin;
  final double tapT;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft horizon mound anchoring the cat stage.
    final hill = Path()
      ..moveTo(0, groundY + 6)
      ..quadraticBezierTo(size.width * 0.5, groundY - 12, size.width, groundY + 6)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hill, Paint()..color = accent.withValues(alpha: 0.11));

    // Tiny fading paw prints trailing behind the walking cat.
    if (catLocalX != null) {
      for (var i = 0; i < 8; i++) {
        final px = size.width * (0.06 + i * 0.125);
        final passed = catLocalX! - 18 - px;
        if (passed <= 0) continue;
        final alpha = (1.0 - passed / (size.width * 0.44)).clamp(0.0, 1.0) * 0.28;
        if (alpha <= 0.01) continue;
        final sx = facingLeft ? size.width - px : px;
        final sy = groundY + (i.isEven ? 1.5 : 5.0);
        final paint = Paint()..color = const Color(0xFF7A4E2D).withValues(alpha: alpha);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(sx, sy), width: 6, height: 3.4),
          paint,
        );
        canvas.drawCircle(Offset(sx + (facingLeft ? -4.2 : 4.2), sy - 2.0), 1.3, paint);
        canvas.drawCircle(Offset(sx + (facingLeft ? -4.8 : 4.8), sy + 0.6), 1.2, paint);
      }
    }

    // Gentle curiosity ripples while sniffing toward the user.
    if (sniffGlow > 0.02 && nose != null) {
      final dir = facingLeft ? -1.0 : 1.0;
      for (var i = 0; i < 3; i++) {
        final drift = (i + 1) * 7.5 + (1 - sniffGlow) * 3;
        final r = 2.0 + i * 0.7;
        canvas.drawCircle(
          nose!.translate(dir * drift, -i * 2.5 - 1),
          r,
          Paint()
            ..color = Colors.white.withValues(alpha: sniffGlow * (0.85 - i * 0.2)),
        );
      }
    }

    // Fluttering twin-wing butterfly in warm cream and teal.
    if (butterfly != null) {
      final b = butterfly!;
      final wingH = 3.2 + wingFlap * 6.0;
      canvas.drawOval(
        Rect.fromCenter(center: b.translate(-4, -wingH * 0.3), width: 7.5, height: wingH),
        Paint()..color = const Color(0xFF16B9A8).withValues(alpha: 0.9),
      );
      canvas.drawOval(
        Rect.fromCenter(center: b.translate(4, -wingH * 0.3), width: 7.5, height: wingH),
        Paint()..color = const Color(0xFFFFF8EE),
      );
      canvas.drawCircle(b, 1.8, Paint()..color = const Color(0xFF231914));
    }

    // Floating warm sparkles for verified state.
    if (celebratory) {
      const seeds = [0.18, 0.28, 0.70, 0.80, 0.36, 0.63];
      for (var i = 0; i < seeds.length; i++) {
        final p = (sparklePhase + i * 0.17) % 1.0;
        final x = size.width * seeds[i] + math.sin(p * 2 * math.pi + i) * 6;
        final y = groundY - 12 - p * 74;
        final alpha = math.sin(math.pi * p).clamp(0.0, 1.0) * 0.75;
        final r = i.isEven ? 3.2 : 2.3;
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = (i.isEven ? const Color(0xFF1F8248) : const Color(0xFFF59E0B))
                .withValues(alpha: alpha),
        );
      }
    }

    // Floating mini hearts on tap.
    if (tapT > 0.01) {
      const offsets = [-18.0, 2.0, 20.0];
      for (var i = 0; i < offsets.length; i++) {
        final p = (tapT * 1.15 - i * 0.08).clamp(0.0, 1.0);
        if (p <= 0 || p >= 1) continue;
        final alpha = (1.0 - p) * 0.92;
        final pos = tapOrigin.translate(
          offsets[i] * (0.4 + p * 0.8),
          -p * 34 - i * 3,
        );
        _drawMiniHeart(
          canvas,
          pos,
          4.5 + (i == 1 ? 1.4 : 0.0),
          Paint()..color = const Color(0xFFE85D75).withValues(alpha: alpha),
        );
      }
    }
  }

  static void _drawMiniHeart(Canvas canvas, Offset c, double s, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy + s * 0.7)
      ..cubicTo(c.dx - s * 1.2, c.dy - s * 0.1, c.dx - s * 0.7, c.dy - s, c.dx, c.dy - s * 0.35)
      ..cubicTo(c.dx + s * 0.7, c.dy - s, c.dx + s * 1.2, c.dy - s * 0.1, c.dx, c.dy + s * 0.7)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _StageBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.celebratory != celebratory ||
      oldDelegate.catLocalX != catLocalX ||
      oldDelegate.facingLeft != facingLeft ||
      oldDelegate.sniffGlow != sniffGlow ||
      oldDelegate.butterfly != butterfly ||
      oldDelegate.wingFlap != wingFlap ||
      oldDelegate.sparklePhase != sparklePhase ||
      oldDelegate.tapT != tapT;
}

class _ReportLine extends StatelessWidget {
  const _ReportLine({
    required this.label,
    required this.value,
    required this.icon,
    this.isLast = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(
                bottom: BorderSide(color: Color(0xFFF1EAE2)),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: MeowStyle.brown),
          const SizedBox(width: 9),
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: MeowStyle.brown,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: MeowStyle.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
