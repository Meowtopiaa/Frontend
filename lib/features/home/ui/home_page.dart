import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/app_feature.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../../cat/data/cat_model.dart';
import '../../cat/logic/cat_provider.dart';
import '../../cat_hunter/logic/cat_hunter_provider.dart';
import '../../cat_social/logic/cat_social_provider.dart';
import '../../feeding_spot/data/feeding_spot_model.dart';
import '../../feeding_spot/logic/feeding_spot_provider.dart';
import '../../feeding_spot/ui/feeding_widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _ambientMessages = [
    'Sedikit peduli, besar artinya untuk kucing kampus.',
    'Kalau lihat kucing sakit atau terluka, segera lapor ya.',
    'Pindai QR di titik pakan untuk mencatat kebaikanmu.',
    'Sudah sapa kucing di sekitar kampus hari ini?',
    'Yuk bantu isi mangkuk di spot pakan terdekat.',
  ];

  static const _purrMessages = [
    'Meong! Elusanmu bikin betah seharian.',
    'Prr... makasih sudah peduli kucing kampus!',
    'Senang banget disapa hari ini.',
  ];

  static const _dizzyMessages = [
    'Waduh pusing... kepalaku muter-muter meong!',
    'Huaa pusing, pelan-pelan dong elusnya!',
  ];

  Timer? _rotateTimer;
  Timer? _purrTimer;
  Timer? _dizzyTimer;
  final ValueNotifier<int> _messageIndex = ValueNotifier<int>(0);
  int _purrIndex = -1;
  int _dizzyIndex = -1;
  bool _isPurring = false;
  bool _isDizzy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startRotation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadHomeData(refresh: false);
    });
  }

  @override
  void dispose() {
    _rotateTimer?.cancel();
    _purrTimer?.cancel();
    _dizzyTimer?.cancel();
    _messageIndex.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startRotation();
    } else if (state == AppLifecycleState.paused) {
      _rotateTimer?.cancel();
    }
  }

  void _startRotation() {
    _rotateTimer?.cancel();
    _rotateTimer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (!mounted || _isPurring || _isDizzy) return;
      _messageIndex.value = (_messageIndex.value + 1) % _ambientMessages.length;
    });
  }

  Future<void> _loadHomeData({required bool refresh}) async {
    final auth = context.read<AuthProvider>();
    final feeding = context.read<FeedingSpotProvider>();
    final cats = context.read<CatProvider>();
    final hunter = context.read<CatHunterProvider>();
    final social = context.read<CatSocialProvider>();

    if (!auth.isAuthenticated) {
      await auth.checkAuthStatus();
      if (!mounted) return;
    }

    await Future.wait([
      feeding.fetchSpots(refresh: refresh),
      if (auth.isAuthenticated && !feeding.isDemo) ...[
        feeding.fetchMyActivities(silentAuthError: true),
        feeding.fetchFavorites(),
      ],
      if (cats.cats.isEmpty || refresh) cats.fetchCats().catchError((_) {}),
      hunter.loadAll(force: refresh).catchError((_) {}),
      if ((auth.isAuthenticated || social.isDemo) &&
          (social.allCatalogCats.isEmpty || refresh))
        social.loadInitialData(refresh: refresh).catchError((_) {}),
    ]);
  }

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _petOyen() {
    _purrTimer?.cancel();
    setState(() {
      _isDizzy = false;
      _isPurring = true;
      _purrIndex = (_purrIndex + 1) % _purrMessages.length;
    });
    _purrTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _isPurring = false);
    });
  }

  void _triggerDizzy() {
    _purrTimer?.cancel();
    _dizzyTimer?.cancel();
    setState(() {
      _isPurring = false;
      _isDizzy = true;
      _dizzyIndex = (_dizzyIndex + 1) % _dizzyMessages.length;
    });
    _dizzyTimer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _isDizzy = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final feeding = context.watch<FeedingSpotProvider>();
    final catProvider = context.watch<CatProvider>();
    final hunter = context.watch<CatHunterProvider>();
    final social = context.watch<CatSocialProvider>();

    final greeting = _timeGreeting();
    final rawName = user?.name.trim() ?? '';
    final firstName = rawName.isNotEmpty ? rawName.split(' ').first : null;
    final greetingLine = firstName != null
        ? '$greeting, $firstName!'
        : '$greeting!';

    final activeSpots = feeding.spots.where((s) => s.isActive).toList();
    final prioritySpots = activeSpots.where((s) => s.hasLowActivity).toList();
    final featuredSpots = prioritySpots.isNotEmpty
        ? prioritySpots.take(2).toList()
        : activeSpots.take(2).toList();

    final points = feeding.isDemo
        ? feeding.creditedPoints
        : (user?.pointsBalance ?? 0);
    final catItems = _resolveHomeCats(catProvider, social);
    final overrideMessage = _isDizzy && _dizzyIndex >= 0
        ? _dizzyMessages[_dizzyIndex]
        : _isPurring && _purrIndex >= 0
        ? _purrMessages[_purrIndex]
        : null;
    final bottomPadding =
        math.max(MediaQuery.paddingOf(context).bottom, 84.0) + 28;

    return MeowPage(
      back: false,
      child: RefreshIndicator(
        color: MeowStyle.orange,
        onRefresh: () => _loadHomeData(refresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Brand header bersih bergaya awal Meowtopia (tanpa profil & tanpa search bar)
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x209D4300),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 44,
                        height: 44,
                        cacheWidth: 96,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Meowtopia',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                            color: MeowStyle.ink,
                            height: 1.1,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Bersama Melindungi, Bersama Menyayangi.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: MeowStyle.brown,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // Main Card: Sapaan + teks berganti otomatis + maskot kucing Meowtopia hidup
              RepaintBoundary(
                child: _HomeHeroMainCard(
                  greetingLine: greetingLine,
                  ambientMessages: _ambientMessages,
                  messageIndex: _messageIndex,
                  overrideMessage: overrideMessage,
                  isPurring: _isPurring,
                  onPet: _petOyen,
                  onDizzy: _triggerDizzy,
                ),
              ),
              const SizedBox(height: 20),
              // 4 pintasan modul 3D (Komunitas & Pindai QR sudah di bottom bar)
              const RepaintBoundary(child: _Home3DShortcuts()),
              const SizedBox(height: 22),
              _HomeOverviewBento(
                redSpots: prioritySpots.length,
                catDexCollected: hunter.totalCatsCollected,
                catDexTotal: hunter.totalCatalogCats,
                points: points,
                isSignedIn: user != null || feeding.isDemo,
                onSpotsTap: () => context.go('/feeding'),
                onHunterTap: () => context.go('/hunter'),
                onPointsTap: () => (user != null || feeding.isDemo)
                    ? context.go('/activity')
                    : context.push('/login'),
              ),
              const SizedBox(height: 24),
              SectionTitle(
                'Spot yang perlu dilihat',
                trailing: TextButton(
                  onPressed: () => context.go('/feeding'),
                  child: const Text('Lihat semua'),
                ),
              ),
              const SizedBox(height: 10),
              if (feeding.isLoading && activeSpots.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: LoadingIndicator(
                    message: 'Mencari spot di sekitar kampus',
                    compact: true,
                    size: 122,
                  ),
                )
              else if (feeding.errorMessage != null && activeSpots.isEmpty)
                GlassCard(
                  child: Column(
                    children: [
                      Text(
                        feeding.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: MeowStyle.danger,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      MeowButton(
                        label: 'Coba lagi',
                        icon: Icons.refresh_rounded,
                        onPressed: () => feeding.fetchSpots(refresh: true),
                      ),
                    ],
                  ),
                )
              else if (featuredSpots.isEmpty)
                CatEmptyState(
                  title: 'Belum ada spot pakan aktif',
                  subtitle:
                      'Buka menu Spot Makan untuk melihat seluruh titik pakan di kampus.',
                  actionLabel: 'Buka Spot Makan',
                  onAction: () => context.go('/feeding'),
                )
              else
                for (final spot in featuredSpots) ...[
                  _SpotGlassRow(
                    spot: spot,
                    isDemo: feeding.isDemo,
                    onTap: () => context.push('/feeding/spots/${spot.id}'),
                  ),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 18),
              SectionTitle(
                'Kucing kampus',
                trailing: TextButton(
                  onPressed: () => context.go('/social'),
                  child: const Text('Lihat semua'),
                ),
              ),
              const SizedBox(height: 10),
              if (catProvider.isLoading && catItems.isEmpty)
                const SizedBox(
                  height: 120,
                  child: Center(
                    child: LoadingIndicator(
                      message: 'Memuat kucing kampus',
                      compact: true,
                      size: 110,
                    ),
                  ),
                )
              else if (catItems.isEmpty)
                CatEmptyState(
                  title: 'Katalog kucing belum dimuat',
                  subtitle:
                      'Buka Komunitas untuk melihat cerita dan katalog kucing kampus.',
                  actionLabel: 'Buka Komunitas',
                  onAction: () => context.go('/social'),
                )
              else
                SizedBox(
                  height: 222,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: catItems.length > 10 ? 10 : catItems.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, index) => _HomeCatGlassCard(
                      cat: catItems[index],
                      isDemo: feeding.isDemo,
                      onTap: () {
                        catProvider.setSelectedCat(catItems[index]);
                        context.push('/cats/${catItems[index].id}');
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<CatModel> _resolveHomeCats(
    CatProvider catProvider,
    CatSocialProvider social,
  ) {
    final List<CatModel> raw;
    if (catProvider.cats.isNotEmpty) {
      raw = List<CatModel>.of(catProvider.cats);
    } else if (social.allCatalogCats.isNotEmpty) {
      raw = social.allCatalogCats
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
    } else {
      return const [];
    }

    raw.sort((a, b) {
      final aHas = a.primaryPhotoUrl != null && a.primaryPhotoUrl!.isNotEmpty;
      final bHas = b.primaryPhotoUrl != null && b.primaryPhotoUrl!.isNotEmpty;
      if (aHas == bHas) return 0;
      return aHas ? -1 : 1;
    });
    return raw;
  }
}

/// Main Card Beranda: sapaan bersih, teks hangat berganti otomatis,
/// dan maskot kucing Meowtopia yang hidup (berkedip, menoleh, bermain serangga).
class _HomeHeroMainCard extends StatelessWidget {
  const _HomeHeroMainCard({
    required this.greetingLine,
    required this.ambientMessages,
    required this.messageIndex,
    required this.overrideMessage,
    required this.isPurring,
    required this.onPet,
    required this.onDizzy,
  });

  final String greetingLine;
  final List<String> ambientMessages;
  final ValueNotifier<int> messageIndex;
  final String? overrideMessage;
  final bool isPurring;
  final VoidCallback onPet;
  final VoidCallback onDizzy;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 310;
        final mascotSize = compact ? 92.0 : 114.0;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFA94D),
                Color(0xFFFF8A34),
                Color(0xFFF97316),
              ],
              stops: [0.0, 0.55, 1.0],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.72),
              width: 1.4,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2CF97316),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                // Cahaya lembut krem hangat di belakang maskot agar karakter kartun menyala ceria
                Positioned(
                  right: -20,
                  bottom: -24,
                  child: IgnorePointer(
                    child: Container(
                      width: 176,
                      height: 176,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.36),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -32,
                  top: -36,
                  child: IgnorePointer(
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 18 : 22,
                    20,
                    compact ? 10 : 14,
                    12,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                greetingLine,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 21 : 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 9),
                              SizedBox(
                                height: 44,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: messageIndex,
                                    builder: (context, idx, _) {
                                      final text =
                                          overrideMessage ?? ambientMessages[idx];
                                      return AnimatedSwitcher(
                                        duration: reduceMotion
                                            ? Duration.zero
                                            : const Duration(milliseconds: 360),
                                        switchInCurve: Curves.easeOutCubic,
                                        switchOutCurve: Curves.easeInCubic,
                                        transitionBuilder: (child, animation) {
                                          if (reduceMotion) return child;
                                          final slide = Tween<Offset>(
                                            begin: const Offset(0, 0.22),
                                            end: Offset.zero,
                                          ).animate(animation);
                                          return FadeTransition(
                                            opacity: animation,
                                            child: SlideTransition(
                                              position: slide,
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: Text(
                                          text,
                                          key: ValueKey(text),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFFFFF6EE),
                                            height: 1.42,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      LivingMeowMascot(
                        key: const ValueKey('home-living-mascot'),
                        size: mascotSize,
                        onPetted: onPet,
                        onDizzy: onDizzy,
                        mood: isPurring
                            ? CatCompanionMood.happy
                            : CatCompanionMood.curious,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 4 Pintasan modul 3D bergaya awal Meowtopia (Komunitas & Pindai QR sudah di bottom bar).
class _Home3DShortcuts extends StatelessWidget {
  const _Home3DShortcuts();

  static const _homeFeatures = [
    AppFeature.feeding,
    AppFeature.hunter,
    AppFeature.adoption,
    AppFeature.incident,
  ];

  String _shortLabel(AppFeature feature) => switch (feature) {
    AppFeature.feeding => 'Spot Makan',
    AppFeature.identification => 'Kenali QR',
    AppFeature.hunter => 'Meowtopia Game',
    AppFeature.adoption => 'Adopsi',
    AppFeature.incident => 'Lapor',
    AppFeature.social => 'Komunitas',
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final iconSize = (constraints.maxWidth / 4 - 16).clamp(48.0, 58.0);

        Widget buildTile(AppFeature feature) => Semantics(
          button: true,
          label: feature.label,
          child: InkWell(
            key: ValueKey('home-module-${feature.name}'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.go(feature.route),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FeatureArtwork(feature: feature, size: iconSize),
                  const SizedBox(height: 9),
                  Text(
                    _shortLabel(feature),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: MeowStyle.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final feature in _homeFeatures)
              Expanded(child: buildTile(feature)),
          ],
        );
      },
    );
  }
}

class _HomeOverviewBento extends StatelessWidget {
  const _HomeOverviewBento({
    required this.redSpots,
    required this.catDexCollected,
    required this.catDexTotal,
    required this.points,
    required this.isSignedIn,
    required this.onSpotsTap,
    required this.onHunterTap,
    required this.onPointsTap,
  });

  final int redSpots;
  final int catDexCollected;
  final int catDexTotal;
  final int points;
  final bool isSignedIn;
  final VoidCallback onSpotsTap;
  final VoidCallback onHunterTap;
  final VoidCallback onPointsTap;

  @override
  Widget build(BuildContext context) {
    final allSafe = redSpots == 0;
    final dexProgress = catDexTotal > 0
        ? (catDexCollected / catDexTotal).clamp(0.0, 1.0)
        : 0.0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 11,
            child: Column(
              children: [
                Expanded(
                  child: _BentoMetricCard(
                    background: allSafe
                        ? const Color(0xFFF3FBF5)
                        : const Color(0xFFFFF4F2),
                    borderColor: allSafe
                        ? const Color(0xFFD2EEDB)
                        : const Color(0xFFF7D5D0),
                    onTap: onSpotsTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: allSafe
                                    ? const Color(0xFFD9F3E2)
                                    : const Color(0xFFFCE0DC),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                allSafe
                                    ? Icons.check_rounded
                                    : Icons.place_rounded,
                                size: 15,
                                color: allSafe
                                    ? const Color(0xFF146C43)
                                    : const Color(0xFFB42318),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Spot Merah',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF231914),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: allSafe
                                  ? const Color(0xFF6FA986)
                                  : const Color(0xFFC2827A),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$redSpots',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  height: 0.95,
                                  letterSpacing: -1.0,
                                  color: Color(0xFF231914),
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                allSafe ? 'Semua terisi' : 'Pakan kosong',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: allSafe
                                      ? const Color(0xFF146C43)
                                      : const Color(0xFFB42318),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _BentoMetricCard(
                    background: const Color(0xFFF6F3FF),
                    borderColor: const Color(0xFFE2DAFA),
                    onTap: onHunterTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: Color(0xFFE8E0FD),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.catching_pokemon_rounded,
                                size: 15,
                                color: Color(0xFF5D3FD3),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Cat-Dex',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF231914),
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: Color(0xFF9A8AD4),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$catDexCollected',
                                style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                  letterSpacing: -0.9,
                                  color: Color(0xFF231914),
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (catDexTotal > 0)
                                Text(
                                  '/$catDexTotal',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF7B6BA8),
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: dexProgress,
                            minHeight: 4.5,
                            backgroundColor: const Color(0xFFE5DDFB),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF6A4CE0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 10,
            child: _PointsRewardCard(
              points: points,
              isSignedIn: isSignedIn,
              onTap: onPointsTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoMetricCard extends StatelessWidget {
  const _BentoMetricCard({
    required this.background,
    required this.borderColor,
    required this.onTap,
    required this.child,
  });

  final Color background;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PointsRewardCard extends StatelessWidget {
  const _PointsRewardCard({
    required this.points,
    required this.isSignedIn,
    required this.onTap,
  });

  final int points;
  final bool isSignedIn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF8EA), Color(0xFFFFE1B3), Color(0xFFFFD089)],
          stops: [0.0, 0.56, 1.0],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF5C37A)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1FD97706),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                right: -18,
                top: -18,
                child: IgnorePointer(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.34),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -14,
                bottom: -14,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.28,
                    child: const Icon(
                      Icons.pets_rounded,
                      size: 82,
                      color: Color(0x16B45309),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x33EA580C),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.stars_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Poin Saya',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF7A3A06),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (isSignedIn)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$points',
                              style: const TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                height: 0.95,
                                letterSpacing: -1.9,
                                color: Color(0xFF2B1B10),
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Text(
                              'poin',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF9A4D0E),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const Text(
                        'Masuk\nAkun',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          color: Color(0xFF2B1B10),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              isSignedIn ? 'Lihat riwayat' : 'Masuk dulu',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF7A3A06),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 13,
                            color: Color(0xFF9A4D0E),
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
    );
  }
}

class _SpotGlassRow extends StatelessWidget {
  const _SpotGlassRow({
    required this.spot,
    required this.isDemo,
    required this.onTap,
  });

  final FeedingSpotModel spot;
  final bool isDemo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locationText = spot.distanceLabel != null
        ? '${spot.locationName} · ${spot.distanceLabel}'
        : spot.locationName;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEFE6DC)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A231914),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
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
                  SpotPhoto(
                    spot,
                    isDemo: isDemo,
                    width: 74,
                    height: 70,
                    radius: 14,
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
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF231914),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.place_rounded,
                              size: 13,
                              color: Color(0xFF9A8577),
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                locationText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6D5A4E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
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
      ),
    );
  }
}

class _HomeCatGlassCard extends StatelessWidget {
  const _HomeCatGlassCard({
    required this.cat,
    required this.onTap,
    this.isDemo = false,
  });

  final CatModel cat;
  final VoidCallback onTap;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final isFemale = cat.isFemale;
    final isMale = cat.isMale;
    final location = cat.lastSeenLocationName?.trim();

    return RepaintBoundary(
      child: SizedBox(
        width: 162,
        height: 222,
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
              color: const Color(0xFFF6EFE7),
              child: InkWell(
                onTap: onTap,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Full-bleed portrait photo
                    if (!isDemo &&
                        cat.primaryPhotoUrl != null &&
                        cat.primaryPhotoUrl!.isNotEmpty)
                      Image.network(
                        cat.primaryPhotoUrl!,
                        cacheWidth: 360,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _CatCardPlaceholder(),
                      )
                    else if (isDemo)
                      Image.asset(
                        cat.resolvedFallbackAsset,
                        cacheWidth: 360,
                        fit: BoxFit.cover,
                      )
                    else
                      const _CatCardPlaceholder(),
                    // Warm editorial gradient scrim (bottom only so face stays luminous)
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
                            stops: [0.0, 0.42, 0.68, 1.0],
                          ),
                        ),
                      ),
                    ),
                    // Top badge: gender circle only
                    if (isMale || isFemale)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.90),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFemale
                                ? Icons.female_rounded
                                : Icons.male_rounded,
                            size: 16,
                            color: isFemale
                                ? const Color(0xFFE11D48)
                                : const Color(0xFF2563EB),
                          ),
                        ),
                      ),
                    // Bottom editorial name + location caption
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
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.4,
                              height: 1.15,
                            ),
                          ),
                          if (location != null && location.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_rounded,
                                  size: 12,
                                  color: Color(0xFFFFCBA4),
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFFF3E7DC),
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
          ),
        ),
      ),
    );
  }
}

class _CatCardPlaceholder extends StatelessWidget {
  const _CatCardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFFF3EBE1),
      child: Center(
        child: Padding(
          padding: EdgeInsets.only(bottom: 36),
          child: Icon(
            Icons.pets_rounded,
            size: 40,
            color: Color(0xFFB58C6A),
          ),
        ),
      ),
    );
  }
}
