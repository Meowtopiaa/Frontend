import 'cat_social_models.dart';

class DemoSocialRepository {
  static List<SocialCatalogCatModel> initialCatalogCats(DateTime now) {
    return [
      SocialCatalogCatModel(
        id: '01JCATDEMO0000000000000001',
        uniqueCode: 'CAT001',
        name: 'Oyen',
        furColor: 'Oranye',
        furPattern: 'Tabby',
        gender: 'MALE',
        ageGroup: 'ADULT',
        isSterilized: true,
        healthStatus: 'HEALTHY',
        adoptionStatus: 'READY',
        zoneName: 'TULT',
        assetImage: 'assets/images/cat_si_oyen.png',
        likesCount: 148,
        commentsCount: 2,
        isLiked: true,
        aiOverview: AiOverviewModel(
          summaryText:
              'Mahasiswa sering menyebut Oyen sebagai kucing yang ramah, manja, dan tidak pernah mencakar. Pengulas kerap menemukannya tidur di atas jok motor pada pagi hari atau menghampiri mahasiswa di sekitar kantin saat sore. Ciri yang paling mudah dikenali adalah bulu oranye tebal, badan gemoy, dan ekor pendek yang agak bengkok.',
          extractedTraits: 'Bulu oranye tebal, ekor pendek bengkok, badan gemoy, telinga ear-tip',
          extractedHabits: 'Ramah dan manja, suka tidur di jok motor, mendekat saat orang makan',
          extractedActiveHours: 'Pagi pukul 07.30 sampai 09.00 dan sore pukul 16.30 sampai 17.30',
          topics: const [
            AiTopicChip(label: 'Manja', count: 4, terms: ['manja', 'ramah', 'dielus']),
            AiTopicChip(label: 'Jok motor', count: 3, terms: ['jok motor', 'motor', 'tidur']),
            AiTopicChip(label: 'Ekor pendek', count: 3, terms: ['ekor', 'bengkok']),
            AiTopicChip(label: 'Kantin', count: 2, terms: ['kantin', 'makan']),
          ],
          sourceCommentsCount: 6,
          updatedAt: now.subtract(const Duration(minutes: 40)),
        ),
        comments: [
          SocialCommentModel(
            id: 'cc_01',
            userId: 'u_nadia',
            authorName: 'Nadia Putri',
            authorRole: 'Mahasiswa SI',
            content:
                'Tadi jam 08.00 pagi ketemu Oyen lagi tidur di jok motor Vario parkiran TULT. Ekornya pendek bengkok tapi gemoy banget.',
            likesCount: 19,
            isLiked: false,
            createdAt: now.subtract(const Duration(hours: 2)),
            replies: [
              SocialCommentModel(
                id: 'cc_01_r1',
                parentId: 'cc_01',
                userId: 'u_raka',
                authorName: 'Raka Pratama',
                authorRole: 'Mahasiswa IF',
                content: 'Bener banget, tiap pagi pasti stay di parkiran timur TULT.',
                likesCount: 4,
                createdAt: now.subtract(const Duration(hours: 1)),
              ),
            ],
          ),
          SocialCommentModel(
            id: 'cc_02',
            userId: 'u_dimas',
            authorName: 'Dimas Aditya',
            authorRole: 'Mahasiswa DKV',
            content:
                'Kucingnya ramah dan manja banget, sore jam 16.30 biasanya pindah ke Kantin TULT minta dielus. Tidak pernah nyakar.',
            likesCount: 12,
            isLiked: true,
            createdAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
      SocialCatalogCatModel(
        id: '01JCATDEMO0000000000000002',
        uniqueCode: 'CAT002',
        name: 'Mochi',
        furColor: 'Putih Oranye Hitam',
        furPattern: 'Belang Telon (Calico)',
        gender: 'FEMALE',
        ageGroup: 'ADULT',
        isSterilized: true,
        healthStatus: 'HEALTHY',
        zoneName: 'GKU',
        assetImage: 'assets/images/cat_mochi.png',
        likesCount: 112,
        commentsCount: 1,
        isLiked: false,
        aiOverview: AiOverviewModel(
          summaryText:
              'Pengunjung GKU menilai Mochi memiliki sifat yang sangat kalem dan tenang. Ia sering terlihat beristirahat di selasar lantai 1 pada siang hari dengan bulu belang telon yang rapi.',
          extractedTraits: 'Corak belang telon bersih, kalung merah muda',
          extractedHabits: 'Kalem dan tenang, suka tidur di selasar gedung',
          extractedActiveHours: 'Siang pukul 11.00 sampai 14.30',
          topics: const [
            AiTopicChip(label: 'Kalem', count: 3, terms: ['kalem', 'tenang', 'anteng']),
            AiTopicChip(label: 'Selasar GKU', count: 3, terms: ['selasar', 'gku']),
            AiTopicChip(label: 'Belang telon', count: 2, terms: ['belang', 'calico']),
          ],
          sourceCommentsCount: 4,
          updatedAt: now.subtract(const Duration(hours: 4)),
        ),
        comments: [
          SocialCommentModel(
            id: 'cc_03',
            userId: 'u_salsa',
            authorName: 'Salsa Amanda',
            authorRole: 'Mahasiswa MBTI',
            content: 'Mochi kalem banget, sering tiduran di selasar GKU pas jam istirahat siang.',
            likesCount: 8,
            createdAt: now.subtract(const Duration(hours: 5)),
          ),
        ],
      ),
      SocialCatalogCatModel(
        id: '01JCATDEMO0000000000000003',
        uniqueCode: 'CAT003',
        name: 'Miko',
        furColor: 'Oranye Putih',
        furPattern: 'Bicolor',
        gender: 'MALE',
        ageGroup: 'KITTEN',
        isSterilized: null,
        healthStatus: 'HEALTHY',
        zoneName: 'FIT',
        assetImage: 'assets/images/cat_photo_oyen.png',
        likesCount: 89,
        commentsCount: 1,
        isLiked: false,
        aiOverview: AiOverviewModel(
          summaryText:
              'Mahasiswa di area FIT menyebut Miko mudah dikenali lewat pola bulu oranye putih yang lincah. Ia agak pemalu saat pertama kali didekati, namun sering duduk di sekitar bangku taman pada sore hari.',
          extractedTraits: 'Pola bicolor oranye putih, ukuran tubuh mungil',
          extractedHabits: 'Pemalu di awal, suka duduk di bangku taman FIT',
          extractedActiveHours: 'Sore pukul 15.30 sampai 18.00',
          topics: const [
            AiTopicChip(label: 'Pemalu', count: 2, terms: ['pemalu', 'kaget']),
            AiTopicChip(label: 'Taman FIT', count: 2, terms: ['taman', 'fit']),
            AiTopicChip(label: 'Lincah', count: 2, terms: ['lincah', 'aktif']),
          ],
          sourceCommentsCount: 3,
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
        comments: [
          SocialCommentModel(
            id: 'cc_04',
            userId: 'u_fiki',
            authorName: 'Fiki',
            authorRole: 'Mahasiswa SI',
            content: 'Sore sekitar jam 16.00 sering nongkrong di taman FIT. Agak pemalu kalau didekati mendadak.',
            likesCount: 6,
            createdAt: now.subtract(const Duration(days: 1)),
          ),
        ],
      ),
      SocialCatalogCatModel(
        id: '01JCATDEMO0000000000000004',
        uniqueCode: 'CAT004',
        name: 'Simba',
        furColor: 'Oranye Cerah',
        furPattern: 'Tabby',
        gender: 'MALE',
        ageGroup: 'ADULT',
        isSterilized: true,
        healthStatus: 'HEALTHY',
        zoneName: 'Asrama',
        assetImage: 'assets/images/figma/ginger-cat-hero.png',
        likesCount: 95,
        commentsCount: 0,
        isLiked: false,
        aiOverview: AiOverviewModel(
          summaryText:
              'Penghuni asrama menggambarkan Simba sebagai kucing yang jinak dan terbiasa dengan keramaian. Ia kerap menyambut mahasiswa di lobi asrama pada pagi dan malam hari.',
          extractedTraits: 'Bulu oranye cerah, telinga ear-tip steril',
          extractedHabits: 'Jinak dan ramah, menyambut penghuni di lobi asrama',
          extractedActiveHours: 'Pagi pukul 06.30 dan malam pukul 19.00 sampai 21.00',
          topics: const [
            AiTopicChip(label: 'Jinak', count: 3, terms: ['jinak', 'ramah']),
            AiTopicChip(label: 'Lobi Asrama', count: 3, terms: ['asrama', 'lobi']),
          ],
          sourceCommentsCount: 5,
          updatedAt: now.subtract(const Duration(days: 2)),
        ),
      ),
    ];
  }

  static List<SocialPostModel> initialPosts(DateTime now) {
    return [
      SocialPostModel(
        id: 'post_01',
        userId: 'u_nadia',
        authorName: 'Nadia Putri',
        authorHandle: '@nadia.si23',
        authorRoleLabel: 'Mahasiswa',
        catId: '01JCATDEMO0000000000000001',
        catName: 'Oyen',
        catUniqueCode: 'CAT001',
        spotText: 'Parkiran TULT',
        assetImage: 'assets/images/cat_si_oyen.png',
        content:
            'Lagi buru-buru mau UTS eh dicegat preman parkiran TULT. Oyen makin gemoy pagi ini tidur di atas jok motor.',
        likesCount: 47,
        commentsCount: 2,
        sharesCount: 9,
        isLiked: true,
        createdAt: now.subtract(const Duration(hours: 3)),
        comments: [
          SocialCommentModel(
            id: 'pc_01',
            userId: 'u_budi',
            authorName: 'Budi Mahasiswa',
            authorRole: 'Mahasiswa',
            content: 'Motor saya kemarin juga dijadiin kasur sama dia.',
            likesCount: 5,
            createdAt: now.subtract(const Duration(hours: 2)),
          ),
          SocialCommentModel(
            id: 'pc_02',
            userId: 'u_tiara',
            authorName: 'Tiara',
            authorRole: 'Mahasiswa',
            content: 'Semangat UTS-nya, Oyen pembawa hoki nih.',
            likesCount: 2,
            createdAt: now.subtract(const Duration(hours: 1)),
          ),
        ],
      ),
      SocialPostModel(
        id: 'post_02',
        userId: 'u_birin',
        authorName: 'Pak Birin',
        authorHandle: '@birin.security',
        authorRoleLabel: 'Staf Kampus',
        catId: null,
        catName: 'Tanpa Kalung · Belum Terdaftar',
        catUniqueCode: null,
        spotText: 'Kantin TULT',
        assetImage: 'assets/images/zone_tult.png',
        content:
            'Ada kucing baru sering main di belakang Kantin TULT, belum ada kalung QR-nya. Kelihatannya jinak dan sehat, barangkali tim Katalog mau daftarin.',
        likesCount: 23,
        commentsCount: 1,
        sharesCount: 4,
        isLiked: false,
        createdAt: now.subtract(const Duration(hours: 7)),
        comments: [
          SocialCommentModel(
            id: 'pc_03',
            userId: 'u_fiki',
            authorName: 'Fiki (Katalog)',
            authorRole: 'Mahasiswa',
            content: 'Siap Pak, nanti sore kami cek ke TULT untuk didaftarkan ke Katalog.',
            likesCount: 7,
            isLiked: true,
            createdAt: now.subtract(const Duration(hours: 5)),
          ),
        ],
      ),
      SocialPostModel(
        id: 'post_admin_01',
        userId: 'u_admin',
        authorName: 'Komunitas Kucing Tel-U',
        authorHandle: '@meowtopia.community',
        authorRoleLabel: 'Admin',
        catId: null,
        spotText: 'Telkom University',
        assetImage: 'assets/images/figma/ginger-cat-hero.png',
        content:
            'OPEN COMMUNITY. Yuk gabung jadi relawan dan admin Komunitas Pecinta Kucing Tel-U untuk Mahasiswa, Dosen, Staf, dan Pegawai Kampus.',
        isPromoted: true,
        likesCount: 31,
        commentsCount: 0,
        sharesCount: 14,
        isLiked: false,
        createdAt: now.subtract(const Duration(hours: 18)),
      ),
      SocialPostModel(
        id: 'post_03',
        userId: 'u_salsa',
        authorName: 'Salsa Amanda',
        authorHandle: '@salsa.mbti',
        authorRoleLabel: 'Mahasiswa',
        catId: '01JCATDEMO0000000000000002',
        catName: 'Mochi',
        catUniqueCode: 'CAT002',
        spotText: 'Selasar GKU',
        assetImage: 'assets/images/cat_mochi.png',
        content:
            'Nemenin nugas di GKU sampai siang. Mochi anteng banget tiduran di sebelah tas.',
        likesCount: 29,
        commentsCount: 0,
        sharesCount: 3,
        isLiked: false,
        createdAt: now.subtract(const Duration(hours: 12)),
      ),
    ];
  }

  static List<SocialNotificationModel> initialNotifications(DateTime now) {
    return [
      SocialNotificationModel(
        id: 'notif_01',
        actorName: 'Raka Pratama',
        interactionType: 'reply',
        targetType: 'cat',
        targetId: '01JCATDEMO0000000000000001',
        message: 'membalas ulasan kamu di Katalog Oyen: "Bener banget, tiap pagi pasti stay di TULT."',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      SocialNotificationModel(
        id: 'notif_02',
        actorName: 'Budi Mahasiswa',
        interactionType: 'comment',
        targetType: 'post',
        targetId: 'post_01',
        message: 'mengomentari postingan Timeline kamu tentang Oyen.',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      SocialNotificationModel(
        id: 'notif_03',
        actorName: 'Dimas Aditya',
        interactionType: 'like',
        targetType: 'cat',
        targetId: '01JCATDEMO0000000000000001',
        message: 'menyukai ulasan kamu pada profil Katalog Oyen.',
        isRead: true,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
    ];
  }

  /// Google Maps Review style AI Overview generator (no M-dash, no semicolon, no hashtags).
  static AiOverviewModel refreshAiOverview({
    required SocialCatalogCatModel cat,
    required List<SocialCommentModel> comments,
  }) {
    final traitRules = <String, RegExp>{
      'ekor pendek bengkok': RegExp(r'ekor\w*\s+(pendek|bengkok|patah|bundel)'),
      'bulu oranye tebal': RegExp(r'(bulu\s+)?(oranye|oyen)(\s+tebal)?'),
      'bulu putih bercorak abu': RegExp(r'(putih.*abu|corak\s+abu)'),
      'telinga ear-tip steril': RegExp(r'(ear[\s-]?tip|telinga.*potong|steril)'),
      'badan gemoy': RegExp(r'\b(gemoy|gemuk|gendut|chubby)\b'),
      'mata kuning terang': RegExp(r'mata\w*\s+(kuning|hijau|biru)'),
    };
    final habitRules = <String, RegExp>{
      'ramah dan manja': RegExp(r'\b(ramah|manja|jinak|baik)\b'),
      'suka dielus': RegExp(r'(suka|minta|aman.*)\s+dielus'),
      'suka tidur di jok motor': RegExp(r'tidur\w*.*(jok\s+motor|motor)'),
      'menghampiri orang makan': RegExp(r'(nyamperin|menghampiri|minta\s+makan|dikasih\s+makan)'),
      'tidak pernah nyakar': RegExp(r'(tidak|ngga|gak)\s+(pernah\s+)?(nyakar|galak|gigit)'),
      'agak pemalu': RegExp(r'\b(pemalu|penakut|kabur)\b'),
      'kalem dan tenang': RegExp(r'\b(kalem|tenang|santai|anteng)\b'),
    };
    final slotRules = <String, RegExp>{
      'pagi': RegExp(r'\bpagi\b'),
      'siang': RegExp(r'\bsiang\b'),
      'sore': RegExp(r'\bsore\b'),
      'malam': RegExp(r'\bmalam\b'),
    };
    final topicCatalog = <AiTopicChip>[
      const AiTopicChip(label: 'Manja', count: 0, terms: ['manja', 'ramah', 'dielus']),
      const AiTopicChip(label: 'Jok motor', count: 0, terms: ['jok motor', 'motor', 'tidur']),
      const AiTopicChip(label: 'Ekor pendek', count: 0, terms: ['ekor', 'bengkok']),
      const AiTopicChip(label: 'Kantin', count: 0, terms: ['kantin', 'makan']),
      const AiTopicChip(label: 'Gemoy', count: 0, terms: ['gemoy', 'gemuk', 'gendut']),
      const AiTopicChip(label: 'Kalem', count: 0, terms: ['kalem', 'tenang', 'anteng']),
      const AiTopicChip(label: 'Steril', count: 0, terms: ['steril', 'ear-tip']),
    ];

    final traitsFound = <String>{};
    final habitsFound = <String>{};
    final slotsFound = <String>{};
    final hoursFound = <String>{};
    final hourRegex = RegExp(r'\b(?:[01]?\d|2[0-3])[.:][0-5]\d\b');

    for (final c in comments) {
      final lower = c.content.toLowerCase();
      traitRules.forEach((label, rx) {
        if (rx.hasMatch(lower)) traitsFound.add(label);
      });
      habitRules.forEach((label, rx) {
        if (rx.hasMatch(lower)) habitsFound.add(label);
      });
      slotRules.forEach((slot, rx) {
        if (rx.hasMatch(lower)) slotsFound.add(slot);
      });
      for (final m in hourRegex.allMatches(lower)) {
        hoursFound.add(m.group(0)!.replaceAll(':', '.'));
      }
    }

    final existing = cat.aiOverview;
    final topicMap = <String, AiTopicChip>{
      for (final t in existing?.topics ?? const <AiTopicChip>[]) t.label: t,
    };

    if (comments.isNotEmpty) {
      final latestLower = comments.first.content.toLowerCase();
      for (final def in topicCatalog) {
        if (def.terms.any((term) => latestLower.contains(term))) {
          final prev = topicMap[def.label];
          if (prev != null) {
            topicMap[def.label] = prev.copyWith(count: prev.count + 1);
          } else {
            topicMap[def.label] = def.copyWith(count: 1);
          }
        }
      }
    }

    final updatedTopics = topicMap.values.toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    final traitsText = traitsFound.isNotEmpty
        ? traitsFound.take(4).join(', ')
        : (existing?.extractedTraits ?? 'belum banyak disebutkan');
    final habitsText = habitsFound.isNotEmpty
        ? habitsFound.take(4).join(', ')
        : (existing?.extractedHabits ?? 'belum banyak disebutkan');

    String activeHoursText;
    if (hoursFound.isNotEmpty) {
      final sortedHours = hoursFound.toList()..sort();
      final prefix = slotsFound.isNotEmpty ? '${slotsFound.join(' dan ')} ' : '';
      activeHoursText = '${prefix}sekitar pukul ${sortedHours.join(', ')}'.trim();
    } else if (slotsFound.isNotEmpty) {
      activeHoursText = slotsFound.join(' dan ');
    } else {
      activeHoursText = existing?.extractedActiveHours ?? 'belum ada catatan waktu';
    }

    final totalSource = (existing?.sourceCommentsCount ?? 0) + 1;
    final summary =
        'Mahasiswa yang mengulas ${cat.name} sering menyoroti ciri ${traitsText.toLowerCase()}. Kucing ini dikenal ${habitsText.toLowerCase()}, dan paling sering ditemui pada ${activeHoursText.toLowerCase()}.';

    return AiOverviewModel(
      summaryText: summary,
      extractedTraits: traitsText,
      extractedHabits: habitsText,
      extractedActiveHours: activeHoursText,
      topics: updatedTopics.take(5).toList(),
      sourceCommentsCount: totalSource,
      updatedAt: DateTime.now(),
    );
  }
}
