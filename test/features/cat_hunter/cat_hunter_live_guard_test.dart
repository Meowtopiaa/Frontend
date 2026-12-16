import 'package:flutter_test/flutter_test.dart';

import 'package:meowtopia/core/network/api_exception.dart';
import 'package:meowtopia/core/storage/token_storage.dart';
import 'package:meowtopia/features/cat_hunter/logic/cat_hunter_provider.dart';
import 'package:meowtopia/features/feeding_spot/data/feeding_session.dart';

class _EmptyTokenStorage implements TokenStorage {
  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}

  @override
  Future<bool> hasToken() async => false;

  @override
  Future<String?> getToken() async => null;
}

void main() {
  group('Server-side Authority Guards (Anti Client-side Logic Leakage)', () {
    test('FeedingSubmission.fromJson tidak meng-hardcode potentialPoints = 10 saat server tidak mengirimkannya', () {
      final submission = FeedingSubmission.fromJson({
        'id': '01JAFS00000000000000000099',
        'status': 'UNDER_REVIEW',
        'food_type': 'dry_food',
        'food_amount': '1 mangkuk',
        'points_awarded': 0,
      });

      expect(submission.potentialPoints, isNull);
      expect(submission.creditedPoints, 0);
    });

    test('FeedingSubmission.fromJson tetap memakai potential_points dari backend saat tersedia', () {
      final submission = FeedingSubmission.fromJson({
        'id': '01JAFS00000000000000000100',
        'status': 'UNDER_REVIEW',
        'food_type': 'dry_food',
        'food_amount': '1 mangkuk',
        'potential_points': 15,
        'points_awarded': 0,
      });

      expect(submission.potentialPoints, 15);
    });

    test('CatHunterProvider mode live (isDemo: false) tidak men-seed mock atau memalsukan sukses lokal tanpa login', () async {
      final provider = CatHunterProvider(
        isDemo: false,
        tokenStorage: _EmptyTokenStorage(),
      );

      expect(provider.allCats, isEmpty);
      expect(provider.isOfflineFallback, isFalse);

      await expectLater(
        provider.checkScan('cat-1'),
        throwsA(isA<ApiException>()),
      );

      final encounter = await provider.completeEncounter('cat-1');
      expect(encounter, isNull);
      expect(provider.errorMessage, isNotNull);

      final renameErr = await provider.renameCat('cat-1', 'Oyen Baru');
      expect(renameErr, isNotNull);

      final avatarErr = await provider.setFavoriteAvatar('cat-1');
      expect(avatarErr, isNotNull);
    });
  });
}
