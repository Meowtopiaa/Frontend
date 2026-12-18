import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../data/feeding_session.dart';
import '../logic/feeding_spot_provider.dart';
import 'feeding_widgets.dart';

class FeedingHistoryPage extends StatefulWidget {
  const FeedingHistoryPage({super.key});

  @override
  State<FeedingHistoryPage> createState() => _FeedingHistoryPageState();
}

class _FeedingHistoryPageState extends State<FeedingHistoryPage> {
  FeedingStatus? _filter;
  String? _loadedUserId;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<AuthProvider>().user?.id;
    final provider = context.read<FeedingSpotProvider>();
    if (!_initialized || userId != _loadedUserId) {
      _initialized = true;
      _loadedUserId = userId;
      if (!provider.isDemo && userId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.read<FeedingSpotProvider>().fetchMyActivities();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<FeedingSpotProvider>();
    final locked = !provider.isDemo && !auth.isAuthenticated;

    if (locked) {
      return MeowPage(
        title: 'Riwayat Spot Makan',
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: CatEmptyState(
              title: 'Masuk untuk melihat riwayat',
              subtitle:
                  'Riwayat pemberian makan dan poinmu tersimpan per akun.',
              actionLabel: 'Masuk ke akun',
              onAction: () => context.push('/login'),
            ),
          ),
        ),
      );
    }

    final items = provider.history
        .where((item) => _filter == null || item.status == _filter)
        .toList();

    return MeowPage(
      title: 'Riwayat Spot Makan',
      bottom: MeowButton(
        label: 'Pindai QR Spot',
        icon: Icons.qr_code_scanner_rounded,
        onPressed: () => context.push('/feeding/scan'),
      ),
      child: RefreshIndicator(
        color: MeowStyle.orange,
        onRefresh: () => provider.fetchMyActivities(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: MeowPage.scrollPadding(context, top: 6, bottom: 28),
          children: [
            CatSurfaceCard(
              padding: const EdgeInsets.all(16),
              radius: 20,
              elevated: false,
              child: Row(
                children: [
                  const FeatureArtwork.custom(
                    icon: Icons.volunteer_activism_rounded,
                    color: MeowStyle.orange,
                    size: 42,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${provider.history.length} kegiatan tercatat',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: MeowStyle.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          provider.pendingCount > 0
                              ? '${provider.pendingCount} menunggu pemeriksaan'
                              : 'Semua bukti sudah diproses',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: MeowStyle.brown,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: 36,
                    color: const Color(0xFFEBE2D7),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${provider.creditedPoints}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: MeowStyle.orangeDark,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        provider.isDemo ? 'Poin contoh' : 'Poin pakan',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: MeowStyle.brown,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (final entry in <(FeedingStatus?, String)>[
                    (null, 'Semua'),
                    (FeedingStatus.underReview, 'Menunggu'),
                    (FeedingStatus.verified, 'Terverifikasi'),
                    (FeedingStatus.rejected, 'Perlu diperbaiki'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: MeowFilterPill(
                        label: entry.$2,
                        selected: _filter == entry.$1,
                        onTap: () => setState(() => _filter = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (provider.isLoadingHistory && items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: LoadingIndicator(),
              )
            else if (provider.historyErrorMessage != null && items.isEmpty)
              FeedingMessage(
                provider.historyErrorMessage!,
                action: 'Coba lagi',
                onAction: () => provider.fetchMyActivities(),
              )
            else if (items.isEmpty)
              CatEmptyState(
                title: switch (_filter) {
                  FeedingStatus.underReview => 'Tidak ada yang menunggu',
                  FeedingStatus.verified => 'Belum ada yang terverifikasi',
                  FeedingStatus.rejected => 'Tidak ada yang perlu diperbaiki',
                  null => 'Belum ada kegiatan',
                },
                subtitle: _filter == null
                    ? 'Bukti pemberian makanmu akan muncul di sini.'
                    : 'Coba pilih filter status lain.',
                actionLabel: _filter != null ? 'Tampilkan semua' : null,
                onAction: _filter != null
                    ? () => setState(() => _filter = null)
                    : null,
              )
            else
              for (final item in items) ...[
                _HistoryActivityCard(
                  item: item,
                  isDemo: provider.isDemo,
                  onTap: () => context.push('/feeding/submission/${item.id}'),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _HistoryActivityCard extends StatelessWidget {
  const _HistoryActivityCard({
    required this.item,
    required this.isDemo,
    required this.onTap,
  });

  final FeedingSubmission item;
  final bool isDemo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final verified = item.status == FeedingStatus.verified;
    final rejected = item.status == FeedingStatus.rejected;

    return CatSurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      elevated: false,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: MeowPill(
                    item.statusLabel,
                    color: verified
                        ? const Color(0xFFE9F5EC)
                        : rejected
                        ? const Color(0xFFFDECEB)
                        : const Color(0xFFFFF3DB),
                    foreground: verified
                        ? const Color(0xFF196A3B)
                        : rejected
                        ? const Color(0xFFB72823)
                        : const Color(0xFF965406),
                    icon: verified
                        ? Icons.check_circle_outline_rounded
                        : rejected
                        ? Icons.error_outline_rounded
                        : Icons.schedule_rounded,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                relativeTime(item.createdAt),
                style: const TextStyle(
                  fontSize: 11,
                  color: MeowStyle.brown,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SpotPhoto(
                item.spot,
                isDemo: isDemo,
                width: 60,
                height: 60,
                radius: 14,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.spot.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: MeowStyle.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.foodLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: MeowStyle.brown,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.creditedPoints > 0
                          ? '${item.rewardStatusLabel} · +${item.creditedPoints} poin'
                          : item.rewardStatusLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: MeowStyle.orangeDark,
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
          if (item.reason != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item.reason!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: MeowStyle.danger,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
