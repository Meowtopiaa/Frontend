import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/hub/cat_action_registry.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../cat_social/logic/cat_social_provider.dart';
import '../data/cat_model.dart';
import '../logic/cat_provider.dart';

class CatDetailPage extends StatefulWidget {
  final String catId;

  const CatDetailPage({super.key, required this.catId});

  @override
  State<CatDetailPage> createState() => _CatDetailPageState();
}

class _CatDetailPageState extends State<CatDetailPage> {
  static const _canvasBg = Color(0xFFFFFBF7);
  static const _heroBg = Color(0xFFFFEFE0);
  static const _inkPrimary = Color(0xFF231914);
  static const _inkSecondary = Color(0xFF5C4B40);
  static const _aboutBg = Color(0xFFFFF4E8);
  static const _aboutBorder = Color(0xFFFFE1C4);
  static const _surfaceBorder = Color(0xFFF0E6DC);

  final PageController _galleryController = PageController();
  int _activePhotoIndex = 0;
  bool _localLiked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CatProvider>().fetchCatDetail(widget.catId);
      }
    });
  }

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  CatSocialProvider? _maybeWatchSocial(BuildContext context) {
    try {
      return Provider.of<CatSocialProvider>(context);
    } catch (_) {
      return null;
    }
  }

  Future<void> _toggleFavorite(CatModel cat, CatSocialProvider? social) async {
    HapticFeedback.lightImpact();
    final socialCat = social?.catalogCatById(cat.id);
    if (social != null && socialCat != null) {
      await social.toggleCatLike(cat.id);
      return;
    }
    setState(() => _localLiked = !_localLiked);
  }

  Future<void> _copyCode(String code) async {
    HapticFeedback.lightImpact();
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode kucing $code disalin.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openLightbox(CatModel cat, int initialIndex) {
    if (!AppConstants.demoMode && cat.galleryUrls.isEmpty) return;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.94),
      builder: (_) => _CatPhotoLightbox(
        cat: cat,
        photoUrls: cat.galleryUrls,
        initialIndex: initialIndex,
      ),
    );
  }

  void _openAboutSheet(CatModel cat) {
    final desc = cat.description?.trim();
    final traits = cat.temperamentTags;
    final special = cat.specialNeeds?.trim();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _canvasBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5D7C9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Tentang ${cat.name}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _inkPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              if (traits.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final trait in traits)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _aboutBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _aboutBorder),
                        ),
                        child: Text(
                          trait,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: MeowStyle.orangeDark,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Text(
                (desc != null && desc.isNotEmpty)
                    ? desc
                    : 'Kucing kampus yang sering bermain di sekitar ${cat.lastSeenLocationName ?? 'Telkom University'}.',
                style: const TextStyle(
                  fontSize: 15,
                  color: _inkSecondary,
                  height: 1.55,
                ),
              ),
              if (cat.isVaccinated) ...[
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 17,
                      color: Color(0xFF15803D),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Sudah divaksinasi',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ],
              if (special != null && special.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Catatan khusus: $special',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: MeowStyle.orangeDark,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: MeowStyle.orange,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.pop(sheetCtx),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Warna & ikon lembut yang selaras dengan identitas 3D modul Meowtopia.
  (Color bg, Color fg) _actionPalette(String actionId) {
    if (actionId.contains('feeding')) {
      return (const Color(0xFFFFEFE0), const Color(0xFFEA580C));
    }
    if (actionId.contains('adopt')) {
      return (const Color(0xFFFFEEF2), const Color(0xFFE11D48));
    }
    if (actionId.contains('incident') || actionId.contains('report')) {
      return (const Color(0xFFEBF4FF), const Color(0xFF2563EB));
    }
    return (const Color(0xFFF3EEFF), const Color(0xFF6D28D9));
  }

  @override
  Widget build(BuildContext context) {
    final catProvider = context.watch<CatProvider>();
    final socialProvider = _maybeWatchSocial(context);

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
          child: CatEmptyState(
            title: 'Profil kucing tidak ditemukan',
            subtitle: 'Pastikan kode QR masih aktif atau coba pindai ulang.',
            actionLabel: 'Kembali ke Pemindai',
            onAction: () => context.go('/identify'),
          ),
        ),
      );
    }

    final socialCat = socialProvider?.catalogCatById(cat.id);
    final isLiked = socialCat?.isLiked ?? _localLiked;
    final hubActions = CatActionRegistry.all()
        .where((a) => a.id != 'social.review')
        .toList();
    final gallery = cat.galleryUrls;
    final photoCount = gallery.isEmpty ? 1 : gallery.length;
    final safeIndex = _activePhotoIndex.clamp(0, photoCount - 1);
    final code = cat.uniqueCode?.trim();
    final desc = cat.description?.trim();
    final aboutPreview = (desc != null && desc.isNotEmpty)
        ? desc
        : 'Kucing kampus ramah yang sering bermain di area ${cat.lastSeenLocationName ?? 'kampus'}.';
    final isReadyAdopt = cat.adoptionStatus.toUpperCase() == 'READY';

    return Scaffold(
      backgroundColor: _canvasBg,
      body: RefreshIndicator(
        color: MeowStyle.orange,
        onRefresh: () =>
            catProvider.fetchCatDetail(widget.catId, forceRefresh: true),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                // 1. Curved Arch Hero Area + Floating Back & Love Buttons
                RepaintBoundary(
                  child: _CurvedHeroPhoto(
                    cat: cat,
                    galleryUrls: gallery,
                    controller: _galleryController,
                    activeIndex: safeIndex,
                    isLiked: isLiked,
                    heroBg: _heroBg,
                    onPageChanged: (i) =>
                        setState(() => _activePhotoIndex = i),
                    onBack: () => context.canPop()
                        ? context.pop()
                        : context.go('/home'),
                    onToggleLike: () => _toggleFavorite(cat, socialProvider),
                    onTapPhoto: () => _openLightbox(cat, safeIndex),
                  ),
                ),

                // 2. Main Body Content (Meowtopia Warm Palette + Reference Layout)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name (NO 'Sehat' pill!) + subtle warm copyable code
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              cat.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 31,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                color: _inkPrimary,
                                height: 1.1,
                              ),
                            ),
                          ),
                          if (code != null && code.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Semantics(
                              button: true,
                              label: 'Salin kode $code',
                              child: Material(
                                color: _aboutBg,
                                borderRadius: BorderRadius.circular(999),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => _copyCode(code),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      code,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                        color: MeowStyle.orangeDark,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      // Pure location row (no coat pattern); wraps cleanly for long names
                      if (cat.lastSeenLocationName?.trim().isNotEmpty ==
                          true) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.place_rounded,
                                size: 17,
                                color: MeowStyle.orange,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                cat.lastSeenLocationName!.trim(),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  color: _inkSecondary,
                                  height: 1.38,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Multi-photo thumbnails (only when cat has > 1 photo)
                      if (gallery.length > 1) ...[
                        const SizedBox(height: 16),
                        _GalleryThumbRow(
                          urls: gallery,
                          activeIndex: safeIndex,
                          onSelect: (index) {
                            HapticFeedback.selectionClick();
                            final reduceMotion =
                                MediaQuery.maybeDisableAnimationsOf(context) ??
                                false;
                            if (reduceMotion) {
                              _galleryController.jumpToPage(index);
                            } else {
                              _galleryController.animateToPage(
                                index,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                        ),
                      ],

                      const SizedBox(height: 18),

                      // "Tentang <Nama>" Warm Apricot-Cream Card (Meowtopia signature warmth)
                      Material(
                        color: _aboutBg,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _openAboutSheet(cat),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _aboutBorder),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Tentang ${cat.name}',
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                          color: _inkPrimary,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        aboutPreview,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: _inkSecondary,
                                          height: 1.48,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 22,
                                  color: MeowStyle.orangeDark,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // "Identitas Kucing" flat recessed read-only spec panel (contrasts with raised clickable actions below)
                      const Text(
                        'Identitas Kucing',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: _inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CatIdentityPanel(
                        isMale: cat.isMale,
                        isFemale: cat.isFemale,
                        genderLabel: cat.genderLabel,
                        ageGroupLabel: cat.ageGroupLabel,
                        isSterilized: cat.sterilizationStatus,
                        statusLabel: cat.adoptionLabel,
                        isReadyAdopt: isReadyAdopt,
                      ),

                      // "Aksi Cepat" Individual Clean Rows with Meowtopia Module Accents
                      if (hubActions.isNotEmpty) ...[
                        const SizedBox(height: 26),
                        const Text(
                          'Aksi Cepat',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: _inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < hubActions.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          () {
                            final colors = _actionPalette(hubActions[i].id);
                            return _QuickActionMeowRow(
                              icon: hubActions[i].icon,
                              label: hubActions[i].label,
                              iconBg: colors.$1,
                              iconFg: colors.$2,
                              borderColor: _surfaceBorder,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                hubActions[i].onTap(context, cat.id);
                              },
                            );
                          }(),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: _surfaceBorder)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 596),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MeowStyle.orange,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      elevation: 0,
                      textStyle: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      context.push('/social/catalog/${cat.id}');
                    },
                    icon: const Icon(Icons.forum_outlined, size: 18),
                    label: const Text('Lihat Ulasan & AI Overview'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CurvedHeroPhoto extends StatelessWidget {
  const _CurvedHeroPhoto({
    required this.cat,
    required this.galleryUrls,
    required this.controller,
    required this.activeIndex,
    required this.isLiked,
    required this.heroBg,
    required this.onPageChanged,
    required this.onBack,
    required this.onToggleLike,
    required this.onTapPhoto,
  });

  final CatModel cat;
  final List<String> galleryUrls;
  final PageController controller;
  final int activeIndex;
  final bool isLiked;
  final Color heroBg;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onBack;
  final VoidCallback onToggleLike;
  final VoidCallback onTapPhoto;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final screenW = MediaQuery.sizeOf(context).width;
    final heroHeight = (screenW * 0.82).clamp(290.0, 370.0) + topPad;
    final itemCount = galleryUrls.isEmpty ? 1 : galleryUrls.length;

    final fallback = AppConstants.demoMode
        ? Image.asset(
            cat.resolvedFallbackAsset,
            cacheWidth: 960,
            fit: BoxFit.cover,
          )
        : const ColoredBox(
            color: Color(0xFFF3EBE1),
            child: Center(
              child: Icon(
                Icons.pets_rounded,
                size: 56,
                color: Color(0xFFB58C6A),
              ),
            ),
          );

    Widget buildSlide(int index) => GestureDetector(
          onTap: onTapPhoto,
          child: galleryUrls.isNotEmpty
              ? Image.network(
                  galleryUrls[index],
                  cacheWidth: 960,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                )
              : fallback,
        );

    return SizedBox(
      height: heroHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipPath(
            clipper: _BottomArchClipper(),
            child: Container(
              color: heroBg,
              child: itemCount > 1
                  ? PageView.builder(
                      controller: controller,
                      itemCount: itemCount,
                      onPageChanged: onPageChanged,
                      itemBuilder: (_, index) => buildSlide(index),
                    )
                  : buildSlide(0),
            ),
          ),

          // Floating Back (top-left) & Love/Favorite (top-right)
          Positioned(
            top: topPad + 12,
            left: 18,
            right: 18,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _FloatingCircleButton(
                  tooltip: 'Kembali',
                  onTap: onBack,
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    size: 21,
                    color: Color(0xFF231914),
                  ),
                ),
                _FloatingCircleButton(
                  tooltip: isLiked ? 'Hapus dari favorit' : 'Sukai kucing ini',
                  onTap: onToggleLike,
                  child: AnimatedScale(
                    scale: isLiked ? 1.12 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    child: Icon(
                      isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 21,
                      color: isLiked
                          ? const Color(0xFFE11D48)
                          : const Color(0xFF231914),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (itemCount > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 30,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.44),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < itemCount; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                          width: i == activeIndex ? 14 : 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: i == activeIndex
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const curveDepth = 24.0;
    return Path()
      ..lineTo(0, size.height - curveDepth)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + curveDepth * 0.7,
        size.width,
        size.height - curveDepth,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _FloatingCircleButton extends StatelessWidget {
  const _FloatingCircleButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.94),
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: const Color(0x1E9D4300),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Center(child: child)),
        ),
      ),
    );
  }
}

/// Panel ringkas datar & sedikit lebih gelap agar jelas bersifat info (bukan tombol).
/// Dipakai bersama oleh CatDetailPage dan modal detail kucing di FeedingSpotDetailPage.
class CatIdentityPanel extends StatelessWidget {
  const CatIdentityPanel({
    super.key,
    required this.isMale,
    required this.isFemale,
    required this.genderLabel,
    required this.ageGroupLabel,
    required this.isSterilized,
    required this.statusLabel,
    required this.isReadyAdopt,
  });

  final bool isMale;
  final bool isFemale;
  final String genderLabel;
  final String ageGroupLabel;
  final bool isSterilized;
  final String statusLabel;
  final bool isReadyAdopt;

  static const _dividerColor = Color(0xFFE3D8CA);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF2EBE2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6DBD0)),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _IdentitySpecCell(
                    icon: isFemale
                        ? Icons.female_rounded
                        : isMale
                        ? Icons.male_rounded
                        : Icons.pets_rounded,
                    iconColor: isFemale
                        ? const Color(0xFFC82852)
                        : isMale
                        ? const Color(0xFF2B60C7)
                        : const Color(0xFF8C5327),
                    label: 'Kelamin',
                    value: genderLabel,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: _dividerColor,
                ),
                Expanded(
                  child: _IdentitySpecCell(
                    icon: Icons.cake_outlined,
                    iconColor: const Color(0xFFB5620A),
                    label: 'Kategori Usia',
                    value: ageGroupLabel,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _dividerColor),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _IdentitySpecCell(
                    icon: isSterilized
                        ? Icons.verified_outlined
                        : Icons.health_and_safety_outlined,
                    iconColor: isSterilized
                        ? const Color(0xFF1F7A4C)
                        : const Color(0xFF7B6759),
                    label: 'Sterilisasi',
                    value: isSterilized ? 'Sudah steril' : 'Belum steril',
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: _dividerColor,
                ),
                Expanded(
                  child: _IdentitySpecCell(
                    icon: isReadyAdopt
                        ? Icons.favorite_outline_rounded
                        : Icons.pets_rounded,
                    iconColor: isReadyAdopt
                        ? const Color(0xFFC82852)
                        : const Color(0xFF8C5327),
                    label: 'Status',
                    value: statusLabel,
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

class _IdentitySpecCell extends StatelessWidget {
  const _IdentitySpecCell({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6F1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF7B6759),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF231914),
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

class _QuickActionMeowRow extends StatelessWidget {
  const _QuickActionMeowRow({
    required this.icon,
    required this.label,
    required this.iconBg,
    required this.iconFg,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconBg;
  final Color iconFg;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x149D4300),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: iconFg),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF231914),
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 21,
                  color: Color(0xFF8A7566),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GalleryThumbRow extends StatelessWidget {
  const _GalleryThumbRow({
    required this.urls,
    required this.activeIndex,
    required this.onSelect,
  });

  final List<String> urls;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final selected = index == activeIndex;
          return GestureDetector(
            onTap: () => onSelect(index),
            child: Container(
              width: 54,
              height: 54,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? MeowStyle.orange
                      : const Color(0xFFEDE1D5),
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.network(
                  urls[index],
                  cacheWidth: 160,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CatPhotoLightbox extends StatefulWidget {
  const _CatPhotoLightbox({
    required this.cat,
    required this.photoUrls,
    required this.initialIndex,
  });

  final CatModel cat;
  final List<String> photoUrls;
  final int initialIndex;

  @override
  State<_CatPhotoLightbox> createState() => _CatPhotoLightboxState();
}

class _CatPhotoLightboxState extends State<_CatPhotoLightbox> {
  late final PageController _controller;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.photoUrls.isEmpty ? 1 : widget.photoUrls.length;
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: count,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (context, index) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: widget.photoUrls.isNotEmpty
                    ? Image.network(
                        widget.photoUrls[index],
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => AppConstants.demoMode
                            ? Image.asset(
                                widget.cat.resolvedFallbackAsset,
                                fit: BoxFit.contain,
                              )
                            : const Icon(
                                Icons.pets_rounded,
                                size: 56,
                                color: Colors.white54,
                              ),
                      )
                    : AppConstants.demoMode
                    ? Image.asset(
                        widget.cat.resolvedFallbackAsset,
                        fit: BoxFit.contain,
                      )
                    : const Icon(
                        Icons.pets_rounded,
                        size: 56,
                        color: Colors.white54,
                      ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  count > 1
                      ? '${widget.cat.name} · ${_current + 1}/$count'
                      : widget.cat.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup foto',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
