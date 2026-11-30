import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/feeding_spot_model.dart';
import '../logic/feeding_spot_provider.dart';
import 'feeding_widgets.dart';

class FeedingSpotDetailPage extends StatefulWidget {
  const FeedingSpotDetailPage({super.key, required this.spotId});
  final String spotId;
  @override
  State<FeedingSpotDetailPage> createState() => _FeedingSpotDetailPageState();
}

class _FeedingSpotDetailPageState extends State<FeedingSpotDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<FeedingSpotProvider>();
      await provider.fetchSpots();
      if (mounted) {
        await provider.fetchSpotDetail(widget.spotId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedingSpotProvider>();
    final spot = provider.spotById(widget.spotId);
    if (spot == null) {
      return MeowPage(
        title: 'Detail Spot',
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: provider.isLoading
              ? const LoadingIndicator()
              : FeedingMessage(
                  provider.errorMessage ??
                      'Spot tidak ditemukan atau sudah dinonaktifkan.',
                  action: 'Kembali ke daftar spot',
                  onAction: () => context.go('/feeding'),
                ),
        ),
      );
    }
    return MeowPage(
      title: 'Detail Spot',
      bottom: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Salin lokasi spot',
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(
                  text:
                      '${spot.name}\n${spot.locationName}\nhttps://maps.google.com/?q=${spot.latitude},${spot.longitude}',
                ),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Lokasi spot disalin.')),
                );
              }
            },
            icon: const Icon(Icons.ios_share_rounded),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MeowButton(
              label: spot.isActive
                  ? 'Pindai QR Spot'
                  : 'Spot sementara ditutup',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: spot.isActive
                  ? () => context.push('/feeding/scan?spot_id=${spot.id}')
                  : null,
            ),
          ),
        ],
      ),
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 0, bottom: 20),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    IconBubble(Icons.radar_rounded, size: 30),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Peta Aktivitas Spot',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Catatan harian 24 jam (reset 00:00 WIB)',
                            style: TextStyle(
                              color: MeowStyle.brown,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    MeowPill(
                      'Spot resmi',
                      foreground: MeowStyle.green,
                      color: Color(0xFFC8FBE6),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                CampusSpotMap(
                  spots: provider.spots,
                  selectedId: spot.id,
                  isDemo: provider.isDemo,
                  heatmapPoints: provider.heatmapPoints,
                  showHeatmap: provider.showHeatmap,
                  onToggleHeatmap: provider.toggleHeatmap,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Lokasi spot, bukan pelacakan relawan',
                        style: TextStyle(fontSize: 10, color: MeowStyle.brown),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => showDialog<void>(
                        context: context,
                        useSafeArea: false,
                        builder: (dialog) => Scaffold(
                          backgroundColor: Colors.black,
                          appBar: AppBar(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            title: const Text('Peta Spot Telkom University'),
                            leading: IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(dialog),
                            ),
                          ),
                          body: Consumer<FeedingSpotProvider>(
                            builder: (_, liveProvider, __) => CampusSpotMap(
                              spots: liveProvider.spots,
                              selectedId: spot.id,
                              isDemo: liveProvider.isDemo,
                              isFullScreen: true,
                              heatmapPoints: liveProvider.heatmapPoints,
                              showHeatmap: liveProvider.showHeatmap,
                              onToggleHeatmap: liveProvider.toggleHeatmap,
                            ),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.fullscreen_rounded, size: 16),
                      label: const Text(
                        'Layar Penuh',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    SpotPhoto(spot, isDemo: provider.isDemo),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: MeowPill(
                        spot.isActive ? 'Aktif dipantau' : 'Sementara ditutup',
                        color: Colors.white,
                        foreground: spot.isActive
                            ? MeowStyle.green
                            : MeowStyle.brown,
                        icon: Icons.circle,
                      ),
                    ),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: IconButton(
                        tooltip: provider.isFavorite(spot.id)
                            ? 'Hapus favorit'
                            : 'Simpan spot',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                        ),
                        onPressed: () => provider.toggleFavorite(spot.id),
                        icon: Icon(
                          provider.isFavorite(spot.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: MeowStyle.orange,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  spot.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  spot.distanceLabel != null
                      ? '${spot.locationName} · ${spot.distanceLabel} · Shelter kampus'
                      : '${spot.locationName} · Shelter kampus',
                  style: const TextStyle(
                    fontSize: 14,
                    color: MeowStyle.brown,
                    height: 1.5,
                  ),
                ),
                if (!spot.isActive) ...[
                  const SizedBox(height: 12),
                  MeowPill(
                    spot.statusReason != null && spot.statusReason!.trim().isNotEmpty
                        ? 'Sementara ditutup: ${spot.statusReason}'
                        : 'Pengajuan baru dinonaktifkan sementara',
                    color: MeowStyle.peach,
                    icon: Icons.pause_circle_outline_rounded,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const IconBubble(Icons.pets_rounded, size: 36),
                      const SizedBox(height: 14),
                      Text(
                        spot.verifiedCount14Days == null
                            ? '—'
                            : '${spot.verifiedCount14Days}x',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Aktivitas terverifikasi',
                        style: TextStyle(fontSize: 12, color: MeowStyle.brown),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        '24 jam terakhir',
                        style: TextStyle(
                          fontSize: 11,
                          color: MeowStyle.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const IconBubble(
                        Icons.schedule_rounded,
                        color: MeowStyle.lilac,
                        foreground: MeowStyle.ink,
                        size: 36,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        relativeTime(spot.lastFedAt),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        spot.lastFedSentence,
                        style: const TextStyle(
                          fontSize: 11,
                          color: MeowStyle.brown,
                        ),
                      ),
                      if (spot.hasPendingReview) ...[
                        const SizedBox(height: 6),
                        const MeowPill(
                          'Ada pengajuan menunggu verifikasi',
                          color: Color(0xFFFFF4E5),
                          foreground: Color(0xFFD97706),
                          icon: Icons.hourglass_top_rounded,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        spot.aggregateUpdatedAt == null
                            ? 'Agregat belum tersedia'
                            : 'Data ${relativeTime(spot.aggregateUpdatedAt)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: MeowStyle.brown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const GlassCard(
            color: Color(0xFFFFE8DC),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBubble(
                  Icons.restaurant_rounded,
                  color: MeowStyle.orange,
                  foreground: Colors.white,
                  size: 36,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tips teman kucing',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Periksa mangkuk terlebih dahulu. Gunakan pakan yang sesuai, jaga kebersihan, dan dokumentasikan kegiatanmu.',
                        style: TextStyle(
                          fontSize: 13,
                          color: MeowStyle.orangeDark,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (spot.cats.isNotEmpty) ...[
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(
                    'Kucing di spot ini',
                    icon: Icons.pets_rounded,
                    trailing: MeowPill(
                      '${spot.cats.length} kucing',
                      color: MeowStyle.peach,
                      foreground: MeowStyle.orangeDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ketuk foto kucing untuk melihat detail profilnya.',
                    style: TextStyle(fontSize: 11.5, color: MeowStyle.brown),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 204,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: spot.cats.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final cat = spot.cats[index];
                        return _SpotCatPhotoCard(
                          cat: cat,
                          isDemo: provider.isDemo,
                          onTap: () => _showCatDetailModal(
                            context,
                            cat,
                            isDemo: provider.isDemo,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (provider.isDemo) ...[
            const SizedBox(height: 16),
            const GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle('Fasilitas spot ini'),
                  SizedBox(height: 13),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MeowPill(
                        'Mangkuk air bersih',
                        icon: Icons.water_drop_outlined,
                      ),
                      MeowPill('Atap pelindung', icon: Icons.roofing_rounded),
                      MeowPill(
                        'Area terawat',
                        icon: Icons.cleaning_services_outlined,
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Informasi fasilitas contoh untuk pratinjau.',
                    style: TextStyle(fontSize: 10, color: MeowStyle.brown),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Jumlah aktivitas tidak menunjukkan jumlah pakan yang dimakan atau tingkat lapar kucing.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: MeowStyle.brown, height: 1.5),
          ),
        ],
      ),
    );
  }

  void _showCatDetailModal(
    BuildContext context,
    SpotCatInfo cat, {
    required bool isDemo,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(sheetCtx).padding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2D9CE),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    _CatPhotoView(
                      cat: cat,
                      isDemo: isDemo,
                      height: 224,
                      width: double.infinity,
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.16),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.48),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          cat.uniqueCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton(
                        tooltip: 'Tutup detail kucing',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.9),
                          foregroundColor: MeowStyle.ink,
                        ),
                        onPressed: () => Navigator.pop(sheetCtx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 12,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                if (cat.colorPattern != null &&
                                    cat.colorPattern!.trim().isNotEmpty)
                                  Text(
                                    cat.colorPattern!,
                                    style: const TextStyle(
                                      color: Color(0xFFFDEBD8),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          MeowPill(
                            cat.healthLabel,
                            color: cat.isHealthy
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEF3C7),
                            foreground: cat.isHealthy
                                ? MeowStyle.green
                                : const Color(0xFFB45309),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CatMetaChip(
                    icon: cat.gender == 'FEMALE'
                        ? Icons.female_rounded
                        : Icons.male_rounded,
                    label: cat.genderLabel,
                  ),
                  _CatMetaChip(
                    icon: Icons.cake_outlined,
                    label: cat.ageGroupLabel,
                  ),
                  _CatMetaChip(
                    icon: cat.isSterilized
                        ? Icons.verified_outlined
                        : Icons.info_outline_rounded,
                    label: cat.isSterilized ? 'Sudah steril' : 'Belum steril',
                  ),
                  if (cat.isVaccinated)
                    const _CatMetaChip(
                      icon: Icons.health_and_safety_outlined,
                      label: 'Sudah vaksin',
                    ),
                  if (cat.adoptionLabel != null)
                    _CatMetaChip(
                      icon: Icons.favorite_outline_rounded,
                      label: cat.adoptionLabel!,
                      highlighted: true,
                    ),
                ],
              ),
              if ((cat.temperament != null &&
                      cat.temperament!.trim().isNotEmpty) ||
                  (cat.description != null &&
                      cat.description!.trim().isNotEmpty)) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF7F2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEAE2D7)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tentang kucing ini',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: MeowStyle.brown,
                        ),
                      ),
                      if (cat.temperament != null &&
                          cat.temperament!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Karakter: ${cat.temperament}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: MeowStyle.orangeDark,
                          ),
                        ),
                      ],
                      if (cat.description != null &&
                          cat.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          cat.description!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: MeowStyle.ink,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: const BorderSide(color: Color(0xFFD8CCB9)),
                        foregroundColor: MeowStyle.ink,
                      ),
                      onPressed: () => Navigator.pop(sheetCtx),
                      child: const Text('Tutup'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: MeowStyle.orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        if (!isDemo && cat.id.isNotEmpty) {
                          context.push('/cats/${cat.id}');
                        } else {
                          context.go('/identify');
                        }
                      },
                      icon: const Icon(Icons.pets_rounded, size: 18),
                      label: Text(
                        !isDemo && cat.id.isNotEmpty
                            ? 'Profil Lengkap'
                            : 'Kenali Kucing',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotCatPhotoCard extends StatelessWidget {
  const _SpotCatPhotoCard({
    required this.cat,
    required this.isDemo,
    required this.onTap,
  });

  final SpotCatInfo cat;
  final bool isDemo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 162,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFEAE2D7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _CatPhotoView(
                      cat: cat,
                      isDemo: isDemo,
                      height: 122,
                      width: double.infinity,
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          cat.uniqueCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 9,
                      right: 9,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cat.isHealthy
                              ? MeowStyle.green
                              : const Color(0xFFF59E0B),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: MeowStyle.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              cat.colorPattern?.trim().isNotEmpty == true
                                  ? cat.colorPattern!
                                  : cat.ageGroupLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: MeowStyle.brown,
                              ),
                            ),
                          ],
                        ),
                        const Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Lihat detail',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: MeowStyle.orange,
                                ),
                              ),
                            ),
                            SizedBox(width: 2),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 10,
                              color: MeowStyle.orange,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatPhotoView extends StatelessWidget {
  const _CatPhotoView({
    required this.cat,
    required this.isDemo,
    required this.height,
    required this.width,
  });

  final SpotCatInfo cat;
  final bool isDemo;
  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fallbackAsset = Image.asset(
      cat.resolvedAsset,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: height,
        width: width,
        color: MeowStyle.peach,
        alignment: Alignment.center,
        child: const Icon(
          Icons.pets_rounded,
          color: MeowStyle.orangeDark,
          size: 36,
        ),
      ),
    );

    if (!isDemo && cat.photoUrl != null && cat.photoUrl!.isNotEmpty) {
      return Image.network(
        cat.photoUrl!,
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallbackAsset,
      );
    }

    return fallbackAsset;
  }
}

class _CatMetaChip extends StatelessWidget {
  const _CatMetaChip({
    required this.icon,
    required this.label,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? MeowStyle.peach : const Color(0xFFFAF7F2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted ? MeowStyle.orange : const Color(0xFFEAE2D7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: highlighted ? MeowStyle.orangeDark : MeowStyle.brown,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: highlighted ? MeowStyle.orangeDark : MeowStyle.ink,
            ),
          ),
        ],
      ),
    );
  }
}
