import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:meowtopia/core/hub/cat_action_registry.dart';
import 'package:meowtopia/core/hub/register_actions.dart';
import 'package:meowtopia/core/network/api_exception.dart';
import 'package:meowtopia/core/scanner/qr_parser.dart';
import 'package:meowtopia/core/widgets/loading_indicator.dart';
import 'package:meowtopia/core/widgets/page_transition_overlay.dart';
import 'package:meowtopia/core/widgets/walking_cat_loader.dart';
import 'package:meowtopia/features/auth/logic/auth_provider.dart';
import 'package:meowtopia/features/feeding_spot/data/feeding_session.dart';
import 'package:meowtopia/features/feeding_spot/data/feeding_spot_model.dart';
import 'package:meowtopia/features/feeding_spot/data/feeding_spot_service.dart';
import 'package:meowtopia/features/feeding_spot/feeding_spot_actions.dart';
import 'package:meowtopia/features/feeding_spot/logic/feeding_spot_provider.dart';
import 'package:meowtopia/features/feeding_spot/ui/capture_evidence_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/feeding_history_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/feeding_spot_detail_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/feeding_spot_list_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/feeding_submission_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/feeding_widgets.dart';
import 'package:meowtopia/features/feeding_spot/ui/record_feeding_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/scan_spot_page.dart';
import 'package:meowtopia/features/feeding_spot/ui/share_spot_sheet.dart';

void main() {
  group('QR Parser Unit Tests (MEOW-27 & MEOW-28)', () {
    test('parseQr mengenali MTP1.S.<token> sebagai QR Spot', () {
      final res = parseQr('MTP1.S.TOKEN_SPOT_TULT_01_ABC123');
      expect(res.kind, QrKind.spot);
      expect(res.value, 'TOKEN_SPOT_TULT_01_ABC123');
    });

    test('parseQr mengenali MTP1.C.<token> sebagai QR Kucing', () {
      final res = parseQr('MTP1.C.TOKEN_CAT_01_XYZ789');
      expect(res.kind, QrKind.cat);
      expect(res.value, 'TOKEN_CAT_01_XYZ789');
    });

    test('parseQr memetakan teks lain / kode manual sebagai QrKind.unknown', () {
      final manual = parseQr('SPOT-TULT-01');
      expect(manual.kind, QrKind.unknown);
      expect(manual.value, 'SPOT-TULT-01');

      final invalid = parseQr('https://example.com');
      expect(invalid.kind, QrKind.unknown);
    });
  });

  group('Telkom University 38-Location Denah Mapping Tests (MEOW-26)', () {
    test('Memiliki tepat 38 lokasi resmi sesuai denah Telkom University', () {
      expect(TelkomCampusLocation.all.length, 38);
      expect(TelkomCampusLocation.all.first.number, 1);
      expect(
        TelkomCampusLocation.all.first.name,
        'Telkom University Landmark Tower (TULT)',
      );
      expect(TelkomCampusLocation.all.last.number, 38);
      expect(TelkomCampusLocation.all.last.name, 'Jogging Track');
    });

    test('Resolusi lokasi spot sesuai denah berdasarkan kode dan koordinat', () {
      final tult = TelkomCampusLocation.resolve(
        -6.96930,
        107.62815,
        code: 'SPOT-TULT-01',
      );
      expect(tult.number, 1);
      expect(tult.name, 'Telkom University Landmark Tower (TULT)');

      final gku = TelkomCampusLocation.resolve(
        -6.97195,
        107.62955,
        code: 'SPOT-GKU-01',
      );
      expect(gku.number, 7);
      expect(gku.name, 'Gedung Tokong Nanas (Gd. Kuliah Umum-GKU)');

      final msu = TelkomCampusLocation.resolve(-6.97525, 107.63165);
      expect(msu.number, 37);
      expect(msu.name, 'Masjid Syamsul Ulum');
    });

    test('FeedingSpotModel.fromJson memetakan location_name, image_url, status_reason, dan is_stale', () {
      final model = FeedingSpotModel.fromJson({
        'id': '01JAFS00000000000000000101',
        'code': 'SPOT-GKU-01',
        'name': 'Spot Pakan GKU Gazebo',
        'location_number': 7,
        'location_name': 'Gedung Tokong Nanas (Gd. Kuliah Umum-GKU)',
        'latitude': -6.97195,
        'longitude': 107.62955,
        'status': 'TEMPORARILY_UNAVAILABLE',
        'status_reason': 'Pembersihan wadah pakan',
        'image_url': 'http://127.0.0.1:8000/api/v1/feeding/spots/01JAFS00000000000000000101/photo',
        'has_pending_review': true,
        'aggregate': {
          'verified_count': 5,
          'pending_count': 1,
          'is_stale': false,
        },
      });

      expect(model.code, 'SPOT-GKU-01');
      expect(model.locationNumber, 7);
      expect(model.locationName, 'Gedung Tokong Nanas (Gd. Kuliah Umum-GKU)');
      expect(model.statusReason, 'Pembersihan wadah pakan');
      expect(model.imageUrl, isNotNull);
      expect(model.hasPendingReview, isTrue);
      expect(model.isStale, isFalse);
    });
  });

  group('FeedingSpotProvider QR & Manual Code Scenarios (MEOW-27 & MEOW-28)', () {
    test('Menolak QR kucing dengan pesan QR_WRONG_TYPE', () async {
      final provider = FeedingSpotProvider(isDemo: true);
      expect(
        () => provider.openSession('MTP1.C.CAT_TOKEN_123'),
        throwsA(
          predicate((e) => e.toString().contains('QR_WRONG_TYPE')),
        ),
      );
    });

    test('Membuka sesi dengan QR Spot valid maupun kode manual SPOT-TULT-01', () async {
      final provider = FeedingSpotProvider(isDemo: true);
      final session = await provider.openSession('SPOT-TULT-01');
      expect(session.spot.code, 'SPOT-TULT-01');
      expect(
        session.spot.locationName,
        'Telkom University Landmark Tower (TULT)',
      );
    });

    test('Tidak ada cooldown 6 jam: spot sama dapat langsung dibuka ulang setelah submit', () async {
      final provider = FeedingSpotProvider(isDemo: true);
      final s1 = await provider.openSession('SPOT-TULT-01');
      provider.addEvidence(
        FeedingEvidence(
          bytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]),
          capturedAt: DateTime.now(),
        ),
      );
      final submitted1 = await provider.submitSession();
      expect(submitted1.status, FeedingStatus.underReview);

      final s2 = await provider.openSession('SPOT-TULT-01');
      expect(s2.spot.code, 'SPOT-TULT-01');
      expect(s2.id, isNot(equals(s1.id)));
    });

    test('appealSubmission memvalidasi alasan >= 10 karakter dan mengubah status ditolak menjadi underReview', () async {
      final provider = FeedingSpotProvider(isDemo: true);
      expect(
        () => provider.appealSubmission('CONTOH-100', 'pendek'),
        throwsA(isA<StateError>()),
      );

      final updated = await provider.appealSubmission(
        'CONTOH-100',
        'Foto diambil langsung di lokasi spot pakan dengan wadah bersih.',
      );
      expect(updated.status, FeedingStatus.underReview);
      expect(updated.appealStatus, 'PENDING');
      expect(
        updated.appealReason,
        'Foto diambil langsung di lokasi spot pakan dengan wadah bersih.',
      );
    });

    test('FeedingSpotModel.fromJson memetakan banyak kucing dalam satu spot (multi-cat)', () {
      final model = FeedingSpotModel.fromJson({
        'id': '01JAFS00000000000000000999',
        'code': 'SPOT-TULT-99',
        'name': 'Spot TULT Multi Kucing',
        'latitude': -6.9693,
        'longitude': 107.62815,
        'status': 'ACTIVE',
        'cats': [
          {'id': '01CAT000000000000000000001', 'unique_code': 'CAT001', 'name': 'Oyen', 'color_pattern': 'Orange Tabby'},
          {'id': '01CAT000000000000000000002', 'unique_code': 'CAT002', 'name': 'Miko', 'color_pattern': 'Calico'},
          {'id': '01CAT000000000000000000003', 'unique_code': 'CAT003', 'name': 'Luna', 'color_pattern': 'Tuxedo'},
        ],
      });

      expect(model.cats.length, 3);
      expect(model.cats.map((c) => c.name).toList(), ['Oyen', 'Miko', 'Luna']);
      expect(model.cats.first.uniqueCode, 'CAT001');
    });

    test('extractErrorMessage membuka bungkus DioException -> ApiException untuk QR_REVOKED dan 401', () {
      final provider = FeedingSpotProvider(isDemo: false);
      final req = RequestOptions(path: '/feeding/activities');
      final revokedErr = DioException(
        requestOptions: req,
        error: ApiException(
          message: 'QR revoked',
          statusCode: 422,
          code: 'QR_REVOKED',
        ),
      );
      expect(
        provider.extractErrorMessageForTest(revokedErr),
        contains('QR_REVOKED'),
      );

      final unauthErr = DioException(
        requestOptions: req,
        error: ApiException(
          message: 'Unauthenticated',
          statusCode: 401,
          code: 'UNAUTHENTICATED',
        ),
      );
      expect(
        provider.extractErrorMessageForTest(unauthErr),
        contains('login terlebih dahulu'),
      );
    });

    testWidgets('FeedingSpotDetailPage menampilkan seluruh daftar foto multi-kucing dan membuka modal detail saat diklik', (tester) async {
      tester.view.physicalSize = const Size(430, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = FeedingSpotProvider(isDemo: true);
      final tult = provider.spots.firstWhere((s) => s.code == 'SPOT-TULT-01');

      await tester.pumpWidget(
        ChangeNotifierProvider<FeedingSpotProvider>.value(
          value: provider,
          child: MaterialApp(
            home: FeedingSpotDetailPage(spotId: tult.id),
          ),
        ),
      );
      await tester.pump();

      expect(find.byTooltip('Akun saya'), findsNothing);
      expect(find.byTooltip('Pusat Kampus Telkom'), findsNothing);
      expect(find.text('Kucing di spot ini'), findsOneWidget);
      expect(find.text('3 kucing'), findsOneWidget);
      expect(find.text('Oyen'), findsOneWidget);
      expect(find.text('Miko'), findsOneWidget);
      expect(find.text('Luna'), findsOneWidget);
      // Pastikan kartu menampilkan foto kucing (Image widget)
      expect(find.byType(Image), findsWidgets);

      // Ketuk kartu kucing Oyen -> muncul modal detail kucing lengkap
      await tester.tap(find.text('Oyen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.text('Tentang kucing ini'), findsOneWidget);
      expect(find.text('Jantan'), findsOneWidget);
      expect(find.text('Sudah steril'), findsOneWidget);
      expect(find.text('Tutup'), findsOneWidget);
    });
  });

  group('WalkingCatLoader 2.5D Animation Tests', () {
    testWidgets('Merender animasi kucing berjalan dan teks Memuat...', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: WalkingCatLoader())),
        ),
      );

      expect(find.byType(WalkingCatLoader), findsOneWidget);
      expect(find.text('Memuat'), findsOneWidget);
      expect(find.text('.'), findsNWidgets(3));
      expect(
        find.descendant(
          of: find.byType(WalkingCatLoader),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      // Pastikan animasi melangkah mulus melewati beberapa frame tanpa error
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump(const Duration(milliseconds: 2200));

      expect(tester.takeException(), isNull);
    });

    testWidgets('Mendukung mode latar gelap (onDark) dan compact', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: WalkingCatLoader(onDark: true, compact: true, size: 120),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('Memuat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('LoadingIndicator global merender WalkingCatLoader dan merapikan titik akhir pesan', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: LoadingIndicator(message: 'Memuat katalog adopsi...'),
          ),
        ),
      );

      expect(find.byType(WalkingCatLoader), findsOneWidget);
      expect(find.text('Memuat katalog adopsi'), findsOneWidget);
      expect(find.text('.'), findsNWidgets(3));

      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.takeException(), isNull);
    });

    testWidgets('PageTransitionLoaderHost langsung pindah tanpa loading jika halaman cepat, dan tampil tanpa background jika melewati showDelay', (
      tester,
    ) async {
      final transitionNotifier = ValueNotifier<int>(0);
      final router = GoRouter(
        initialLocation: '/a',
        observers: [
          PageTransitionTracker(onTransition: () => transitionNotifier.value++),
        ],
        routes: [
          GoRoute(
            path: '/a',
            builder: (_, __) => const Scaffold(body: Text('Halaman A')),
          ),
          GoRoute(
            path: '/b',
            builder: (_, __) => const Scaffold(body: Text('Halaman B')),
          ),
        ],
      );

      // 1. Skenario cepat (halaman langsung selesai render < showDelay): tidak menampilkan overlay
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => PageTransitionLoaderHost(
            router: router,
            transitionListenable: transitionNotifier,
            showDelay: const Duration(milliseconds: 120),
            minVisibleDuration: const Duration(milliseconds: 200),
            fadeOutDuration: const Duration(milliseconds: 120),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(WalkingCatLoader), findsNothing);
      expect(find.text('Halaman A'), findsOneWidget);

      router.go('/b');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(WalkingCatLoader), findsNothing);
      expect(find.text('Halaman B'), findsOneWidget);

      // 2. Skenario lag (showDelay = 0 mensimulasikan frame belum selesai saat threshold tercapai)
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => PageTransitionLoaderHost(
            router: router,
            transitionListenable: transitionNotifier,
            showDelay: Duration.zero,
            minVisibleDuration: const Duration(milliseconds: 200),
            fadeOutDuration: const Duration(milliseconds: 120),
            showOnInitialLoad: false,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );

      router.go('/a');
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byType(WalkingCatLoader), findsOneWidget);
      expect(find.text('Memuat'), findsOneWidget);

      // Setelah selesai render + minVisibleDuration + fade-out, overlay unmount bersih
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(WalkingCatLoader), findsNothing);
      expect(find.text('Halaman A'), findsOneWidget);
      expect(tester.takeException(), isNull);

      router.dispose();
      transitionNotifier.dispose();
    });

    testWidgets('Pindah branch StatefulShellRoute (/home -> /feeding -> /profile) cepat dan bebas error', (
      tester,
    ) async {
      final transitionNotifier = ValueNotifier<int>(0);
      final router = GoRouter(
        initialLocation: '/home',
        observers: [
          PageTransitionTracker(onTransition: () => transitionNotifier.value++),
        ],
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => Scaffold(body: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/home',
                    builder: (_, __) => const Center(child: Text('Tab Home')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/feeding',
                    builder: (_, __) =>
                        const Center(child: Text('Tab Feeding')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/profile',
                    builder: (_, __) =>
                        const Center(child: Text('Tab Profile')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => PageTransitionLoaderHost(
            router: router,
            transitionListenable: transitionNotifier,
            showDelay: const Duration(milliseconds: 120),
            minVisibleDuration: const Duration(milliseconds: 200),
            fadeOutDuration: const Duration(milliseconds: 120),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );

      await tester.pump();
      expect(find.byType(WalkingCatLoader), findsNothing);
      expect(find.text('Tab Home'), findsOneWidget);

      // Pindah /home -> /feeding langsung tampil tanpa jeda loading buatan
      router.go('/feeding');
      await tester.pump();
      expect(find.byType(WalkingCatLoader), findsNothing);
      expect(find.text('Tab Feeding'), findsOneWidget);

      // Pindah /feeding -> /profile langsung tampil tanpa jeda loading buatan
      router.go('/profile');
      await tester.pump();
      expect(find.byType(WalkingCatLoader), findsNothing);
      expect(find.text('Tab Profile'), findsOneWidget);
      expect(tester.takeException(), isNull);

      router.dispose();
      transitionNotifier.dispose();
    });
  });

  group('Hub Action Registration Tests (MEOW-18)', () {
    testWidgets(
      'registerDefaultCatActions mendaftarkan feeding.start dan menavigasi ke /feeding/scan',
      (tester) async {
        registerDefaultCatActions();
        final action = CatActionRegistry.byId(
          FeedingSpotActions.startFeedingActionKey,
        );
        expect(action, isNotNull);
        expect(action!.id, 'feeding.start');

        String? navigatedUri;
        final router = GoRouter(
          initialLocation: '/cat',
          routes: [
            GoRoute(
              path: '/cat',
              builder: (context, _) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => action.onTap(context, '01CAT123'),
                  child: const Text('Mulai Makan'),
                ),
              ),
            ),
            GoRoute(
              path: '/feeding/scan',
              builder: (_, state) {
                navigatedUri = state.uri.toString();
                return const Scaffold(body: Text('Scan Page'));
              },
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.tap(find.text('Mulai Makan'));
        await tester.pumpAndSettle();

        expect(navigatedUri, '/feeding/scan?cat_id=01CAT123');
        expect(find.text('Scan Page'), findsOneWidget);
        router.dispose();
      },
    );

    test('openSession menyimpan catId saat dipicu dari aksi Hub kucing', () async {
      final provider = FeedingSpotProvider(isDemo: true);
      final spot = provider.spots.firstWhere((s) => s.isActive);
      final session = await provider.openSession(
        spot.qrToken,
        catId: '01CAT999',
      );
      expect(session.catId, '01CAT999');
    });
  });

  group('Map Tile Error & Recency Heatmap Tests (MEOW-26)', () {
    test('FeedingHeatmapPoint.fromJson memetakan warna heatmap berbasis jeda 3 jam & 6 jam', () {
      final now = DateTime.now().toUtc();

      // <= 3 jam -> Hijau (Baru diisi)
      final greenPoint = FeedingHeatmapPoint.fromJson({
        'spot_id': '01SPOT00000000000000000001',
        'code': 'SPOT-TULT-01',
        'name': 'Shelter TULT',
        'latitude': -6.9693,
        'longitude': 107.62815,
        'window_days': 1,
        'window_hours': 24,
        'total_feedings': 1,
        'verified_count': 1,
        'pending_count': 0,
        'need_score': 16.7,
        'heatmap_level': 'GREEN',
        'last_fed_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
      });
      expect(greenPoint.windowHours, 24);
      expect(greenPoint.isFresh, isTrue);
      expect(greenPoint.isMediumActivity, isFalse);
      expect(greenPoint.isLowActivity, isFalse);
      expect(greenPoint.activityBucketLabel, 'Baru diisi (≤3 jam)');

      // > 3 jam s/d 6 jam -> Kuning (Perlu dicek)
      final yellowPoint = FeedingHeatmapPoint.fromJson({
        'spot_id': '01SPOT00000000000000000002',
        'code': 'SPOT-GKU-01',
        'name': 'Shelter GKU',
        'latitude': -6.9729,
        'longitude': 107.6303,
        'window_days': 1,
        'window_hours': 24,
        'total_feedings': 3,
        'verified_count': 3,
        'pending_count': 0,
        'need_score': 66.7,
        'heatmap_level': 'YELLOW',
        'last_fed_at': now.subtract(const Duration(hours: 4)).toIso8601String(),
      });
      expect(yellowPoint.isFresh, isFalse);
      expect(yellowPoint.isMediumActivity, isTrue);
      expect(yellowPoint.isLowActivity, isFalse);
      expect(yellowPoint.activityBucketLabel, 'Perlu dicek (>3 jam)');

      // > 6 jam (meski sudah 3x pagi hari) -> Merah (Butuh pakan)
      final redPoint = FeedingHeatmapPoint.fromJson({
        'spot_id': '01SPOT00000000000000000003',
        'code': 'SPOT-TULT-02',
        'name': 'Shelter Lama',
        'latitude': -6.9735,
        'longitude': 107.6310,
        'window_days': 1,
        'window_hours': 24,
        'total_feedings': 3,
        'verified_count': 3,
        'pending_count': 0,
        'need_score': 100.0,
        'heatmap_level': 'RED',
        'last_fed_at': now.subtract(const Duration(hours: 7)).toIso8601String(),
      });
      expect(redPoint.isLowActivity, isTrue);
      expect(redPoint.activityBucketLabel, 'Butuh pakan (>6 jam)');
      expect(redPoint.coverage, closeTo(1.0, 0.001));
    });

    test('FeedingSpotProvider menyediakan heatmapPoints dan toggleHeatmap', () {
      final provider = FeedingSpotProvider(isDemo: true);
      expect(provider.showHeatmap, isFalse);
      expect(provider.heatmapPoints, isNotEmpty);
      expect(
        provider.heatmapPoints.every(
          (p) => provider.spots.any((s) => s.id == p.spotId),
        ),
        isTrue,
      );

      provider.toggleHeatmap();
      expect(provider.showHeatmap, isTrue);
      provider.toggleHeatmap(false);
      expect(provider.showHeatmap, isFalse);
    });

    testWidgets(
      'CampusSpotMap menampilkan banner error tile saat gagal muat & toggle legend heatmap 24 jam',
      (tester) async {
        final provider = FeedingSpotProvider(isDemo: true);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CampusSpotMap(
                spots: provider.spots,
                isDemo: true,
                heatmapPoints: provider.heatmapPoints,
                simulateTileError: true,
              ),
            ),
          ),
        );

        await tester.pump();
        expect(
          find.text(
            'Peta gagal dimuat atau tidak ada koneksi. Daftar spot tetap dapat digunakan.',
          ),
          findsOneWidget,
        );
        expect(find.text('Baru dikasih makan'), findsNothing);

        await tester.tap(find.byTooltip('Tampilkan heatmap 24 jam'));
        await tester.pump();
        expect(find.text('Baru dikasih makan'), findsOneWidget);
        expect(find.text('Tersedia, mungkin sedikit'), findsOneWidget);
        expect(find.text('Makanan kosong'), findsOneWidget);

        await tester.tap(find.byTooltip('Tutup peringatan peta'));
        await tester.pump();
        expect(
          find.text(
            'Peta gagal dimuat atau tidak ada koneksi. Daftar spot tetap dapat digunakan.',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'CampusSpotMap dengan selectedId tidak memblokir peta awal, popup bisa ditutup, dan mengelompokkan banyak spot rapat',
      (tester) async {
        final provider = FeedingSpotProvider(isDemo: true);
        final first = provider.spots.first;
        final denseSpots = [
          first,
          for (var i = 0; i < 8; i++)
            FeedingSpotModel(
              id: 'dense-$i',
              name: 'Spot Rapat $i',
              code: 'SPOT-R-$i',
              qrToken: 'MTP1.S.R$i',
              locationName: 'Gedung $i',
              latitude: -6.97320 + (i * 0.00001),
              longitude: 107.63040 + (i * 0.00001),
              status: 'active',
              bowlCondition: 'empty',
            ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CampusSpotMap(
                spots: denseSpots,
                selectedId: first.id,
                isDemo: true,
                simulateTileError: true,
                height: 224,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Popup card stays closed initially even when selectedId is provided.
        expect(find.byTooltip('Tutup kartu lokasi'), findsNothing);

        // Dismiss the offline tile banner so it doesn't intercept the center marker tap.
        await tester.tap(find.byTooltip('Tutup peringatan peta'));
        await tester.pump();

        // Tapping the selected marker opens the popup, and close dismisses it.
        await tester.tap(find.byKey(ValueKey('spot-marker-${first.id}')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byTooltip('Tutup kartu lokasi'), findsOneWidget);

        await tester.tap(find.byTooltip('Tutup kartu lokasi'));
        await tester.pump();
        expect(find.byTooltip('Tutup kartu lokasi'), findsNothing);

        // Dense spots when zoomed out (no selectedId) render a cluster badge.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CampusSpotMap(
                key: UniqueKey(),
                spots: denseSpots,
                isDemo: true,
                simulateTileError: true,
                height: 244,
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('8'), findsOneWidget);
      },
    );
  });

  group('Camera Permission UX & QR Error Debounce Tests (MEOW-27)', () {
    test(
      'QrScanCooldown mencegah spam scan QR gagal yang sama selama durasi cooldown',
      () {
        final cooldown = QrScanCooldown(
          cooldown: const Duration(milliseconds: 2500),
        );
        final t0 = DateTime(2026, 11, 25, 10, 0, 0);

        expect(cooldown.shouldIgnore('MTP1.C.CAT01', now: t0), isFalse);

        cooldown.recordFailure('MTP1.C.CAT01', now: t0);
        // Token yang sama dalam 1 detik diabaikan
        expect(
          cooldown.shouldIgnore(
            'MTP1.C.CAT01',
            now: t0.add(const Duration(seconds: 1)),
          ),
          isTrue,
        );
        // Token berbeda tetap diproses langsung
        expect(
          cooldown.shouldIgnore(
            'MTP1.S.SPOT-TULT-01',
            now: t0.add(const Duration(seconds: 1)),
          ),
          isFalse,
        );
        // Setelah cooldown berlalu, token yang sama boleh dicoba lagi
        expect(
          cooldown.shouldIgnore(
            'MTP1.C.CAT01',
            now: t0.add(const Duration(seconds: 3)),
          ),
          isFalse,
        );

        cooldown.recordFailure('MTP1.C.CAT01', now: t0);
        cooldown.reset();
        expect(
          cooldown.shouldIgnore(
            'MTP1.C.CAT01',
            now: t0.add(const Duration(milliseconds: 500)),
          ),
          isFalse,
        );
      },
    );

    test(
      'describeCameraScannerError membedakan izin ditolak dan kamera tidak tersedia',
      () {
        final denied = describeCameraScannerError(
          MobileScannerErrorCode.permissionDenied,
        );
        expect(denied.title, 'Izin Kamera Ditolak');
        expect(denied.showOpenSettings, isTrue);

        final unsupported = describeCameraScannerError(
          MobileScannerErrorCode.unsupported,
        );
        expect(unsupported.title, 'Kamera Tidak Tersedia');
        expect(unsupported.showOpenSettings, isFalse);

        final generic = describeCameraScannerError(
          MobileScannerErrorCode.genericError,
        );
        expect(generic.title, 'Kamera Tidak Dapat Dibuka');
        expect(generic.showOpenSettings, isTrue);
      },
    );

    testWidgets(
      'ScanSpotPage mendukung input kode manual fallback saat QR salah dan saat valid',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        final router = GoRouter(
          initialLocation: '/feeding/scan',
          routes: [
            GoRoute(
              path: '/feeding/scan',
              builder: (_, __) => const ScanSpotPage(),
            ),
            GoRoute(
              path: '/feeding/record',
              builder: (_, __) => const Scaffold(body: Text('Record Page')),
            ),
          ],
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp.router(routerConfig: router),
          ),
        );

        // Buka dialog input manual dan masukkan QR kucing (harus muncul QR_WRONG_TYPE)
        final manualBtn = find.text('Input kode manual spot');
        await tester.ensureVisible(manualBtn);
        await tester.tap(manualBtn);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'MTP1.C.CAT01');
        await tester.tap(find.text('Gunakan Kode'));
        await tester.pumpAndSettle();

        expect(find.textContaining('QR_WRONG_TYPE'), findsOneWidget);

        // Masukkan kode manual spot valid -> berpindah ke halaman record
        final activeSpot = provider.spots.firstWhere((s) => s.isActive);
        await tester.ensureVisible(manualBtn);
        await tester.tap(manualBtn);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), activeSpot.code);
        await tester.tap(find.text('Gunakan Kode'));
        await tester.pumpAndSettle();

        expect(find.text('Record Page'), findsOneWidget);
        expect(provider.session?.spot.id, activeSpot.id);
        router.dispose();
      },
    );
  });

  group('Feeding Spot UI Audit Regressions', () {
    testWidgets(
      'FeedingSpotListPage menyaring marker peta saat filter aktif dan menampilkan empty state Favorit',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: const MaterialApp(home: FeedingSpotListPage()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final initialMap = tester.widget<CampusSpotMap>(
          find.byType(CampusSpotMap),
        );
        expect(initialMap.spots.length, provider.spots.length);

        await tester.tap(find.text('Makanan Kosong').first);
        await tester.pump();
        final filteredMap = tester.widget<CampusSpotMap>(
          find.byType(CampusSpotMap),
        );
        expect(
          filteredMap.spots.every((s) => s.isActive && s.hasLowActivity),
          isTrue,
        );
        expect(filteredMap.spots.length, lessThan(provider.spots.length));

        await tester.ensureVisible(find.text('Favorit'));
        await tester.pump();
        await tester.tap(find.text('Favorit'));
        await tester.pump();
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
        await tester.pump();
        expect(find.text('Belum ada spot favorit'), findsOneWidget);
      },
    );

    testWidgets(
      'FeedingSpotDetailPage menyembunyikan jargon Terverifikasi 24 jam dan menampilkan Terakhir diisi',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        final spot = provider.spots.first;
        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp(home: FeedingSpotDetailPage(spotId: spot.id)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Terverifikasi 24 jam'), findsNothing);
        expect(find.textContaining('Terakhir diisi'), findsOneWidget);
        expect(find.text(spot.description!), findsOneWidget);
      },
    );

    testWidgets(
      'RecordFeedingPage menyesuaikan opsi takaran saat memilih Air Minum Bersih',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        final now = DateTime.now();
        provider.session = FeedingSession(
          id: 'sess-1',
          spot: provider.spots.first,
          startedAt: now,
          expiresAt: now.add(const Duration(minutes: 15)),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: const MaterialApp(home: RecordFeedingPage()),
          ),
        );
        await tester.pump();

        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pump();
        expect(find.text('1 genggam (~60 g)'), findsOneWidget);

        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Air Minum Bersih').last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Setengah mangkuk'), findsOneWidget);
        expect(find.text('1 genggam (~60 g)'), findsNothing);
        expect(provider.session?.quantity, '1 mangkuk');
      },
    );

    testWidgets(
      'FeedingSubmissionPage menyatukan status dan poin tanpa teks redudan untuk semua status',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        final pending = provider.history.firstWhere(
          (h) => h.status == FeedingStatus.underReview,
        );
        final verified = provider.history.firstWhere(
          (h) => h.status == FeedingStatus.verified,
        );
        final rejected = provider.history.firstWhere(
          (h) => h.status == FeedingStatus.rejected,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp(
              home: FeedingSubmissionPage(submissionId: pending.id),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Menunggu verifikasi poin'), findsNothing);
        expect(find.textContaining('Estimasi +'), findsOneWidget);
        await tester.tap(find.byType(WalkingCatSprite));
        await tester.pump(const Duration(milliseconds: 200));

        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp(
              home: FeedingSubmissionPage(submissionId: verified.id),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Terverifikasi'), findsOneWidget);
        expect(find.byType(WalkingCatSprite), findsOneWidget);

        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp(
              home: FeedingSubmissionPage(submissionId: rejected.id),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Perlu diperiksa ulang'), findsOneWidget);
        expect(find.text('Tidak ada poin'), findsOneWidget);
        expect(find.byType(WalkingCatSprite), findsOneWidget);
      },
    );

    test(
      'FeedingSpotProvider menyinkronkan favorit ke backend dan rollback saat gagal',
      () async {
        final fake = _FakeFavoriteService(initial: {'spot-a'});
        final provider = FeedingSpotProvider(isDemo: false, service: fake);

        await provider.fetchFavorites();
        expect(provider.isFavorite('spot-a'), isTrue);

        expect(await provider.toggleFavorite('spot-b'), isNull);
        expect(provider.isFavorite('spot-b'), isTrue);
        expect(fake.saved, contains('spot-b'));

        expect(await provider.toggleFavorite('spot-a'), isNull);
        expect(provider.isFavorite('spot-a'), isFalse);
        expect(fake.saved, isNot(contains('spot-a')));

        fake.failWithStatus = 401;
        final err = await provider.toggleFavorite('spot-b');
        expect(err, isNotNull);
        expect(provider.isFavorite('spot-b'), isTrue);

        await provider.fetchFavorites();
        expect(provider.isFavorite('spot-b'), isFalse);
      },
    );

    test('FeedingSpotModel.fromJson menormalisasi image_url relatif dan mengabaikan string kosong', () {
      final relative = FeedingSpotModel.fromJson({
        'id': '01JSPOT0000000000000000001',
        'code': 'SPOT-TULT-01',
        'name': 'Spot TULT',
        'latitude': -6.9693,
        'longitude': 107.6282,
        'image_url': '/api/v1/feeding/spots/01JSPOT0000000000000000001/photo',
      });
      expect(
        relative.imageUrl,
        endsWith('/api/v1/feeding/spots/01JSPOT0000000000000000001/photo'),
      );
      expect(relative.imageUrl, startsWith('http'));

      final fallback = FeedingSpotModel.fromJson({
        'id': '01JSPOT0000000000000000002',
        'code': 'SPOT-GKU-01',
        'name': 'Spot GKU',
        'latitude': -6.973,
        'longitude': 107.630,
        'image_url': '   ',
        'photo_url': '/storage/spots/gku.jpg',
      });
      expect(fallback.imageUrl, endsWith('/storage/spots/gku.jpg'));

      final blank = FeedingSpotModel.fromJson({
        'id': '01JSPOT0000000000000000003',
        'code': 'SPOT-FIT-01',
        'name': 'Spot FIT',
        'latitude': -6.973,
        'longitude': 107.632,
        'image_url': ' ',
        'photo_url': '',
      });
      expect(blank.imageUrl, isNull);
    });

    testWidgets(
      'FeedingHistoryPage menampilkan gate login saat belum masuk dan clearUserData mengosongkan cache',
      (tester) async {
        final fake = _FakeFavoriteService(initial: {'spot-a'});
        final provider = FeedingSpotProvider(isDemo: false, service: fake);
        await provider.fetchFavorites();
        expect(provider.isFavorite('spot-a'), isTrue);
        provider.clearUserData();
        expect(provider.isFavorite('spot-a'), isFalse);
        expect(provider.history, isEmpty);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>(
                create: (_) => AuthProvider(),
              ),
              ChangeNotifierProvider<FeedingSpotProvider>.value(
                value: provider,
              ),
            ],
            child: const MaterialApp(home: FeedingHistoryPage()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Masuk untuk melihat riwayat'), findsOneWidget);
        expect(find.text('Masuk ke akun'), findsOneWidget);
      },
    );

    test('buildSpotShareUrl dan buildSpotShareMessage membentuk tautan publik dan teks ajakan rapi', () {
      const spot = FeedingSpotModel(
        id: 'spot-share-1',
        name: 'Spot Pakan TULT',
        code: 'SPOT-TULT-01',
        qrToken: 'SECRET_QR_TOKEN',
        locationName: 'Telkom University Landmark Tower (TULT)',
        latitude: -6.9693,
        longitude: 107.62815,
        status: 'ACTIVE',
        bowlCondition: 'EMPTY',
        cats: [
          SpotCatInfo(id: 'c1', uniqueCode: 'CAT-1', name: 'Oyen'),
          SpotCatInfo(id: 'c2', uniqueCode: 'CAT-2', name: 'Kuro'),
        ],
      );

      final publicUrl = buildSpotShareUrl(
        spot,
        isDemo: false,
        apiBaseUrl: 'https://meowtopia-uat.trycloudflare.com/api/v1',
      );
      expect(
        publicUrl,
        'https://meowtopia-uat.trycloudflare.com/spots/SPOT-TULT-01',
      );

      final localFallback = buildSpotShareUrl(
        spot,
        isDemo: false,
        apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
      );
      expect(localFallback, contains('https://maps.google.com/?q='));

      final msg = buildSpotShareMessage(
        spot,
        isDemo: false,
        apiBaseUrl: 'https://meowtopia-uat.trycloudflare.com/api/v1',
      );
      expect(msg, contains('Spot Pakan TULT'));
      expect(msg, contains('Oyen dan Kuro'));
      expect(msg, contains('SPOT-TULT-01'));
      expect(msg, contains(publicUrl));
      expect(msg, isNot(contains('SECRET_QR_TOKEN')));
      expect(msg, isNot(contains('—')));
    });

    testWidgets(
      'FeedingSpotDetailPage membuka ShareSpotSheet dengan opsi WA, IG Story, IG, Lainnya, dan Salin Link',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        final spot = provider.spots.first;
        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp(home: FeedingSpotDetailPage(spotId: spot.id)),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.tap(find.byTooltip('Bagikan spot'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('Bagikan Spot'), findsOneWidget);
        expect(find.text('WhatsApp'), findsOneWidget);
        expect(find.text('IG Story'), findsOneWidget);
        expect(find.text('Instagram'), findsOneWidget);
        expect(find.text('Lainnya'), findsOneWidget);
        expect(find.text('Salin Link'), findsOneWidget);

        String? copiedText;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map?)?['text']?.toString();
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await tester.tap(find.text('Salin Link'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(copiedText, isNotNull);
        expect(copiedText, contains(spot.name));
        expect(copiedText, contains(spot.code));
        expect(find.text('Tautan dan info spot disalin.'), findsOneWidget);
      },
    );

    testWidgets(
      'CaptureEvidencePage menyediakan tombol fallback kamera perangkat saat pratinjau gagal',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(home: CaptureEvidencePage()),
        );
        await tester.pump(const Duration(milliseconds: 250));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();

        expect(find.text('Buka Kamera Perangkat'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.text('Buka Pengaturan'), findsOneWidget);
      },
    );

    testWidgets(
      'Scan spot lalu Back dari RecordFeedingPage tidak membuat scanner macet dan membersihkan sesi draft',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final provider = FeedingSpotProvider(isDemo: true);
        final initialHistoryCount = provider.history.length;
        final router = GoRouter(
          initialLocation: '/feeding/scan',
          routes: [
            GoRoute(
              path: '/feeding/scan',
              builder: (_, __) => const ScanSpotPage(),
            ),
            GoRoute(
              path: '/feeding/record',
              builder: (_, __) => const RecordFeedingPage(),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ChangeNotifierProvider<FeedingSpotProvider>.value(
            value: provider,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump();

        // Buka input kode manual dan masukkan kode spot valid
        await tester.tap(find.text('Input kode manual spot'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'SPOT-TULT-01');
        await tester.tap(find.text('Gunakan Kode'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Catat Pemberian Makan'), findsOneWidget);
        expect(provider.session, isNotNull);

        // Kembali tanpa mengisi atau submit form
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(ScanSpotPage), findsOneWidget);
        expect(find.text('Memverifikasi kode...'), findsNothing);
        expect(find.text('Input kode manual spot'), findsOneWidget);
        expect(provider.session, isNull);
        expect(provider.history.length, initialHistoryCount);
      },
    );
  });
}

class _FakeFavoriteService extends FeedingSpotService {
  _FakeFavoriteService({Set<String>? initial}) : saved = {...?initial};

  final Set<String> saved;
  int? failWithStatus;

  void _maybeFail() {
    if (failWithStatus != null) {
      throw ApiException(message: 'Gagal', statusCode: failWithStatus);
    }
  }

  @override
  Future<List<String>> getFavoriteSpotIds() async {
    _maybeFail();
    return saved.toList();
  }

  @override
  Future<void> addFavoriteSpot(String spotId) async {
    _maybeFail();
    saved.add(spotId);
  }

  @override
  Future<void> removeFavoriteSpot(String spotId) async {
    _maybeFail();
    saved.remove(spotId);
  }
}
