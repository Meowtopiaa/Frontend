import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/adoption_catalog_model.dart';
import '../logic/adoption_provider.dart';
import 'adoption_theme.dart';
import 'adoption_widgets.dart';

/// Layar 1: katalog kucing READY tanpa data pribadi (EN-12, ADP-05, CAT-09).
class AdoptionCatalogPage extends StatefulWidget {
  const AdoptionCatalogPage({super.key});

  @override
  State<AdoptionCatalogPage> createState() => _AdoptionCatalogPageState();
}

class _AdoptionCatalogPageState extends State<AdoptionCatalogPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<AdoptionProvider>();
      provider.fetchCatalog();
      provider.fetchMyApplications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdoptionProvider>();
    final cats = provider.catalogCats;

    return Scaffold(
      backgroundColor: AdoptionTheme.pageBg,
      appBar: AdoptionAppBar(
        title: 'Adopsi',
        actions: [
          AdoptionAppBarAction(
            icon: Icons.receipt_long_rounded,
            tooltip: 'Riwayat pengajuan',
            onPressed: () => _showApplicationsSheet(context, provider),
          ),
        ],
      ),
      body: AdoptionBackground(
        child: RefreshIndicator(
          color: AdoptionTheme.accent,
          onRefresh: () => provider.fetchCatalog(),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: adoptionScrollPadding(context),
                children: [
                  AdoptionHeroCard(
                    title: 'Cari teman di rumah',
                    message: 'Kucing di sini sudah dicek pengurus adopsi. '
                        'Isi form kelayakan dulu sebelum mengambil kucing.',
                    action: AdoptionHeroButton(
                      label: 'Isi form kelayakan',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () => context.push('/adoption/apply'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildShortcuts(context, provider),
                  const SizedBox(height: 24),
                  AdoptionSectionHeading(
                    'Siap diadopsi',
                    trailing: provider.isCatalogLoading ||
                            provider.catalogError != null
                        ? null
                        : '${cats.length} kucing',
                  ),
                  const SizedBox(height: 12),
                  _buildFilterRow(provider),
                  const SizedBox(height: 16),
                  if (provider.isCatalogLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: LoadingIndicator(message: 'Memuat kucing...'),
                    )
                  else if (provider.catalogError != null)
                    AdoptionErrorState(
                      message: provider.catalogError!,
                      onRetry: () => provider.fetchCatalog(),
                    )
                  else if (cats.isEmpty)
                    AdoptionEmptyState(
                      message: provider.catalogFilter.isEmpty
                          ? 'Belum ada kucing yang siap diadopsi'
                          : 'Tidak ada kucing yang cocok',
                      submessage: provider.catalogFilter.isEmpty
                          ? 'Cek lagi beberapa hari ke depan.'
                          : 'Coba ganti atau hapus filternya.',
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 14.0;
                        final width = constraints.maxWidth;
                        final columns = width >= 900
                            ? 4
                            : width >= 600
                                ? 3
                                : 2;
                        final itemWidth =
                            (width - gap * (columns - 1)) / columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final cat in cats)
                              SizedBox(
                                width: itemWidth,
                                child: _CatCard(
                                  cat: cat,
                                  onTap: () => _showCatSheet(context, cat),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShortcuts(BuildContext context, AdoptionProvider provider) {
    final tiles = [
      AdoptionQuickTile(
        icon: Icons.pets_rounded,
        color: MeowStyle.rose,
        title: 'Kucing saya',
        subtitle: 'Laporan kondisi dan pengembalian',
        onTap: () => context.push('/adoption/my-cats'),
      ),
      AdoptionQuickTile(
        icon: Icons.assignment_turned_in_rounded,
        color: MeowStyle.teal,
        title: 'Status kelayakan',
        subtitle: 'Riwayat form yang pernah dikirim',
        onTap: () => _showApplicationsSheet(context, provider),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(
            children: [tiles[0], const SizedBox(height: 10), tiles[1]],
          );
        }
        return Row(
          children: [
            Expanded(child: tiles[0]),
            const SizedBox(width: 12),
            Expanded(child: tiles[1]),
          ],
        );
      },
    );
  }

  /// Rincian kucing sebelum mengajukan. Kelayakan tidak mengikat kucing
  /// (ADP-02); kucing dipilih saat pindai QR pengambilan.
  void _showCatSheet(BuildContext context, AdoptionCatalogCat cat) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => _CatSheet(
        cat: cat,
        onApply: () {
          Navigator.pop(ctx);
          context.push(
            '/adoption/apply?cat_id=${Uri.encodeComponent(cat.id)}&name=${Uri.encodeComponent(cat.name)}',
          );
        },
      ),
    );
  }

  /// Filter di aplikasi. Mengetuk filter yang aktif akan mematikannya.
  Widget _buildFilterRow(AdoptionProvider provider) {
    final current = provider.catalogFilter;

    void apply({String? gender, String? ageGroup}) {
      provider.setCatalogFilter(
        AdoptionCatalogFilter(gender: gender, ageGroup: ageGroup),
      );
    }

    Widget pill(String label, bool selected, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: MeowFilterPill(label: label, selected: selected, onTap: onTap),
        );

    Widget genderPill(String label, String value) => pill(
          label,
          current.gender == value,
          () => apply(
            gender: current.gender == value ? null : value,
            ageGroup: current.ageGroup,
          ),
        );

    Widget agePill(String label, String value) => pill(
          label,
          current.ageGroup == value,
          () => apply(
            gender: current.gender,
            ageGroup: current.ageGroup == value ? null : value,
          ),
        );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          pill('Semua', current.isEmpty, () => apply()),
          genderPill('Jantan', 'MALE'),
          genderPill('Betina', 'FEMALE'),
          agePill('Anak', 'KITTEN'),
          agePill('Dewasa', 'ADULT'),
          agePill('Lansia', 'SENIOR'),
        ],
      ),
    );
  }

  void _showApplicationsSheet(BuildContext context, AdoptionProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final apps = provider.myApplications;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.paddingOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Riwayat Pengajuan',
                    style: AdoptionTheme.titleStyle,
                  ),
                  CloseButton(),
                ],
              ),
              const SizedBox(height: 10),
              if (apps.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Belum ada pengajuan.',
                      style: AdoptionTheme.bodyStyle,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: apps.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 12, color: AdoptionTheme.divider),
                    itemBuilder: (_, index) {
                      final item = apps[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: item.status.backgroundColor,
                          child: Icon(
                            item.status.icon,
                            color: item.status.color,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          item.catName ?? 'Draf Pengajuan',
                          style: AdoptionTheme.subtitleStyle,
                        ),
                        subtitle: Text(
                          item.status.labelId,
                          style: AdoptionTheme.captionStyle
                              .copyWith(color: item.status.color),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: AdoptionTheme.textHint,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          context.push('/adoption/detail/${item.id}');
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// KARTU KUCING: foto penuh dengan nama di bawah, seperti kartu kucing Beranda
// ─────────────────────────────────────────────────────────────────────────────

String? _demoAsset(AdoptionCatalogCat cat) =>
    (cat.photoUrl == null || cat.photoUrl!.isEmpty) && AppConstants.demoMode
        ? adoptionDemoCatAsset(cat.name, cat.colorPattern)
        : null;

String _catMeta(AdoptionCatalogCat cat) => [
      if (cat.ageLabel != null) cat.ageLabel!,
      if (cat.isSterilized == true) 'Steril',
    ].join(' · ');

class _CatCard extends StatelessWidget {
  final AdoptionCatalogCat cat;
  final VoidCallback onTap;

  const _CatCard({required this.cat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final meta = _catMeta(cat);
    final asset = _demoAsset(cat);
    final hasPhoto = cat.photoUrl != null && cat.photoUrl!.isNotEmpty;

    return Semantics(
      button: true,
      label: '${cat.name}, ${cat.genderLabel}${meta.isEmpty ? '' : ', $meta'}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: .76,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x181F150E),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Material(
              color: AdoptionTheme.photoBg,
              child: InkWell(
                onTap: onTap,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasPhoto)
                      CachedNetworkImage(
                        imageUrl: cat.photoUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 480,
                        errorWidget: (_, __, ___) =>
                            const AdoptionPhotoPlaceholder(),
                      )
                    else if (asset != null)
                      Image.asset(asset, fit: BoxFit.cover, cacheWidth: 480)
                    else
                      const Padding(
                        padding: EdgeInsets.only(bottom: 40),
                        child: AdoptionPhotoPlaceholder(iconSize: 40),
                      ),
                    const IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x12000000),
                              Colors.transparent,
                              Color(0x451A120B),
                              Color(0xE01A120B),
                            ],
                            stops: [0, .42, .68, 1],
                          ),
                        ),
                      ),
                    ),
                    if (cat.gender == 'MALE' || cat.gender == 'FEMALE')
                      Positioned(
                        top: 10,
                        right: 10,
                        child: _GenderBadge(female: cat.gender == 'FEMALE'),
                      ),
                    Positioned(
                      left: 13,
                      right: 13,
                      bottom: 13,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cat.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -.4,
                              height: 1.15,
                            ),
                          ),
                          if (meta.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFF3E7DC),
                              ),
                            ),
                          ],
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

class _GenderBadge extends StatelessWidget {
  final bool female;

  const _GenderBadge({required this.female});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .9),
        shape: BoxShape.circle,
      ),
      child: Icon(
        female ? Icons.female_rounded : Icons.male_rounded,
        size: 16,
        color: female ? const Color(0xFFE11D48) : const Color(0xFF2563EB),
      ),
    );
  }
}

/// Lembar rincian kucing: foto, sifat, ciri, lalu tombol ajukan.
class _CatSheet extends StatelessWidget {
  final AdoptionCatalogCat cat;
  final VoidCallback onApply;

  const _CatSheet({required this.cat, required this.onApply});

  @override
  Widget build(BuildContext context) {
    final facts = <(IconData, String)>[
      (
        cat.gender == 'FEMALE' ? Icons.female_rounded : Icons.male_rounded,
        cat.genderLabel,
      ),
      if (cat.ageLabel != null) (Icons.cake_outlined, cat.ageLabel!),
      if (cat.colorPattern != null) (Icons.palette_outlined, cat.colorPattern!),
      if (cat.isSterilized == true)
        (Icons.health_and_safety_outlined, 'Sudah steril'),
    ];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AdoptionTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CatPhotoBox(
                photoUrl: cat.photoUrl,
                fallbackAsset: _demoAsset(cat),
                aspectRatio: 16 / 10,
                borderRadius: BorderRadius.circular(22),
              ),
              const SizedBox(height: 16),
              Text(cat.name, style: AdoptionTheme.headlineStyle),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (icon, label) in facts)
                    MeowPill(
                      label,
                      icon: icon,
                      color: AdoptionTheme.photoBg,
                      foreground: AdoptionTheme.textSub,
                    ),
                ],
              ),
              if (cat.description != null) ...[
                const SizedBox(height: 14),
                Text(
                  cat.description!,
                  style: AdoptionTheme.bodyStyle.copyWith(
                    color: AdoptionTheme.textMain,
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const AdoptionBanner(
                icon: Icons.info_outline_rounded,
                message: 'Form kelayakan tidak mengikat kucing ini. Kucing '
                    'dipilih saat kamu memindai QR kalungnya di pos adopsi.',
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: AdoptionPrimaryButton(
                  label: 'Ajukan adopsi',
                  icon: Icons.favorite_rounded,
                  onPressed: onApply,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
