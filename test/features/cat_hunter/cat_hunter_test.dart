import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meowtopia/features/cat_hunter/cat_dex/data/models/cat_model.dart';
import 'package:meowtopia/features/cat_hunter/cat_dex/data/repositories/mock_cat_repository.dart';
import 'package:meowtopia/features/cat_hunter/cat_dex/views/cat_dex_tab_screen.dart';
import 'package:meowtopia/features/cat_hunter/logic/cat_hunter_provider.dart';
import 'package:meowtopia/features/cat_hunter/qr_scan/views/qr_scan_screen.dart';
import 'package:meowtopia/features/cat_hunter/theme/theme_controller.dart';
import 'package:meowtopia/features/cat_hunter/ui/cat_dex_page.dart';
import 'package:provider/provider.dart';

Widget _wrapWithProvider(Widget child) {
  return ChangeNotifierProvider<CatHunterProvider>(
    create: (_) => CatHunterProvider(),
    child: MaterialApp(home: child),
  );
}

void main() {
  group('CatHunter Unit Tests - Repository, Provider & Model (GAME-01..05)', () {
    test('Data awal memiliki 8 kucing dan 4 zona teritori', () {
      final repo = MockCatRepository();
      expect(repo.allCats.length, 8);
      expect(repo.territories.length, 4);

      final provider = CatHunterProvider();
      expect(provider.allCats.length, 8);
      expect(provider.territories.length, 4);
    });

    test('recordEncounter menambah encounter, mengoleksi, dan memicu cooldown harian', () {
      final repo = MockCatRepository();
      repo.resetAllDailyCooldowns();

      final before = repo.getCatById('cat_004');
      final initialCount = before.encounterCount;
      expect(repo.isScannedToday('cat_004'), isFalse);

      final updated = repo.recordEncounter('cat_004');
      expect(updated.isCollected, isTrue);
      expect(updated.encounterCount, initialCount + 1);
      expect(repo.isScannedToday('cat_004'), isTrue);

      repo.resetAllDailyCooldowns();
      expect(repo.isScannedToday('cat_004'), isFalse);
    });

    test('Validasi renameCat setelah 5x pertemuan dan cek keunikan nama', () {
      final repo = MockCatRepository();
      repo.simulateFourEncounters('cat_008');
      expect(repo.getCatById('cat_008').canBeNamed, isFalse);

      // Pertemuan ke-5 membuka fitur rename
      repo.recordEncounter('cat_008');
      expect(repo.getCatById('cat_008').canBeNamed, isTrue);

      expect(repo.renameCat('cat_008', '   '), isNotNull);
      expect(repo.renameCat('cat_008', 'A'), isNotNull);
      expect(repo.renameCat('cat_008', 'si oyen'), isNotNull);

      final result = repo.renameCat('cat_008', 'Momo');
      expect(result, isNull);
      expect(repo.getCatById('cat_008').name, 'Momo');
      expect(repo.getCatById('cat_008').isNameLocked, isTrue);
    });

    test('CatModel.fromJson mem-parsing payload API dengan benar', () {
      final cat = CatModel.fromJson({
        'id': '01JCAT00000000000000000001',
        'unique_code': 'CAT-001',
        'name': 'Milo',
        'qr_hash': 'MTP1.C.TEST123',
        'variant': 'putih',
        'primary_color': 'Putih',
        'zone': 'GKU',
        'location_detail': 'Teras GKU',
        'health_status': 'HEALTHY',
        'personality': 'Ramah',
        'encounter_count': 3,
        'is_collected': true,
        'can_scan_today': true,
        'can_rename': false,
      });

      expect(cat.id, '01JCAT00000000000000000001');
      expect(cat.name, 'Milo');
      expect(cat.variant, CatVariant.putih);
      expect(cat.isCollected, isTrue);
      expect(cat.encounterCount, 3);
    });
  });

  group('CatHunter Unit Tests - ThemeController', () {
    test('toggleTheme dan setThemeMode mengubah mode tema dengan benar', () {
      final controller = ThemeController.instance;
      controller.setThemeMode(ThemeMode.light);
      expect(controller.isDarkMode, isFalse);

      controller.toggleTheme();
      expect(controller.isDarkMode, isTrue);

      controller.toggleTheme();
      expect(controller.isDarkMode, isFalse);
    });
  });

  group('CatHunter Widget Tests', () {
    testWidgets('CatDexPage hanya menampilkan tab Cat-Dex dan Peta Zona (tanpa Profil)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithProvider(const CatDexPage()),
      );
      await tester.pump();

      expect(find.text('Cat-Dex'), findsOneWidget);
      expect(find.text('Peta Zona'), findsOneWidget);
      expect(find.text('Profil'), findsNothing);
    });

    testWidgets('CatDexTabScreen menampilkan tab Kafe Kucing dan Katalog', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithProvider(const CatDexTabScreen()),
      );
      await tester.pump();

      expect(find.text('Kafe Kucing'), findsWidgets);
      expect(find.text('Katalog Cat-Dex'), findsOneWidget);

      await tester.tap(find.text('Katalog Cat-Dex'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Semua ('), findsOneWidget);
    });

    testWidgets('QrScanScreen merender tombol kamera QR, dropdown, dan etika satwa', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithProvider(const QrScanScreen()),
      );
      await tester.pump();

      expect(find.byType(QrScanScreen), findsOneWidget);
      expect(find.text('Aktifkan Kamera QR'), findsOneWidget);
      expect(
        find.text('Sebelum Mulai: Etika Kesejahteraan Satwa'),
        findsOneWidget,
      );
    });
  });
}
