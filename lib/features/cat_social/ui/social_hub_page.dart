import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../data/cat_social_models.dart';
import '../logic/cat_social_provider.dart';
import 'social_widgets.dart';

class SocialHubPage extends StatefulWidget {
  const SocialHubPage({super.key});

  @override
  State<SocialHubPage> createState() => _SocialHubPageState();
}

class _SocialHubPageState extends State<SocialHubPage> {
  int _activeTab = 0; // 0: Timeline Feed, 1: Katalog Official
  final _searchController = TextEditingController();
  String? _loadedUserId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final provider = context.read<CatSocialProvider>();
    final userId = auth.user?.id;

    if (!_initialized || userId != _loadedUserId) {
      _initialized = true;
      _loadedUserId = userId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (provider.isDemo || auth.isAuthenticated) {
          provider.loadInitialData(refresh: userId != null);
        } else {
          provider.clearSession();
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<CatSocialProvider>();
    final needsLogin =
        !provider.isDemo && (!auth.isAuthenticated || provider.requiresAuth);
    final unread = needsLogin ? 0 : provider.unreadNotificationsCount;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return MeowPage(
      back: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Fixed hover between Aktivitas (70%) and Profil (90%) -> centered at 80%
          const fabWidth = 114.0;
          final fabLeft = (constraints.maxWidth * 0.80 - fabWidth / 2)
              .clamp(16.0, constraints.maxWidth - fabWidth - 16.0);

          return Stack(
            children: [
              RefreshIndicator(
                onRefresh: () => provider.loadInitialData(refresh: true),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 140 + bottomPadding),
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Komunitas Kucing',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.7,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Timeline, Katalog Official & AI Overview',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: MeowStyle.brown,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!needsLogin)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconButton.filledTonal(
                                tooltip: 'Notifikasi Interaksi',
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: .9),
                                ),
                                onPressed: () =>
                                    context.push('/social/notifications'),
                                icon: const Icon(
                                  Icons.notifications_none_rounded,
                                ),
                              ),
                              if (unread > 0)
                                Positioned(
                                  top: 2,
                                  right: 2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: MeowStyle.danger,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$unread',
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
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (needsLogin)
                      CatEmptyState(
                        title: 'Masuk untuk bergabung di Komunitas',
                        subtitle:
                            'Lihat linimasa foto kucing kampus, baca ringkasan karakter, dan bagikan momenmu bersama teman kampus.',
                        actionLabel: 'Masuk ke akun',
                        onAction: () => context.push('/login'),
                      )
                    else ...[
                      // Segmented Tab Switcher (Clean text, no emojis)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: MeowStyle.lilac,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          children: [
                            _segmentButton(index: 0, label: 'Timeline Feed'),
                            _segmentButton(index: 1, label: 'Katalog Official'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (provider.isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: LoadingIndicator(
                            message: 'Memuat komunitas...',
                          ),
                        )
                      else if (provider.errorMessage != null &&
                          provider.visiblePosts.isEmpty &&
                          provider.filteredCatalogCats.isEmpty)
                        ErrorView(
                          message: provider.errorMessage!,
                          onRetry: () => provider.loadInitialData(refresh: true),
                        )
                      else if (_activeTab == 0)
                        ..._buildTimelineBody(provider)
                      else
                        ..._buildCatalogBody(provider),
                    ],
                  ],
                ),
              ),

              if (!needsLogin && _activeTab == 0)
                Positioned(
                  left: fabLeft,
                  bottom: 92 + bottomPadding,
                  width: fabWidth,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: MeowStyle.orange,
                      foregroundColor: Colors.white,
                      elevation: 6,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => context.push('/social/create'),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Posting',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _segmentButton({required int index, required String label}) {
    final active = _activeTab == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => setState(() => _activeTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x149D4300),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? MeowStyle.ink : MeowStyle.brown,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTimelineBody(CatSocialProvider provider) {
    final posts = provider.visiblePosts;
    final isCatOfDay = provider.timelineFilter == TimelineFilter.catOfDay;

    return [
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('Cat of the Day'),
            selected: isCatOfDay,
            selectedColor: MeowStyle.peach,
            showCheckmark: false,
            onSelected: (_) => provider.setTimelineFilter(TimelineFilter.catOfDay),
          ),
          ChoiceChip(
            label: const Text('Terbaru'),
            selected: !isCatOfDay,
            selectedColor: MeowStyle.peach,
            showCheckmark: false,
            onSelected: (_) => provider.setTimelineFilter(TimelineFilter.recent),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (posts.isEmpty)
        const GlassCard(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Belum ada postingan di timeline.',
                style: TextStyle(color: MeowStyle.brown),
              ),
            ),
          ),
        )
      else
        for (var i = 0; i < posts.length; i++) ...[
          _TimelinePostCard(
            post: posts[i],
            isTopHero: isCatOfDay && i == 0,
            onOpenDetail: () => context.push('/social/posts/${posts[i].id}'),
            onOpenCat: posts[i].catId != null
                ? () => context.push('/social/catalog/${posts[i].catId}')
                : null,
            onLike: () => provider.togglePostLike(posts[i].id),
            onShare: () => context.push('/social/posts/${posts[i].id}/share'),
          ),
          const SizedBox(height: 12),
        ],
    ];
  }

  List<Widget> _buildCatalogBody(CatSocialProvider provider) {
    final cats = provider.filteredCatalogCats;
    const zones = ['Semua', 'Terpopuler', 'TULT', 'GKU', 'FIT', 'Asrama'];

    return [
      TextField(
        controller: _searchController,
        onChanged: (v) => provider.setCatalogFilter(query: v),
        decoration: const InputDecoration(
          hintText: 'Cari nama kucing, warna bulu, atau zona (TULT)...',
          prefixIcon: Icon(Icons.search_rounded),
        ),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final z in zones)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(z),
                  selected: provider.catalogZone == z,
                  selectedColor: MeowStyle.peach,
                  showCheckmark: false,
                  onSelected: (_) => provider.setCatalogFilter(zone: z),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (cats.isEmpty)
        const GlassCard(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Tidak ada kucing di katalog yang sesuai pencarian.',
                style: TextStyle(color: MeowStyle.brown),
              ),
            ),
          ),
        )
      else
        for (final cat in cats) ...[
          _CatalogCatCard(
            cat: cat,
            onTap: () => context.push('/social/catalog/${cat.id}'),
            onLike: () => provider.toggleCatLike(cat.id),
          ),
          const SizedBox(height: 12),
        ],
    ];
  }
}

class _TimelinePostCard extends StatelessWidget {
  const _TimelinePostCard({
    required this.post,
    required this.isTopHero,
    required this.onOpenDetail,
    this.onOpenCat,
    required this.onLike,
    required this.onShare,
  });

  final SocialPostModel post;
  final bool isTopHero;
  final VoidCallback onOpenDetail;
  final VoidCallback? onOpenCat;
  final VoidCallback onLike;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      color: isTopHero ? const Color(0xFFFFF8F2) : null,
      onTap: onOpenDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isTopHero) ...[
            const MeowPill(
              'Cat of the Day',
              color: MeowStyle.orange,
              foreground: Colors.white,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              SocialAvatarBubble(
                name: post.authorName,
                avatarUrl: post.authorAvatarUrl,
                backgroundColor:
                    post.isPromoted ? MeowStyle.orangeDark : MeowStyle.orange,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            post.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        MeowPill(
                          post.authorRoleLabel,
                          color: post.isPromoted ? MeowStyle.peach : MeowStyle.lilac,
                          foreground: post.isPromoted
                              ? MeowStyle.orangeDark
                              : MeowStyle.brown,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      post.isPromoted
                          ? '${post.authorHandle} · Disarankan'
                          : '${post.authorHandle} · ${relativeTime(post.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post.content,
            style: const TextStyle(fontSize: 13.5, height: 1.48),
          ),
          if (post.catId != null ||
              (post.catName != null && post.catName!.isNotEmpty) ||
              (post.spotText != null && post.spotText!.isNotEmpty)) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (post.catId != null && post.catName != null)
                  InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: onOpenCat,
                    child: MeowPill(
                      post.catName!,
                      color: const Color(0xFFE5F8F5),
                      foreground: MeowStyle.green,
                    ),
                  )
                else if (post.catName != null && post.catName!.isNotEmpty && !post.isPromoted)
                  MeowPill(
                    post.catName!,
                    color: MeowStyle.lavender,
                    foreground: MeowStyle.brown,
                  ),
                if (post.spotText != null && post.spotText!.isNotEmpty)
                  MeowPill(
                    post.spotText!,
                    color: MeowStyle.background,
                    foreground: MeowStyle.brown,
                    icon: Icons.place_outlined,
                  ),
              ],
            ),
          ],
          if (post.imageUrl != null ||
              post.assetImage != null ||
              post.localImagePath != null) ...[
            const SizedBox(height: 12),
            SocialPhotoBox(
              imageUrl: post.imageUrl,
              assetImage: post.assetImage,
              localImagePath: post.localImagePath,
              height: 185,
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1, color: MeowStyle.lilac),
          const SizedBox(height: 6),
          // Strict order & format: [Icon] [Number] [Label]
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _actionBtn(
                icon: post.isLiked
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                label: '${post.likesCount} Likes',
                color: post.isLiked ? MeowStyle.rose : MeowStyle.brown,
                onTap: onLike,
              ),
              _actionBtn(
                icon: Icons.chat_bubble_outline_rounded,
                label: '${post.commentsCount} Comments',
                color: MeowStyle.brown,
                onTap: onOpenDetail,
              ),
              _actionBtn(
                icon: Icons.share_outlined,
                label: '${post.sharesCount} Shares',
                color: MeowStyle.brown,
                onTap: onShare,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogCatCard extends StatefulWidget {
  const _CatalogCatCard({
    required this.cat,
    required this.onTap,
    required this.onLike,
  });

  final SocialCatalogCatModel cat;
  final VoidCallback onTap;
  final VoidCallback onLike;

  @override
  State<_CatalogCatCard> createState() => _CatalogCatCardState();
}

class _CatalogCatCardState extends State<_CatalogCatCard> {
  bool _aiExpanded = false;

  @override
  Widget build(BuildContext context) {
    final cat = widget.cat;
    return GlassCard(
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SocialPhotoBox(
                imageUrl: cat.photoUrl,
                assetImage: cat.assetImage,
                width: 82,
                height: 82,
                borderRadius: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            cat.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: widget.onLike,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: cat.isLiked
                                  ? const Color(0xFFFFE4E6)
                                  : MeowStyle.background,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cat.isLiked
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 15,
                                  color: cat.isLiked
                                      ? MeowStyle.rose
                                      : MeowStyle.brown,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${cat.likesCount}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: cat.isLiked
                                        ? MeowStyle.rose
                                        : MeowStyle.brown,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Warna ${cat.furColor} · Pola ${cat.furPattern}',
                      style: const TextStyle(fontSize: 12, color: MeowStyle.brown),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MeowPill(
                          cat.zoneName,
                          icon: Icons.place_outlined,
                          color: const Color(0xFFE7F4EE),
                          foreground: MeowStyle.green,
                        ),
                        MeowPill('${cat.commentsCount} Review'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (cat.aiOverview != null) ...[
            const SizedBox(height: 10),
            Material(
              color: MeowStyle.background,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => setState(() => _aiExpanded = !_aiExpanded),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MeowStyle.lilac),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const MeowPill(
                            'AI Overview',
                            color: MeowStyle.peach,
                            foreground: MeowStyle.orangeDark,
                          ),
                          const Spacer(),
                          Icon(
                            _aiExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: MeowStyle.brown,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cat.aiOverview!.summaryText,
                        maxLines: _aiExpanded ? null : 2,
                        overflow: _aiExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.45,
                          color: MeowStyle.brown,
                        ),
                      ),
                      if (_aiExpanded) ...[
                        const SizedBox(height: 8),
                        const Divider(height: 1, color: MeowStyle.lilac),
                        const SizedBox(height: 6),
                        if (cat.aiOverview!.extractedTraits != null)
                          Text(
                            'Ciri Fisik: ${cat.aiOverview!.extractedTraits!}',
                            style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
                          ),
                        if (cat.aiOverview!.extractedHabits != null)
                          Text(
                            'Kebiasaan: ${cat.aiOverview!.extractedHabits!}',
                            style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
                          ),
                        if (cat.aiOverview!.extractedActiveHours != null)
                          Text(
                            'Jam Aktif: ${cat.aiOverview!.extractedActiveHours!}',
                            style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
