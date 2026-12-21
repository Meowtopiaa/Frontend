import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/feeding_spot_model.dart';
import '../logic/feeding_spot_provider.dart';
import 'feeding_widgets.dart';

class FeedingSpotListPage extends StatefulWidget {
  const FeedingSpotListPage({super.key});

  @override
  State<FeedingSpotListPage> createState() => _FeedingSpotListPageState();
}

class _FeedingSpotListPageState extends State<FeedingSpotListPage> {
  static const _canvasBg = Color(0xFFFAF6F0);
  static const _inkPrimary = Color(0xFF231914);
  static const _inkMuted = Color(0xFF7B6759);
  static const _borderWarm = Color(0xFFEBE2D7);
  static const _pageSize = 15;

  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _filter = 'Semua';
  int _visibleLimit = _pageSize;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FeedingSpotProvider>();
      provider.fetchSpots();
      provider.fetchFavorites();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
      _visibleLimit = _pageSize;
    });
  }

  bool _matchesSpot(FeedingSpotProvider provider, FeedingSpotModel spot) {
    final normalizedQuery = _query.trim().toLowerCase();
    final matchesSearch = normalizedQuery.isEmpty ||
        '${spot.name} ${spot.locationName} ${spot.code}'
            .toLowerCase()
            .contains(normalizedQuery);
    final matchesFilter = switch (_filter) {
      'Makanan Kosong' => spot.isActive && spot.hasLowActivity,
      'Favorit' => provider.isFavorite(spot.id),
      _ => true,
    };
    return matchesSearch && matchesFilter;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedingSpotProvider>();
    final normalizedQuery = _query.trim();
    final spots = provider.spots
        .where((spot) => _matchesSpot(provider, spot))
        .toList();
    final visibleSpots = spots.length > _visibleLimit
        ? spots.sublist(0, _visibleLimit)
        : spots;
    final remainingCount = spots.length - visibleSpots.length;
    final (emptyTitle, emptySubtitle) = provider.spots.isEmpty
        ? (
            'Belum ada spot makan',
            'Spot pakan resmi kampus akan tampil di sini.',
          )
        : _filter == 'Favorit' && normalizedQuery.isEmpty
        ? (
            'Belum ada spot favorit',
            'Ketuk ikon hati di kartu spot untuk menyimpannya di sini.',
          )
        : _filter == 'Makanan Kosong' && normalizedQuery.isEmpty
        ? (
            'Semua spot sudah terisi',
            'Belum ada spot dengan makanan kosong saat ini.',
          )
        : (
            'Spot tidak ditemukan',
            'Coba kata kunci atau filter lain.',
          );
    final hasActiveFilter = _filter != 'Semua' || normalizedQuery.isNotEmpty;

    final bottomPad = 28 + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: _canvasBg,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF1E4),
              _canvasBg,
              _canvasBg,
            ],
            stops: [0, 0.24, 1],
          ),
        ),
        child: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: RefreshIndicator(
                  color: MeowStyle.orange,
                  onRefresh: () => provider.fetchSpots(refresh: true),
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(context),
                              const SizedBox(height: 16),
                              _buildSearchField(),
                              const SizedBox(height: 13),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                child: Row(
                                  children: [
                                    for (final label in const [
                                      'Semua',
                                      'Makanan Kosong',
                                      'Favorit',
                                    ])
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 8),
                                        child: MeowFilterPill(
                                          label: label,
                                          selected: _filter == label,
                                          onTap: () => setState(() {
                                            _filter = label;
                                            _visibleLimit = _pageSize;
                                          }),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (provider.spots.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _buildMapSection(context, provider, spots),
                              ],
                              const SizedBox(height: 22),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'Daftar spot',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: _inkPrimary,
                                        letterSpacing: -0.35,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${spots.length} lokasi',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: _inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ),
                      if (provider.isLoading && provider.spots.isEmpty)
                        const SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 32,
                          ),
                          sliver: SliverToBoxAdapter(child: LoadingIndicator()),
                        )
                      else if (provider.errorMessage != null &&
                          provider.spots.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverToBoxAdapter(
                            child: FeedingMessage(
                              provider.errorMessage!,
                              action: 'Coba lagi',
                              onAction: () =>
                                  provider.fetchSpots(refresh: true),
                            ),
                          ),
                        )
                      else if (spots.isEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverToBoxAdapter(
                            child: CatEmptyState(
                              title: emptyTitle,
                              subtitle: emptySubtitle,
                              actionLabel:
                                  hasActiveFilter ? 'Reset filter' : null,
                              onAction: hasActiveFilter
                                  ? () {
                                      _searchController.clear();
                                      setState(() {
                                        _filter = 'Semua';
                                        _query = '';
                                        _visibleLimit = _pageSize;
                                      });
                                    }
                                  : null,
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            0,
                            20,
                            remainingCount > 0 ? 12 : bottomPad,
                          ),
                          sliver: SliverList.separated(
                            itemCount: visibleSpots.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final spot = visibleSpots[index];
                              return RepaintBoundary(
                                child: _SpotDirectoryCard(
                                  spot: spot,
                                  isDemo: provider.isDemo,
                                  isFavorite: provider.isFavorite(spot.id),
                                  onToggleFavorite: () async {
                                    final err =
                                        await provider.toggleFavorite(spot.id);
                                    if (err != null && context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(err)),
                                      );
                                    }
                                  },
                                  onTap: () =>
                                      context.push('/feeding/spot/${spot.id}'),
                                ),
                              );
                            },
                          ),
                        ),
                      if (remainingCount > 0)
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(20, 4, 20, bottomPad),
                          sliver: SliverToBoxAdapter(
                            child: Center(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: _inkPrimary,
                                  side: const BorderSide(color: _borderWarm),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 11,
                                  ),
                                ),
                                onPressed: () => setState(
                                  () => _visibleLimit += _pageSize,
                                ),
                                child: Text(
                                  'Tampilkan lainnya ($remainingCount tersisa)',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (spots.isEmpty)
                        SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        MeowCircleButton(
          tooltip: 'Kembali',
          icon: Icons.arrow_back_rounded,
          onTap: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Spot Makan',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.55,
              color: _inkPrimary,
            ),
          ),
        ),
        MeowCircleButton(
          tooltip: 'Riwayat pemberian makan',
          icon: Icons.history_rounded,
          onTap: () => context.push('/feeding/history'),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    const pillRadius = BorderRadius.all(Radius.circular(999));
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() {
        _query = value;
        _visibleLimit = _pageSize;
      }),
      style: const TextStyle(fontSize: 14, color: _inkPrimary),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        hintText: 'Cari gedung atau nama spot',
        hintStyle: const TextStyle(fontSize: 13.5, color: _inkMuted),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: 14, right: 8),
          child: Icon(Icons.search_rounded, size: 20, color: _inkMuted),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 40,
          minHeight: 40,
        ),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: _clearSearch,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: _inkMuted,
                ),
              ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: _borderWarm),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: pillRadius,
          borderSide: BorderSide(color: MeowStyle.orange, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
      ),
    );
  }

  Widget _buildMapSection(
    BuildContext context,
    FeedingSpotProvider provider,
    List<FeedingSpotModel> spots,
  ) {
    return CampusSpotMap(
      spots: spots,
      isDemo: provider.isDemo,
      height: 244,
      heatmapPoints: provider.heatmapPoints,
      showHeatmap: provider.showHeatmap,
      onToggleHeatmap: provider.toggleHeatmap,
      onOpenFullScreen: () => openFullScreenSpotMap(
        context,
        filter: (spot) => _matchesSpot(provider, spot),
      ),
    );
  }
}

class _SpotDirectoryCard extends StatelessWidget {
  const _SpotDirectoryCard({
    required this.spot,
    required this.isDemo,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onTap,
  });

  final FeedingSpotModel spot;
  final bool isDemo;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEBE2D7)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    SpotPhoto(
                      spot,
                      isDemo: isDemo,
                      width: 102,
                      height: 88,
                      radius: 15,
                    ),
                    Positioned(
                      top: 1,
                      right: 1,
                      child: Semantics(
                        button: true,
                        toggled: isFavorite,
                        label: isFavorite
                            ? 'Hapus ${spot.name} dari favorit'
                            : 'Simpan ${spot.name} ke favorit',
                        child: Tooltip(
                          message: isFavorite
                              ? 'Hapus dari favorit'
                              : 'Simpan ke favorit',
                          child: InkResponse(
                            radius: 20,
                            onTap: onToggleFavorite,
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Center(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.95),
                                    shape: BoxShape.circle,
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x26231914),
                                        blurRadius: 4,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: SizedBox(
                                    width: 30,
                                    height: 30,
                                    child: Icon(
                                      isFavorite
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 16,
                                      color: isFavorite
                                          ? MeowStyle.orange
                                          : const Color(0xFF231914),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (spot.distanceLabel != null)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.5,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.58),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            spot.distanceLabel!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        spot.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF231914),
                          letterSpacing: -0.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1.5),
                            child: Icon(
                              Icons.place_rounded,
                              size: 13.5,
                              color: Color(0xFF9A8577),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              spot.locationName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF6D5A4E),
                                height: 1.32,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SpotFoodStatusPill(spot: spot, compact: true),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: Color(0xFF9A8577),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
