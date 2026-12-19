import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_feature.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../cat/data/cat_model.dart';
import '../../cat/logic/cat_provider.dart';
import '../../cat_adoption/logic/adoption_provider.dart';
import '../../cat_hunter/logic/cat_hunter_provider.dart';
import '../../cat_social/data/cat_social_models.dart';
import '../../cat_social/logic/cat_social_provider.dart';
import '../../feeding_spot/data/feeding_spot_model.dart';
import '../../feeding_spot/logic/feeding_spot_provider.dart';

enum _ExploreTab { all, cats, spots, zones, community }

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();
  _ExploreTab _tab = _ExploreTab.all;
  String _query = '';
  String? _selectedZoneName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAll(force: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll({required bool force}) async {
    final feeding = context.read<FeedingSpotProvider>();
    final cats = context.read<CatProvider>();
    final hunter = context.read<CatHunterProvider>();
    final social = context.read<CatSocialProvider>();
    final adoption = context.read<AdoptionProvider>();

    await Future.wait([
      feeding.fetchSpots(refresh: force),
      if (cats.cats.isEmpty || force) cats.fetchCats().catchError((_) {}),
      hunter.loadAll(force: force).catchError((_) {}),
      if (social.allCatalogCats.isEmpty || force)
        social.loadInitialData(refresh: force).catchError((_) {}),
      if (adoption.catalogCats.isEmpty || force)
        adoption.fetchCatalog().catchError((_) {}),
    ]);
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedZoneName = null;
      _tab = _ExploreTab.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final feeding = context.watch<FeedingSpotProvider>();
    final catProvider = context.watch<CatProvider>();
    final hunter = context.watch<CatHunterProvider>();
    final social = context.watch<CatSocialProvider>();
    final adoption = context.watch<AdoptionProvider>();

    final q = _query.trim().toLowerCase();
    final zoneFilter = _selectedZoneName?.toLowerCase();

    final allCats = _mergeCats(catProvider, social);
    final filteredCats = allCats.where((cat) {
      final zoneText = (cat.lastSeenLocationName ?? '').toLowerCase();
      final matchesZone =
          zoneFilter == null || _zoneMatches(zoneText, zoneFilter);
      final matchesQuery = q.isEmpty ||
          cat.name.toLowerCase().contains(q) ||
          (cat.uniqueCode ?? '').toLowerCase().contains(q) ||
          (cat.primaryColor ?? '').toLowerCase().contains(q) ||
          zoneText.contains(q);
      return matchesZone && matchesQuery;
    }).toList();

    final filteredSpots = feeding.spots.where((spot) {
      if (!spot.isActive) return false;
      final hay = '${spot.name} ${spot.code} ${spot.locationName}'.toLowerCase();
      final matchesZone = zoneFilter == null || _zoneMatches(hay, zoneFilter);
      final matchesQuery = q.isEmpty || hay.contains(q);
      return matchesZone && matchesQuery;
    }).toList();

    final filteredPosts = social.visiblePosts.where((post) {
      if (q.isEmpty) return true;
      return post.content.toLowerCase().contains(q) ||
          post.authorName.toLowerCase().contains(q) ||
          (post.catName ?? '').toLowerCase().contains(q);
    }).toList();

    final zones = hunter.territories;
    final adoptionCats = adoption.catalogCats.isNotEmpty
        ? adoption.catalogCats
              .where(
                (c) =>
                    q.isEmpty ||
                    c.name.toLowerCase().contains(q) ||
                    (c.colorPattern ?? '').toLowerCase().contains(q),
              )
              .toList()
        : const [];

    final isInitialLoading =
        feeding.isLoading &&
        catProvider.isLoading &&
        allCats.isEmpty &&
        feeding.spots.isEmpty;

    final hasNoResults = !isInitialLoading &&
        (_query.isNotEmpty || _selectedZoneName != null) &&
        filteredCats.isEmpty &&
        filteredSpots.isEmpty &&
        filteredPosts.isEmpty &&
        adoptionCats.isEmpty;

    final bottomPadding = math.max(MediaQuery.paddingOf(context).bottom, 84.0) + 24;

    return MeowPage(
      back: false,
      child: RefreshIndicator(
        color: MeowStyle.orange,
        onRefresh: () => _refreshAll(force: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Jelajah Kampus',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: MeowStyle.ink,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Temukan kucing, titik pakan resmi, dan zona di Telkom University.',
                style: TextStyle(
                  fontSize: 13,
                  color: MeowStyle.brown,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: kMeowWarmShadow,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _query = val),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari kucing, spot pakan, atau gedung...',
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      color: MeowStyle.brown,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: MeowStyle.orangeDark,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close_rounded, size: 19),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: kMeowCardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: kMeowCardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(
                        color: MeowStyle.orange,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _tabPill(_ExploreTab.all, 'Semua'),
                    _tabPill(_ExploreTab.cats, 'Kucing'),
                    _tabPill(_ExploreTab.spots, 'Spot Pakan'),
                    _tabPill(_ExploreTab.zones, 'Zona'),
                    _tabPill(_ExploreTab.community, 'Komunitas'),
                  ],
                ),
              ),
              if (_selectedZoneName != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: InputChip(
                    label: Text('Zona: $_selectedZoneName'),
                    labelStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: MeowStyle.orangeDark,
                    ),
                    backgroundColor: kMeowSoftTint,
                    deleteIconColor: MeowStyle.orangeDark,
                    side: const BorderSide(color: Color(0xFFF3D5BC)),
                    onDeleted: () => setState(() => _selectedZoneName = null),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (isInitialLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: LoadingIndicator(
                    message: 'Menyiapkan peta jelajah kampus',
                    compact: true,
                  ),
                )
              else if (hasNoResults)
                CatEmptyState(
                  title: 'Belum ketemu yang dicari',
                  subtitle:
                      'Coba kata kunci lain atau hapus filter zona untuk melihat seluruh isi kampus.',
                  actionLabel: 'Reset Pencarian',
                  onAction: _clearFilters,
                )
              else ...[
                if (_tab == _ExploreTab.all || _tab == _ExploreTab.zones) ...[
                  _ExploreSectionTitle(
                    title: 'Zona Kampus',
                    actionLabel: 'Meowtopia Game',
                    onAction: () => context.go('/hunter'),
                  ),
                  const SizedBox(height: 10),
                  if (zones.isEmpty)
                    CatSurfaceCard(
                      onTap: () => context.go('/hunter'),
                      child: const Row(
                        children: [
                          FeatureArtwork(
                            feature: AppFeature.hunter,
                            size: 40,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Masuk untuk melihat 4 zona wilayah kucing di Telkom University.',
                              style: TextStyle(
                                fontSize: 13,
                                color: MeowStyle.brown,
                                height: 1.4,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: MeowStyle.brown,
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        itemCount: zones.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final zone = zones[index];
                          final selected = _selectedZoneName == zone.name;
                          return _ZoneCard(
                            name: zone.name,
                            catsCount: zone.activeCatsCount,
                            hasUnvisited: zone.hasUnvisitedCatToday,
                            selected: selected,
                            onTap: () => setState(() {
                              _selectedZoneName = selected ? null : zone.name;
                            }),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 22),
                ],
                if (_tab == _ExploreTab.all || _tab == _ExploreTab.cats) ...[
                  _ExploreSectionTitle(
                    title: 'Kucing Kampus',
                    trailingCount: filteredCats.length,
                    actionLabel: 'Kenali QR',
                    onAction: () => context.go('/identify'),
                  ),
                  const SizedBox(height: 10),
                  if (filteredCats.isEmpty)
                    CatEmptyState(
                      title: 'Belum ada kucing di filter ini',
                      subtitle:
                          'Coba ubah pencarian atau jelajahi zona lainnya.',
                      actionLabel: _selectedZoneName != null || _query.isNotEmpty
                          ? 'Tampilkan Semua'
                          : null,
                      onAction: _selectedZoneName != null || _query.isNotEmpty
                          ? _clearFilters
                          : null,
                    )
                  else
                    _ExploreCatGrid(
                      cats: _tab == _ExploreTab.all
                          ? filteredCats.take(6).toList()
                          : filteredCats,
                      onOpenCat: (cat) {
                        catProvider.setSelectedCat(cat);
                        context.push('/cats/${cat.id}');
                      },
                    ),
                  const SizedBox(height: 22),
                ],
                if (_tab == _ExploreTab.all || _tab == _ExploreTab.spots) ...[
                  _ExploreSectionTitle(
                    title: 'Spot Pakan Resmi',
                    trailingCount: filteredSpots.length,
                    actionLabel: 'Peta interaktif',
                    onAction: () => context.go('/feeding'),
                  ),
                  const SizedBox(height: 10),
                  if (filteredSpots.isEmpty)
                    CatEmptyState(
                      title: 'Spot pakan tidak ditemukan',
                      subtitle:
                          'Buka peta lengkap untuk melihat seluruh titik pakan kampus.',
                      actionLabel: 'Buka Peta Spot',
                      onAction: () => context.go('/feeding'),
                    )
                  else
                    for (final spot in (_tab == _ExploreTab.all
                        ? filteredSpots.take(3)
                        : filteredSpots)) ...[
                      _ExploreSpotRow(
                        spot: spot,
                        onTap: () => context.push('/feeding/spots/${spot.id}'),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 14),
                ],
                if (_tab == _ExploreTab.all ||
                    _tab == _ExploreTab.community) ...[
                  _ExploreSectionTitle(
                    title: 'Adopsi & Komunitas',
                    actionLabel: 'Buka Komunitas',
                    onAction: () => context.go('/social'),
                  ),
                  const SizedBox(height: 10),
                  CatSurfaceCard(
                    radius: 20,
                    onTap: () => context.go('/adoption'),
                    child: Row(
                      children: [
                        const FeatureArtwork(
                          feature: AppFeature.adoption,
                          size: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Katalog Siap Adopsi',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: MeowStyle.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                adoptionCats.isNotEmpty
                                    ? '${adoptionCats.length} kucing menunggu rumah hangat.'
                                    : 'Cek kucing kampus yang siap diadopsi mahasiswa.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: MeowStyle.brown,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: MeowStyle.brown,
                        ),
                      ],
                    ),
                  ),
                  if (filteredPosts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    for (final post in filteredPosts.take(2)) ...[
                      _CommunitySnippetCard(
                        post: post,
                        onTap: () => context.push('/social/posts/${post.id}'),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabPill(_ExploreTab tab, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: MeowFilterPill(
        label: label,
        selected: _tab == tab,
        onTap: () => setState(() => _tab = tab),
      ),
    );
  }

  List<CatModel> _mergeCats(
    CatProvider catProvider,
    CatSocialProvider social,
  ) {
    if (catProvider.cats.isNotEmpty) return catProvider.cats;
    return social.allCatalogCats
        .map(
          (c) => CatModel(
            id: c.id,
            name: c.name,
            uniqueCode: c.uniqueCode,
            gender: c.gender,
            breed: c.furPattern,
            primaryColor: c.furColor,
            pattern: c.furPattern,
            sterilizationStatus: c.isSterilized == true,
            healthStatus: c.healthStatus,
            adoptionStatus: c.adoptionStatus,
            primaryPhotoUrl: c.photoUrl,
            lastSeenLocationName: c.zoneName,
          ),
        )
        .toList();
  }

  bool _zoneMatches(String target, String zoneName) {
    if (target.contains(zoneName)) return true;
    if (zoneName.contains('tult') &&
        (target.contains('tult') || target.contains('asrama'))) {
      return true;
    }
    if (zoneName.contains('fakultas') &&
        (target.contains('fit') ||
            target.contains('fik') ||
            target.contains('feb') ||
            target.contains('fks'))) {
      return true;
    }
    return false;
  }
}

class _ExploreSectionTitle extends StatelessWidget {
  const _ExploreSectionTitle({
    required this.title,
    this.trailingCount,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final int? trailingCount;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
              ),
              if (trailingCount != null && trailingCount! > 0) ...[
                const SizedBox(width: 7),
                Text(
                  '$trailingCount',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: MeowStyle.brown,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: MeowStyle.orangeDark,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: onAction,
            child: Text(
              actionLabel!,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({
    required this.name,
    required this.catsCount,
    required this.hasUnvisited,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final int catsCount;
  final bool hasUnvisited;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 158,
      child: CatSurfaceCard(
        color: selected ? kMeowSoftTint : Colors.white,
        borderColor: selected ? MeowStyle.orange : kMeowCardBorder,
        radius: 18,
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on_rounded,
                  size: 18,
                  color: selected ? MeowStyle.orange : MeowStyle.orangeDark,
                ),
                const Spacer(),
                if (hasUnvisited)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: MeowStyle.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  catsCount > 0 ? '$catsCount kucing tercatat' : 'Area kampus',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: MeowStyle.brown,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExploreCatGrid extends StatelessWidget {
  const _ExploreCatGrid({required this.cats, required this.onOpenCat});

  final List<CatModel> cats;
  final ValueChanged<CatModel> onOpenCat;

  String _fallbackAsset(CatModel cat) {
    final hay = '${cat.primaryColor ?? ''} ${cat.pattern ?? ''} ${cat.name}'
        .toLowerCase();
    if (hay.contains('hitam') || hay.contains('tuxedo')) {
      return 'assets/images/cat_hitam_happy.png';
    }
    if (hay.contains('putih') ||
        hay.contains('calico') ||
        hay.contains('mochi')) {
      return 'assets/images/cat_putih_happy.png';
    }
    return 'assets/images/cat_oren_head.png';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 290 ? 1 : 2;
        const spacing = 10.0;
        final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final cat in cats)
              SizedBox(
                width: width,
                child: CatSurfaceCard(
                  radius: 18,
                  padding: EdgeInsets.zero,
                  onTap: () => onOpenCat(cat),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 116,
                        width: double.infinity,
                        child: !AppConstants.demoMode &&
                                cat.primaryPhotoUrl != null &&
                                cat.primaryPhotoUrl!.isNotEmpty
                            ? Image.network(
                                cat.primaryPhotoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const ColoredBox(
                                  color: Color(0xFFF3EBE1),
                                  child: Center(
                                    child: Icon(
                                      Icons.pets_rounded,
                                      size: 32,
                                      color: Color(0xFFB58C6A),
                                    ),
                                  ),
                                ),
                              )
                            : AppConstants.demoMode
                            ? ColoredBox(
                                color: kMeowSoftTint,
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Image.asset(
                                    _fallbackAsset(cat),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              )
                            : const ColoredBox(
                                color: Color(0xFFF3EBE1),
                                child: Center(
                                  child: Icon(
                                    Icons.pets_rounded,
                                    size: 32,
                                    color: Color(0xFFB58C6A),
                                  ),
                                ),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: MeowStyle.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              cat.lastSeenLocationName ?? cat.genderLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: MeowStyle.brown,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ExploreSpotRow extends StatelessWidget {
  const _ExploreSpotRow({required this.spot, required this.onTap});

  final FeedingSpotModel spot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dotColor = spot.hasLowActivity
        ? MeowStyle.danger
        : spot.activityLabel.contains('≤3')
        ? MeowStyle.green
        : const Color(0xFFD97706);

    return CatSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          const FeatureArtwork(feature: AppFeature.feeding, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spot.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  spot.distanceLabel != null
                      ? '${spot.locationName} · ${spot.distanceLabel}'
                      : spot.locationName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: MeowStyle.brown,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            size: 19,
            color: MeowStyle.brown,
          ),
        ],
      ),
    );
  }
}

class _CommunitySnippetCard extends StatelessWidget {
  const _CommunitySnippetCard({required this.post, required this.onTap});

  final SocialPostModel post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CatSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  post.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
              ),
              Text(
                relativeTime(post.createdAt),
                style: const TextStyle(fontSize: 11.5, color: MeowStyle.brown),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            post.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              color: MeowStyle.brown,
              height: 1.45,
            ),
          ),
          if (post.catName != null && post.catName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Tentang ${post.catName!}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: MeowStyle.orangeDark,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
