import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/hub/cat_action_registry.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/cat_model.dart';
import '../logic/cat_provider.dart';

class CatDetailPage extends StatefulWidget {
  final String catId;

  const CatDetailPage({super.key, required this.catId});

  @override
  State<CatDetailPage> createState() => _CatDetailPageState();
}

class _CatDetailPageState extends State<CatDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CatProvider>().fetchCatDetail(widget.catId);
      }
    });
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode kucing $code disalin.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = context.watch<CatProvider>();

    if (catProvider.isLoading && catProvider.selectedCat == null) {
      return const MeowPage(
        title: 'Profil Kucing',
        child: LoadingIndicator(message: 'Memuat profil kucing...'),
      );
    }

    if (catProvider.errorMessage != null && catProvider.selectedCat == null) {
      return MeowPage(
        title: 'Profil Kucing',
        child: ErrorView(
          message: catProvider.errorMessage!,
          onRetry: () =>
              catProvider.fetchCatDetail(widget.catId, forceRefresh: true),
        ),
      );
    }

    final cat = catProvider.selectedCat;
    if (cat == null) {
      return MeowPage(
        title: 'Profil Kucing',
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: GlassCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const IconBubble(Icons.pets_rounded, size: 52),
                  const SizedBox(height: 14),
                  const Text(
                    'Profil kucing tidak ditemukan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pastikan kode QR masih aktif atau coba pindai ulang dari kalung kucing.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: MeowStyle.brown,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  MeowButton(
                    label: 'Kembali ke Pemindai',
                    icon: Icons.qr_code_scanner_rounded,
                    onPressed: () => context.go('/identify'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final hubActions = CatActionRegistry.all()
        .where((a) => a.id != 'social.review')
        .toList();

    return MeowPage(
      title: 'Profil Kucing',
      bottom: MeowButton(
        label: 'Lihat Ulasan & AI Overview',
        icon: Icons.auto_awesome_rounded,
        onPressed: () => context.push('/social/catalog/${cat.id}'),
      ),
      child: RefreshIndicator(
        onRefresh: () =>
            catProvider.fetchCatDetail(widget.catId, forceRefresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: MeowPage.scrollPadding(context, top: 8, bottom: 28),
          children: [
            _CatHeroCard(cat: cat, onCopyCode: _copyCode),
            const SizedBox(height: 16),
            _CatIdentityGridCard(cat: cat),
            const SizedBox(height: 16),
            _CatAboutCard(cat: cat),
            if (hubActions.isNotEmpty) ...[
              const SizedBox(height: 16),
              _CatHubActionsCard(catId: cat.id, actions: hubActions),
            ],
          ],
        ),
      ),
    );
  }
}

class _CatHeroCard extends StatelessWidget {
  const _CatHeroCard({required this.cat, required this.onCopyCode});

  final CatModel cat;
  final Future<void> Function(String code) onCopyCode;

  @override
  Widget build(BuildContext context) {
    final code = cat.uniqueCode?.trim();
    final isUrgent =
        cat.healthStatus.toUpperCase() == 'INJURED' ||
        cat.healthStatus.toUpperCase() == 'SICK';
    final healthBg = cat.isHealthy
        ? const Color(0xFFDCFCE7)
        : isUrgent
        ? const Color(0xFFFFE4E6)
        : const Color(0xFFFEF3C7);
    final healthFg = cat.isHealthy
        ? MeowStyle.green
        : isUrgent
        ? MeowStyle.danger
        : const Color(0xFFB45309);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x169D4300),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 292,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _CatPhotoView(cat: cat),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x40131B2E),
                      Colors.transparent,
                      Color(0xD9131B2E),
                    ],
                    stops: [0.0, 0.42, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (code != null && code.isNotEmpty)
                      InkWell(
                        onTap: () => onCopyCode(code),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.56),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.qr_code_2_rounded,
                                size: 14,
                                color: MeowStyle.peach,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                code,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.copy_rounded,
                                size: 12,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    MeowPill(
                      cat.healthLabel,
                      color: healthBg,
                      foreground: healthFg,
                      icon: cat.isHealthy
                          ? Icons.verified_rounded
                          : Icons.health_and_safety_rounded,
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat.displayColorPattern,
                      style: const TextStyle(
                        color: Color(0xFFFDEBD8),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (cat.lastSeenLocationName != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: MeowStyle.peach,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              cat.lastSeenLocationName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatIdentityGridCard extends StatelessWidget {
  const _CatIdentityGridCard({required this.cat});

  final CatModel cat;

  @override
  Widget build(BuildContext context) {
    final isFemale = cat.gender.toUpperCase() == 'FEMALE';
    final isMale = cat.gender.toUpperCase() == 'MALE';

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Identitas Kucing', icon: Icons.badge_outlined),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _IdentityTile(
                  icon: isFemale
                      ? Icons.female_rounded
                      : isMale
                      ? Icons.male_rounded
                      : Icons.pets_rounded,
                  label: 'Kelamin',
                  value: cat.genderLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _IdentityTile(
                  icon: Icons.cake_outlined,
                  label: 'Usia',
                  value: cat.ageGroupLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _IdentityTile(
                  icon: cat.sterilizationStatus
                      ? Icons.verified_outlined
                      : Icons.info_outline_rounded,
                  label: 'Sterilisasi',
                  value: cat.sterilizationStatus ? 'Sudah steril' : 'Belum steril',
                  accentColor: cat.sterilizationStatus ? MeowStyle.green : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _IdentityTile(
                  icon: cat.adoptionStatus.toUpperCase() == 'READY'
                      ? Icons.favorite_rounded
                      : Icons.home_outlined,
                  label: 'Status',
                  value: cat.adoptionLabel,
                  accentColor: cat.adoptionStatus.toUpperCase() == 'READY'
                      ? MeowStyle.orangeDark
                      : null,
                ),
              ),
            ],
          ),
          if (cat.isVaccinated) ...[
            const SizedBox(height: 12),
            const MeowPill(
              'Sudah divaksinasi',
              color: Color(0xFFE7F4EE),
              foreground: MeowStyle.green,
              icon: Icons.health_and_safety_outlined,
            ),
          ],
        ],
      ),
    );
  }
}

class _IdentityTile extends StatelessWidget {
  const _IdentityTile({
    required this.icon,
    required this.label,
    required this.value,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MeowStyle.lavender.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 18,
              color: accentColor ?? MeowStyle.orangeDark,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: MeowStyle.brown,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accentColor ?? MeowStyle.ink,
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

class _CatAboutCard extends StatelessWidget {
  const _CatAboutCard({required this.cat});

  final CatModel cat;

  @override
  Widget build(BuildContext context) {
    final desc = cat.description?.trim();
    final temperament = cat.temperament?.trim();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle('Tentang ${cat.name}', icon: Icons.pets_rounded),
          if (temperament != null && temperament.isNotEmpty) ...[
            const SizedBox(height: 12),
            MeowPill(
              'Karakter: $temperament',
              color: MeowStyle.peach,
              foreground: MeowStyle.orangeDark,
              icon: Icons.mood_rounded,
            ),
          ],
          const SizedBox(height: 12),
          Text(
            (desc != null && desc.isNotEmpty)
                ? desc
                : 'Belum ada catatan khusus untuk ${cat.name}. Bantu komunitas mengenalinya lebih dekat dengan meninggalkan ulasan.',
            style: const TextStyle(
              fontSize: 13.5,
              color: MeowStyle.ink,
              height: 1.6,
            ),
          ),
          if (cat.lastSeenLocationName != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFE4CC)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: MeowStyle.orangeDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Area terakhir terlihat: ${cat.lastSeenLocationName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: MeowStyle.orangeDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CatHubActionsCard extends StatelessWidget {
  const _CatHubActionsCard({required this.catId, required this.actions});

  final String catId;
  final List<CatActionSpec> actions;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Aksi Cepat', icon: Icons.bolt_rounded),
          const SizedBox(height: 6),
          const Text(
            'Lanjutkan kegiatan langsung untuk kucing ini.',
            style: TextStyle(fontSize: 12, color: MeowStyle.brown),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final action in actions)
                    SizedBox(
                      width: tileWidth,
                      child: Material(
                        color: MeowStyle.lavender.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => action.onTap(context, catId),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                IconBubble(action.icon, size: 34),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    action.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: MeowStyle.ink,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CatPhotoView extends StatelessWidget {
  const _CatPhotoView({required this.cat});

  final CatModel cat;

  @override
  Widget build(BuildContext context) {
    final url = cat.primaryPhotoUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          cat.resolvedFallbackAsset,
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(cat.resolvedFallbackAsset, fit: BoxFit.cover);
  }
}
