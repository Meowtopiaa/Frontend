import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/app_feature.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../../feeding_spot/logic/feeding_spot_provider.dart';
import '../../incident_report/logic/incident_provider.dart';
import '../data/activity_entry.dart';
import '../data/activity_service.dart';
import '../data/demo_activity_data.dart';

class ActivityPage extends StatefulWidget {
  const ActivityPage({super.key});

  @override
  State<ActivityPage> createState() => _ActivityPageState();
}

class _ActivityPageState extends State<ActivityPage> {
  final ActivityService _service = ActivityService();
  final List<ActivityEntry> _examples = previewActivities(DateTime.now());
  Future<List<ActivityEntry>>? _request;
  AppFeature? _filter;
  String? _userId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<AuthProvider>().user?.id;
    if (userId != _userId) {
      _userId = userId;
      final feeding = context.read<FeedingSpotProvider>();
      if (userId == null || feeding.isDemo) {
        _request = null;
      } else {
        _request = _service.getMyActivities();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.read<FeedingSpotProvider>().fetchMyActivities();
          context.read<IncidentProvider>().fetchMyIncidents().catchError((_) {});
        });
      }
    }
  }

  Future<void> _refresh() async {
    final feeding = context.read<FeedingSpotProvider>();
    if (_userId == null || feeding.isDemo) return;
    final request = _service.getMyActivities();
    setState(() => _request = request);
    await Future.wait([
      feeding.fetchMyActivities(),
      context.read<IncidentProvider>().fetchMyIncidents().catchError((_) {}),
      request.then<void>((_) {}).catchError((_) {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final feeding = context.watch<FeedingSpotProvider>();
    final incidents = context.watch<IncidentProvider>();
    final authenticated = auth.isAuthenticated;
    final bottomPadding =
        math.max(MediaQuery.paddingOf(context).bottom, 84.0) + 28;

    return MeowPage(
      back: false,
      child: FutureBuilder<List<ActivityEntry>>(
        future: _request,
        builder: (context, snapshot) {
          final feedingEntries = feeding.history
              .map(ActivityEntry.fromFeeding)
              .toList();
          final incidentEntries = (!feeding.isDemo && authenticated)
              ? incidents.myIncidents
                    .map(
                      (inc) => ActivityEntry(
                        id: 'incident-${inc.id}',
                        feature: AppFeature.incident,
                        title: inc.category.label,
                        description: inc.description,
                        status: inc.status.label,
                        createdAt: inc.createdAt,
                        detailRoute: '/incidents/${inc.id}',
                      ),
                    )
                    .toList()
              : const <ActivityEntry>[];

          final seenIds = <String>{
            for (final e in feedingEntries) e.id,
            for (final e in incidentEntries) e.id,
          };
          final rawServerEntries = feeding.isDemo
              ? _examples
              : [...?snapshot.data];

          final entries = <ActivityEntry>[
            ...feedingEntries,
            ...incidentEntries,
            for (final entry in rawServerEntries)
              if (seenIds.add(entry.id) &&
                  !(entry.feature == AppFeature.feeding &&
                      seenIds.contains('feeding-${entry.id}')) &&
                  !(entry.feature == AppFeature.incident &&
                      seenIds.contains('incident-${entry.id}')))
                entry,
          ];
          entries.sort(
            (a, b) => (b.createdAt ?? DateTime(1970)).compareTo(
              a.createdAt ?? DateTime(1970),
            ),
          );

          final visible = entries
              .where((entry) => _filter == null || entry.feature == _filter)
              .toList();

          final isLoading =
              !feeding.isDemo &&
              entries.isEmpty &&
              (snapshot.connectionState == ConnectionState.waiting ||
                  feeding.isLoadingHistory);
          final hasError =
              !feeding.isDemo &&
              entries.isEmpty &&
              (snapshot.hasError || feeding.historyErrorMessage != null);

          final points = feeding.isDemo
              ? feeding.creditedPoints
              : (auth.user?.pointsBalance ?? 0);
          final openIncidents = incidents.myIncidents.where((inc) {
            final s = inc.status.label.toLowerCase();
            return !s.contains('selesai') &&
                !s.contains('ditolak') &&
                !s.contains('duplikat');
          }).length;
          final inProgressCount = feeding.pendingCount + openIncidents;
          final grouped = _groupByRecency(visible);

          return RefreshIndicator(
            color: MeowStyle.orange,
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Aktivitas Saya',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: MeowStyle.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Semua jejak kepedulianmu di Meowtopia.',
                    style: TextStyle(fontSize: 13, color: MeowStyle.brown),
                  ),
                  const SizedBox(height: 20),
                  if (!feeding.isDemo && !authenticated)
                    CatEmptyState(
                      title: 'Masuk untuk melihat aktivitasmu',
                      subtitle:
                          'Catatan pemberian pakan, poin kebaikan, dan laporan insiden akan tersimpan rapi di sini.',
                      actionLabel: 'Masuk ke akun',
                      onAction: () => context.push('/login'),
                    )
                  else ...[
                    _ActivityGlassSummary(
                      total: entries.length,
                      inProgress: inProgressCount,
                      points: points,
                    ),
                    const SizedBox(height: 16),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _filterPill(null, 'Semua'),
                          for (final feature in const [
                            AppFeature.feeding,
                            AppFeature.incident,
                            AppFeature.adoption,
                            AppFeature.hunter,
                            AppFeature.social,
                            AppFeature.identification,
                          ])
                            _filterPill(feature, feature.label),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: LoadingIndicator(
                          message: 'Memuat riwayat aktivitas',
                          compact: true,
                        ),
                      )
                    else if (hasError)
                      GlassCard(
                        child: Column(
                          children: [
                            Text(
                              feeding.historyErrorMessage ??
                                  'Riwayat aktivitas belum dapat dimuat.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: MeowStyle.danger,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 14),
                            MeowButton(
                              label: 'Coba lagi',
                              icon: Icons.refresh_rounded,
                              onPressed: _refresh,
                            ),
                          ],
                        ),
                      )
                    else if (visible.isEmpty)
                      CatEmptyState(
                        title: _filter == null
                            ? 'Belum ada aktivitas tercatat'
                            : 'Belum ada aktivitas ${_filter!.label}',
                        subtitle:
                            'Mulai dari memindai QR titik pakan atau menyapa kucing di sekitar kampus.',
                        actionLabel: _filter == null
                            ? 'Cari Spot Pakan'
                            : 'Lihat Semua',
                        onAction: () {
                          if (_filter == null) {
                            context.go('/feeding');
                          } else {
                            setState(() => _filter = null);
                          }
                        },
                      )
                    else
                      for (final section in grouped) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10, top: 4),
                          child: Text(
                            section.label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                              color: MeowStyle.brown,
                            ),
                          ),
                        ),
                        for (final entry in section.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ActivityCinematicCard(entry: entry),
                          ),
                        const SizedBox(height: 4),
                      ],
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _filterPill(AppFeature? feature, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: MeowFilterPill(
        label: label,
        selected: _filter == feature,
        onTap: () => setState(() => _filter = feature),
      ),
    );
  }

  List<({String label, List<ActivityEntry> items})> _groupByRecency(
    List<ActivityEntry> items,
  ) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(const Duration(days: 7));

    final today = <ActivityEntry>[];
    final thisWeek = <ActivityEntry>[];
    final earlier = <ActivityEntry>[];

    for (final item in items) {
      final dt = item.createdAt?.toLocal();
      if (dt == null) {
        earlier.add(item);
      } else if (!dt.isBefore(todayStart)) {
        today.add(item);
      } else if (!dt.isBefore(weekStart)) {
        thisWeek.add(item);
      } else {
        earlier.add(item);
      }
    }

    return [
      if (today.isNotEmpty) (label: 'Hari Ini', items: today),
      if (thisWeek.isNotEmpty) (label: '7 Hari Terakhir', items: thisWeek),
      if (earlier.isNotEmpty) (label: 'Sebelumnya', items: earlier),
    ];
  }
}

class _ActivityGlassSummary extends StatelessWidget {
  const _ActivityGlassSummary({
    required this.total,
    required this.inProgress,
    required this.points,
  });

  final int total;
  final int inProgress;
  final int points;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      child: Row(
        children: [
          Expanded(
            child: _StatColumn(
              value: '$total',
              label: 'Tercatat',
              color: MeowStyle.ink,
            ),
          ),
          Container(width: 1, height: 34, color: kMeowCardBorder),
          Expanded(
            child: _StatColumn(
              value: '$inProgress',
              label: 'Proses',
              color: MeowStyle.orangeDark,
            ),
          ),
          Container(width: 1, height: 34, color: kMeowCardBorder),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              decoration: BoxDecoration(
                color: MeowStyle.peach.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
              ),
              child: _StatColumn(
                value: '$points',
                label: 'Total Poin',
                color: MeowStyle.orangeDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: MeowStyle.brown),
        ),
      ],
    );
  }
}

class _ActivityCinematicCard extends StatelessWidget {
  const _ActivityCinematicCard({required this.entry});

  final ActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final lower = entry.status.toLowerCase();
    final (Color pillBg, Color pillFg) =
        (lower.contains('verif') || lower.contains('selesai') || lower.contains('setuju'))
        ? (const Color(0xFFE9F5EC), const Color(0xFF196A3B))
        : (lower.contains('tolak') || lower.contains('perlu diperbaiki') || lower.contains('batal'))
        ? (const Color(0xFFFDECEB), const Color(0xFFB72823))
        : (const Color(0xFFFFF3DB), const Color(0xFF965406));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEFE6DC)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A231914),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(entry.route),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FeatureArtwork(feature: entry.feature, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.feature.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: MeowStyle.orangeDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            relativeTime(entry.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF8A7566),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          color: Color(0xFF231914),
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                      if (entry.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          entry.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6D5A4E),
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 9),
                      MeowPill(entry.status, color: pillBg, foreground: pillFg),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF9A8577),
                    size: 20,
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
