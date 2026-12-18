import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../cat/ui/cat_detail_page.dart';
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
              : CatEmptyState(
                  title: 'Spot tidak ditemukan',
                  subtitle:
                      provider.errorMessage ?? 'Spot mungkin sudah dinonaktifkan.',
                  actionLabel: 'Kembali ke daftar spot',
                  onAction: () => context.go('/feeding'),
                ),
        ),
      );
    }

    final description = spot.description?.trim();
    final showDescription = description != null &&
        description.isNotEmpty &&
        description.toLowerCase() != spot.locationName.trim().toLowerCase();
    final (statusIcon, statusIconColor, statusTextColor, statusLabel) =
        !spot.isActive
            ? (
                Icons.pause_circle_rounded,
                const Color(0xFF5C4B40),
                const Color(0xFF5C4B40),
                'Tutup sementara',
              )
            : spot.isFresh
            ? (
                Icons.pets_rounded,
                const Color(0xFF1F8248),
                const Color(0xFF196A3B),
                'Baru diisi',
              )
            : spot.isMediumActivity
            ? (
                Icons.pets_rounded,
                const Color(0xFFD47E08),
                const Color(0xFF965406),
                'Mungkin sedikit',
              )
            : (
                Icons.pets_rounded,
                const Color(0xFFD63A34),
                const Color(0xFFB72823),
                'Makanan kosong',
              );

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAF6F0),
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        leadingWidth: 60,
        titleSpacing: 12,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: MeowCircleButton(
              tooltip: 'Kembali',
              icon: Icons.arrow_back_rounded,
              onTap: () =>
                  context.canPop() ? context.pop() : context.go('/feeding'),
            ),
          ),
        ),
        title: const Text(
          'Detail Spot',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: Color(0xFF231914),
          ),
        ),
        centerTitle: false,
        actions: [
          Center(
            child: MeowCircleButton(
              tooltip: provider.isFavorite(spot.id)
                  ? 'Hapus dari favorit'
                  : 'Simpan ke favorit',
              icon: provider.isFavorite(spot.id)
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              iconColor: provider.isFavorite(spot.id)
                  ? MeowStyle.orange
                  : const Color(0xFF231914),
              onTap: () async {
                final err = await provider.toggleFavorite(spot.id);
                if (err != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err)),
                  );
                }
              },
            ),
          ),
          const SizedBox(width: 8),
          Center(
            child: MeowCircleButton(
              tooltip: 'Salin lokasi spot',
              icon: Icons.ios_share_rounded,
              iconSize: 18,
              onTap: () async {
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
            ),
          ),
          const SizedBox(width: 20),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            color: MeowStyle.orange,
            onRefresh: () => provider.fetchSpotDetail(widget.spotId),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              children: [
                SpotPhoto(
                  spot,
                  isDemo: provider.isDemo,
                  height: 180,
                  radius: 20,
                ),
              const SizedBox(height: 14),
              Text(
                spot.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF231914),
                  letterSpacing: -0.45,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1.5),
                    child: Icon(
                      Icons.place_rounded,
                      size: 15,
                      color: Color(0xFF8A7566),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      spot.distanceLabel != null
                          ? '${spot.locationName} · ${spot.distanceLabel}'
                          : spot.locationName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5C4B40),
                        height: 1.38,
                      ),
                    ),
                  ),
                ],
              ),
              if (!spot.isActive) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEFE3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    spot.statusReason != null &&
                            spot.statusReason!.trim().isNotEmpty
                        ? 'Sementara ditutup: ${spot.statusReason}'
                        : 'Pengajuan baru dinonaktifkan sementara.',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: MeowStyle.orangeDark,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF3ECE3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _SpotMetricCell(
                          icon: statusIcon,
                          iconColor: statusIconColor,
                          label: 'Kondisi',
                          value: statusLabel,
                          valueColor: statusTextColor,
                        ),
                      ),
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        indent: 10,
                        endIndent: 10,
                        color: Color(0xFFE3D8CA),
                      ),
                      Expanded(
                        child: _SpotMetricCell(
                          icon: Icons.schedule_rounded,
                          iconColor: MeowStyle.teal,
                          label: 'Terakhir diisi',
                          value: spot.lastFedShort,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (spot.cats.isNotEmpty) ...[
                const _SectionRule(),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Kucing di spot ini',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.25,
                          color: Color(0xFF231914),
                        ),
                      ),
                    ),
                    Text(
                      '${spot.cats.length} kucing',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF7B6759),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 148,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: spot.cats.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final cat = spot.cats[index];
                      return _SpotCatPhotoCard(
                        cat: cat,
                        isDemo: provider.isDemo,
                        onTap: () => _showCatDetailModal(
                          context,
                          cat,
                          locationName: spot.locationName,
                          isDemo: provider.isDemo,
                        ),
                      );
                    },
                  ),
                ),
              ],
              const _SectionRule(),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Lokasi di peta',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                        color: Color(0xFF231914),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: MeowStyle.orangeDark,
                      padding: const EdgeInsets.only(left: 8),
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => openFullScreenSpotMap(
                      context,
                      selectedId: spot.id,
                    ),
                    icon: const Icon(Icons.fullscreen_rounded, size: 16),
                    label: const Text(
                      'Layar penuh',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (showDescription) ...[
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF7B6759),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
              ] else
                const SizedBox(height: 10),
              CampusSpotMap(
                spots: provider.spots,
                selectedId: spot.id,
                isDemo: provider.isDemo,
                height: 224,
                heatmapPoints: provider.heatmapPoints,
                showHeatmap: provider.showHeatmap,
                onToggleHeatmap: provider.toggleHeatmap,
              ),
            ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEDE4DA))),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MeowStyle.orange,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: spot.isActive
                        ? () => context.push('/feeding/scan?spot_id=${spot.id}')
                        : null,
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                    label: Text(
                      spot.isActive
                          ? 'Pindai QR Spot'
                          : 'Spot sementara ditutup',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCatDetailModal(
    BuildContext context,
    SpotCatInfo cat, {
    required String locationName,
    required bool isDemo,
  }) {
    final desc = cat.description?.trim();
    final temperament = cat.temperament?.trim();
    final hasAbout = (desc != null && desc.isNotEmpty) ||
        (temperament != null && temperament.isNotEmpty);
    final isReadyAdopt = cat.adoptionStatus == 'READY';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Color(0xFFFFFBF7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          18 + MediaQuery.of(sheetCtx).padding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2D6C8),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  children: [
                    _CatPhotoView(
                      cat: cat,
                      isDemo: isDemo,
                      height: 220,
                      width: double.infinity,
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: MeowCircleButton(
                        tooltip: 'Tutup detail kucing',
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.pop(sheetCtx),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      cat.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: Color(0xFF231914),
                        height: 1.12,
                      ),
                    ),
                  ),
                  if (cat.uniqueCode.trim().isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF4E8),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFFFE1C4)),
                      ),
                      child: Text(
                        cat.uniqueCode,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: MeowStyle.orangeDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (locationName.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1.5),
                      child: Icon(
                        Icons.place_rounded,
                        size: 16,
                        color: MeowStyle.orange,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        locationName.trim(),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF5C4B40),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (hasAbout) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E8),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFFFE1C4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tentang kucing ini',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF231914),
                        ),
                      ),
                      if (temperament != null && temperament.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          temperament,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: MeowStyle.orangeDark,
                          ),
                        ),
                      ],
                      if (desc != null && desc.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          desc,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF5C4B40),
                            height: 1.48,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              const Text(
                'Identitas Kucing',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.25,
                  color: Color(0xFF231914),
                ),
              ),
              const SizedBox(height: 10),
              CatIdentityPanel(
                isMale: cat.gender == 'MALE',
                isFemale: cat.gender == 'FEMALE',
                genderLabel: cat.genderLabel,
                ageGroupLabel: cat.ageGroupLabel,
                isSterilized: cat.isSterilized,
                statusLabel: cat.adoptionLabel ?? 'Kucing kampus',
                isReadyAdopt: isReadyAdopt,
              ),
              if (cat.isVaccinated) ...[
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: Color(0xFF1F7A4C),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Sudah divaksinasi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F7A4C),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        shape: const StadiumBorder(),
                        side: const BorderSide(color: Color(0xFFDED2C4)),
                        foregroundColor: const Color(0xFF231914),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: () => Navigator.pop(sheetCtx),
                      child: const Text('Tutup'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        backgroundColor: MeowStyle.orange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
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
                      icon: const Icon(Icons.pets_rounded, size: 17),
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

class _SpotMetricCell extends StatelessWidget {
  const _SpotMetricCell({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFF231914),
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          FeatureArtwork.custom(icon: icon, color: iconColor, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF6D5A4E),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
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
    final isFemale = cat.gender == 'FEMALE';
    final isMale = cat.gender == 'MALE';

    return RepaintBoundary(
      child: SizedBox(
        width: 118,
        child: Container(
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x14231914)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
            color: const Color(0xFFF3EBE1),
            child: InkWell(
              onTap: onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _CatPhotoView(
                    cat: cat,
                    isDemo: isDemo,
                    height: 148,
                    width: double.infinity,
                  ),
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Color(0x451A120B),
                            Color(0xDE1A120B),
                          ],
                          stops: [0.46, 0.72, 1.0],
                        ),
                      ),
                    ),
                  ),
                  if (isMale || isFemale)
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.90),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isFemale ? Icons.female_rounded : Icons.male_rounded,
                          size: 13,
                          color: isFemale
                              ? const Color(0xFFE11D48)
                              : const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 9,
                    right: 9,
                    bottom: 9,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: Colors.white,
                            letterSpacing: -0.2,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          cat.ageGroupLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFFF3E7DC),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}

class _SectionRule extends StatelessWidget {
  const _SectionRule();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 22, bottom: 20),
      child: Divider(height: 1, thickness: 1, color: Color(0xFFE9DFD3)),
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
    final placeholder = Container(
      height: height,
      width: width,
      color: const Color(0xFFF3EBE1),
      alignment: Alignment.center,
      child: Icon(
        Icons.pets_rounded,
        color: const Color(0xFFB58C6A),
        size: height < 110 ? 28 : 36,
      ),
    );

    if (isDemo) {
      return Image.asset(
        cat.resolvedAsset,
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (cat.photoUrl != null && cat.photoUrl!.isNotEmpty) {
      return Image.network(
        cat.photoUrl!,
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    return placeholder;
  }
}
