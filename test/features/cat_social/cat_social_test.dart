import 'package:flutter_test/flutter_test.dart';
import 'package:meowtopia/features/cat_social/data/cat_social_models.dart';
import 'package:meowtopia/features/cat_social/logic/cat_social_provider.dart';

void main() {
  group('CatSocialProvider Demo & Logic Tests', () {
    test('Inisialisasi memuat katalog, timeline, dan notifikasi belum dibaca', () {
      final provider = CatSocialProvider(isDemo: true);

      expect(provider.allCatalogCats, isNotEmpty);
      expect(provider.visiblePosts, isNotEmpty);
      expect(provider.unreadNotificationsCount, greaterThan(0));
    });

    test('Filter Cat of the Day mengurutkan post berinteraksi tertinggi & fallback', () async {
      final now = DateTime.now();
      final provider = CatSocialProvider(isDemo: true, clockNow: now);

      await provider.setTimelineFilter(TimelineFilter.catOfDay);
      final topPosts = provider.visiblePosts;
      expect(topPosts, isNotEmpty);
      expect(topPosts.first.id, equals('post_01'));
      expect(provider.usedCatOfDayFallback, isFalse);

      final oldClock = now.subtract(const Duration(days: 3));
      final oldProvider = CatSocialProvider(isDemo: true, clockNow: oldClock);
      await oldProvider.setTimelineFilter(TimelineFilter.catOfDay);
      expect(oldProvider.visiblePosts, isNotEmpty);
      expect(oldProvider.usedCatOfDayFallback, isTrue);
    });

    test('Post admin (isPromoted) diselipkan ke sela feed, tidak di-pin paling atas', () async {
      final provider = CatSocialProvider(isDemo: true);
      await provider.setTimelineFilter(TimelineFilter.recent);

      final posts = provider.visiblePosts;
      expect(posts.first.isPromoted, isFalse);
      expect(posts.any((p) => p.isPromoted), isTrue);
    });

    test('AI Overview bebas M-dash & titik koma dan terupdate otomatis dengan topic chips', () async {
      final provider = CatSocialProvider(isDemo: true);
      final catId = provider.allCatalogCats.first.id;
      final beforeOverview = provider.catalogCatById(catId)!.aiOverview!;

      expect(beforeOverview.summaryText, isNot(contains('—')));
      expect(beforeOverview.summaryText, isNot(contains('–')));
      expect(beforeOverview.summaryText, isNot(contains(';')));
      expect(beforeOverview.topics, isNotEmpty);

      final ok = await provider.addCatComment(
        catId: catId,
        content: 'Sore jam 17.30 manja banget suka tidur di jok motor dan minta makan',
      );

      expect(ok, isTrue);
      final afterOverview = provider.catalogCatById(catId)!.aiOverview!;
      expect(afterOverview.sourceCommentsCount, equals(beforeOverview.sourceCommentsCount + 1));
      expect(afterOverview.summaryText, contains('17.30'));
      expect(afterOverview.summaryText, isNot(contains('—')));
      expect(afterOverview.summaryText, isNot(contains('–')));
      expect(afterOverview.summaryText, isNot(contains(';')));

      final cat = provider.catalogCatById(catId)!;
      final manjaTopic = afterOverview.topics.firstWhere((t) => t.label == 'Manja');
      expect(cat.comments.where(manjaTopic.matchesComment), isNotEmpty);
    });

    test('Membuat post tanpa tag kucing (kucing tanpa kalung) berhasil masuk Timeline', () async {
      final provider = CatSocialProvider(isDemo: true);
      final beforeLength = provider.visiblePosts.length;

      final ok = await provider.createPost(
        content: 'Ada kucing putih baru di parkiran FIT belum pakai kalung.',
        catId: null,
        spotText: 'Parkiran FIT',
      );

      expect(ok, isTrue);
      expect(provider.visiblePosts.length, equals(beforeLength + 1));
      expect(provider.visiblePosts.first.catId, isNull);
      expect(provider.visiblePosts.first.spotText, equals('Parkiran FIT'));
    });
  });
}
