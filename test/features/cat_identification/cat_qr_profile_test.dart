import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:meowtopia/core/hub/register_actions.dart';
import 'package:meowtopia/features/cat/data/cat_model.dart';
import 'package:meowtopia/features/cat/logic/cat_provider.dart';
import 'package:meowtopia/features/cat/ui/cat_detail_page.dart';
import 'package:meowtopia/features/cat_identification/logic/identification_provider.dart';
import 'package:meowtopia/features/cat_identification/ui/result_page.dart';
import 'package:meowtopia/features/cat_identification/ui/scan_qr_page.dart';
import 'package:meowtopia/features/feeding_spot/logic/feeding_spot_provider.dart';
import 'package:meowtopia/features/feeding_spot/ui/record_feeding_page.dart';

void main() {
  group('CatModel & QR Identification Tests', () {
    test('CatModel.fromJson memetakan photo_url, status, dan label Indonesia dengan benar', () {
      final cat = CatModel.fromJson({
        'id': '01JCAT00000000000000000099',
        'unique_code': 'CAT099',
        'name': 'Milo',
        'gender': 'MALE',
        'age_group': 'KITTEN',
        'fur_color': 'Oranye',
        'fur_pattern': 'Tabby',
        'is_sterilized': true,
        'is_vaccinated': true,
        'health_status': 'HEALTHY',
        'adoption_status': 'READY',
        'temperament': 'Jinak & ramah',
        'photo_url': '/storage/cats/milo.jpg',
        'territory': {'name': 'TULT'},
        'description': 'Suka bersantai di dekat pintu masuk TULT.',
      });

      expect(cat.id, '01JCAT00000000000000000099');
      expect(cat.uniqueCode, 'CAT099');
      expect(cat.genderLabel, 'Jantan');
      expect(cat.ageGroupLabel, 'Anak kucing');
      expect(cat.healthLabel, 'Sehat');
      expect(cat.adoptionLabel, 'Siap diadopsi');
      expect(cat.sterilizationStatus, isTrue);
      expect(cat.isVaccinated, isTrue);
      expect(cat.displayColorPattern, 'Oranye · Tabby');
      expect(cat.lastSeenLocationName, 'TULT');
      expect(cat.primaryPhotoUrl, endsWith('/storage/cats/milo.jpg'));
    });

    test('IdentificationProvider menerima format resmi MTP1.C.<token> dan kode manual', () async {
      final provider = IdentificationProvider();
      final okQr = await provider.identifyByQr('MTP1.C.CAT001');
      expect(okQr, isTrue);
      expect(provider.matchedCat, isNotNull);
      expect(provider.matchedCat!.uniqueCode, 'CAT001');
      expect(provider.confidence, 100.0);

      final okManual = await provider.identifyByQr('CAT001');
      expect(okManual, isTrue);
      expect(provider.matchedCat!.name, 'Oyen');
    });

    test('IdentificationProvider menolak QR feeding spot (MTP1.S.*) dengan QR_WRONG_TYPE', () async {
      final provider = IdentificationProvider();
      final ok = await provider.identifyByQr('MTP1.S.SPOT-TULT-01');
      expect(ok, isFalse);
      expect(provider.errorCode, 'QR_WRONG_TYPE');
      expect(provider.errorMessage, contains('titik pakan'));
    });

    testWidgets('CatDetailPage merender hero card, identitas, dan aksi cepat tanpa error', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      registerDefaultCatActions();
      final catProvider = CatProvider()
        ..setSelectedCat(
          CatModel(
            id: '01JCATDEMO0000000000000001',
            uniqueCode: 'CAT001',
            name: 'Oyen',
            gender: 'MALE',
            breed: 'Domestik',
            primaryColor: 'Oranye',
            pattern: 'Tabby',
            sterilizationStatus: true,
            isVaccinated: true,
            healthStatus: 'HEALTHY',
            adoptionStatus: 'READY',
            temperament: 'Ramah & manja',
            lastSeenLocationName: 'TULT',
            description: 'Kucing oranye ramah di sekitar parkiran TULT.',
          ),
        );

      await tester.pumpWidget(
        ChangeNotifierProvider<CatProvider>.value(
          value: catProvider,
          child: const MaterialApp(
            home: CatDetailPage(catId: '01JCATDEMO0000000000000001'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Oyen'), findsOneWidget);
      expect(find.text('CAT001'), findsOneWidget);
      expect(find.text('TULT'), findsOneWidget);
      expect(find.textContaining('Tabby'), findsNothing);
      expect(find.text('Sehat'), findsNothing);
      expect(find.text('Kategori Usia'), findsOneWidget);
      expect(find.byTooltip('Sukai kucing ini'), findsOneWidget);
      expect(find.text('Identitas Kucing'), findsOneWidget);
      expect(find.text('Jantan'), findsOneWidget);
      expect(find.text('Sudah steril'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Aksi Cepat'), 250);
      expect(find.text('Aksi Cepat'), findsOneWidget);
      expect(find.text('Lihat Ulasan & AI Overview'), findsOneWidget);
    });

    testWidgets('ResultPage menampilkan kartu hasil identifikasi dengan label gender case-insensitive', (tester) async {
      final idProvider = IdentificationProvider();
      await idProvider.identifyByQr('MTP1.C.CAT001');

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<IdentificationProvider>.value(
              value: idProvider,
            ),
            ChangeNotifierProvider<CatProvider>(create: (_) => CatProvider()),
          ],
          child: const MaterialApp(home: ResultPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Oyen'), findsOneWidget);
      expect(find.text('Teridentifikasi · 100%'), findsOneWidget);
      expect(find.text('Jantan'), findsOneWidget);
      expect(find.text('Buka Profil Lengkap Kucing'), findsOneWidget);
    });

    testWidgets('ScanQrPage membuka sesi spot langsung dan tidak macet saat kembali', (tester) async {
      final feedingProvider = FeedingSpotProvider(isDemo: true);
      final router = GoRouter(
        initialLocation: '/identify',
        routes: [
          GoRoute(
            path: '/identify',
            builder: (_, __) => const ScanQrPage(),
          ),
          GoRoute(
            path: '/feeding/record',
            builder: (_, __) => const RecordFeedingPage(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<IdentificationProvider>(
              create: (_) => IdentificationProvider(),
            ),
            ChangeNotifierProvider<CatProvider>(create: (_) => CatProvider()),
            ChangeNotifierProvider<FeedingSpotProvider>.value(
              value: feedingProvider,
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kode Manual'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'SPOT-TULT-01');
      await tester.tap(find.text('Cari'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Catat Pemberian Makan'), findsOneWidget);
      expect(feedingProvider.session?.spot.code, 'SPOT-TULT-01');

      // Kembali tanpa submit -> scanner tidak macet dan sesi draft dibersihkan
      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ScanQrPage), findsOneWidget);
      expect(find.textContaining('Memverifikasi kode'), findsNothing);
      expect(feedingProvider.session, isNull);
    });
  });
}
