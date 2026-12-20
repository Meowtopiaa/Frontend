import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:meowtopia/core/network/api_exception.dart';
import 'package:meowtopia/core/router/app_router.dart';
import 'package:meowtopia/core/storage/token_storage.dart';
import 'package:meowtopia/core/widgets/feature_shortcuts.dart';
import 'package:meowtopia/core/widgets/location_guard_sheet.dart';
import 'package:meowtopia/features/activity/ui/activity_page.dart';
import 'package:meowtopia/features/auth/data/auth_service.dart';
import 'package:meowtopia/features/auth/data/user_model.dart';
import 'package:meowtopia/features/auth/logic/auth_provider.dart';
import 'package:meowtopia/features/cat/data/cat_model.dart';
import 'package:meowtopia/features/cat/logic/cat_provider.dart';
import 'package:meowtopia/features/cat_adoption/logic/adoption_provider.dart';
import 'package:meowtopia/features/cat_hunter/logic/cat_hunter_provider.dart';
import 'package:meowtopia/features/cat_identification/logic/identification_provider.dart';
import 'package:meowtopia/features/cat_identification/ui/scan_qr_page.dart';
import 'package:meowtopia/features/cat_social/logic/cat_social_provider.dart';
import 'package:meowtopia/features/feeding_spot/logic/feeding_spot_provider.dart';
import 'package:meowtopia/features/feeding_spot/ui/feeding_spot_list_page.dart';
import 'package:meowtopia/features/home/ui/home_page.dart';
import 'package:meowtopia/features/incident_report/logic/incident_provider.dart';
import 'package:meowtopia/features/profile/ui/profile_page.dart';

Widget _wrapWithProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => CatProvider()),
      ChangeNotifierProvider(
        create: (_) => FeedingSpotProvider(isDemo: true),
      ),
      ChangeNotifierProvider(create: (_) => CatHunterProvider(isDemo: true)),
      ChangeNotifierProvider(create: (_) => AdoptionProvider()),
      ChangeNotifierProvider(create: (_) => IncidentProvider()),
      ChangeNotifierProvider(create: (_) => IdentificationProvider()),
      ChangeNotifierProvider(create: (_) => CatSocialProvider(isDemo: true)),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Persistent Location Modal Bottom Sheet', () {
    testWidgets(
      'Tetap muncul dan tidak bisa ditutup sebelum lokasi benar-benar aktif',
      (tester) async {
        var currentStatus = LocationAccessStatus.serviceDisabled;
        var grantedCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: LocationGuardHost(
              checkStatus: () async => currentStatus,
              requestAccess: (status) async => currentStatus,
              onLocationGranted: () => grantedCount++,
              child: const Scaffold(body: Center(child: Text('Konten Utama'))),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Aktifkan Lokasi Dulu, Yuk'), findsOneWidget);
        expect(find.text('Nyalakan Layanan Lokasi'), findsOneWidget);

        // Ketuk area barrier di atas bottom sheet -> tidak boleh menutup modal
        await tester.tapAt(const Offset(20, 20));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Aktifkan Lokasi Dulu, Yuk'), findsOneWidget);

        // Tekan cek ulang saat lokasi masih mati -> tetap terbuka + tampilkan pesan
        await tester.tap(find.text('Saya Sudah Mengaktifkan'));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Aktifkan Lokasi Dulu, Yuk'), findsOneWidget);
        expect(find.textContaining('GPS perangkat masih mati'), findsOneWidget);

        // Lokasi diaktifkan -> ketuk tombol cek ulang -> modal tertutup otomatis
        currentStatus = LocationAccessStatus.granted;
        await tester.tap(find.text('Saya Sudah Mengaktifkan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Aktifkan Lokasi Dulu, Yuk'), findsNothing);
        expect(grantedCount, 1);
      },
    );
  });

  group('Responsive UI & Anti-Slop Verification', () {
    for (final size in const [Size(320, 640), Size(412, 915)]) {
      testWidgets(
        'HomePage, ActivityPage, ProfilePage, dan ScanQrPage bebas overflow pada ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          // 1. Beranda: slogan baru, tanpa search bar, tanpa duplikasi Komunitas, tanpa AI slop, dan maskot hidup
          await tester.pumpWidget(_wrapWithProviders(const HomePage()));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(TextField), findsNothing);
          expect(
            find.text('Bersama Melindungi, Bersama Menyayangi.'),
            findsOneWidget,
          );
          expect(find.textContaining('Teman Kucing'), findsNothing);
          expect(find.text('Elus Oyen'), findsNothing);
          expect(find.text('Sore yang santai'), findsNothing);
          expect(find.text('Spot Merah'), findsOneWidget);
          expect(find.text('Butuh diisi'), findsNothing);
          expect(find.text('Spot Makan'), findsOneWidget);
          expect(find.text('Meowtopia Game'), findsOneWidget);
          expect(find.byKey(const ValueKey('home-module-social')), findsNothing);
          expect(
            find.byKey(const ValueKey('home-module-identification')),
            findsNothing,
          );
          await tester.tap(find.byKey(const ValueKey('home-living-mascot')));
          await tester.pump(const Duration(milliseconds: 120));
          expect(find.textContaining('Meong!'), findsOneWidget);
          // Spam klik (total 5 ketukan cepat) -> memicu mode pusing (mata spiral)
          for (var i = 0; i < 4; i++) {
            await tester.tap(find.byKey(const ValueKey('home-living-mascot')));
            await tester.pump(const Duration(milliseconds: 80));
          }
          await tester.pump(const Duration(milliseconds: 220));
          expect(find.textContaining('pusing'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 2. Aktivitas Saya
          await tester.pumpWidget(_wrapWithProviders(const ActivityPage()));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Aktivitas Saya'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 3. Profil bersih tanpa judul "Profil" di pojok kiri atas
          await tester.pumpWidget(_wrapWithProviders(const ProfilePage()));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Profil'), findsNothing);
          expect(find.text('Koleksi & Status Saya'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 4. Scan QR bersih tanpa pill "PINDAI KUCING" dan tanpa opsi identifikasi non-aktif
          await tester.pumpWidget(_wrapWithProviders(const ScanQrPage()));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('PINDAI KUCING'), findsNothing);
          expect(find.text('Kucing tidak pakai kalung?'), findsNothing);
          expect(find.text('Lewat Foto'), findsNothing);
          expect(find.text('Ciri Fisik'), findsNothing);
          expect(find.text('Ketuk untuk membuka kamera'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 5. Spot Makan bebas overflow & menampilkan filter utama
          await tester.pumpWidget(_wrapWithProviders(const FeedingSpotListPage()));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Spot Makan'), findsOneWidget);
          expect(find.text('Daftar spot'), findsOneWidget);
          expect(find.text('Makanan Kosong'), findsOneWidget);
          expect(find.byTooltip('Kembali'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'Bottom bar hanya tampil di tab utama dan disembunyikan saat masuk modul',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final router = AppRouter.createRouter(initialLocation: '/home');
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider(create: (_) => CatProvider()),
              ChangeNotifierProvider(
                create: (_) => FeedingSpotProvider(isDemo: true),
              ),
              ChangeNotifierProvider(
                create: (_) => CatHunterProvider(isDemo: true),
              ),
              ChangeNotifierProvider(create: (_) => AdoptionProvider()),
              ChangeNotifierProvider(create: (_) => IncidentProvider()),
              ChangeNotifierProvider(create: (_) => IdentificationProvider()),
              ChangeNotifierProvider(
                create: (_) => CatSocialProvider(isDemo: true),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const ValueKey('nav-Beranda')), findsOneWidget);

        for (final path in const [
          '/feeding',
          '/hunter',
          '/adoption',
          '/incidents',
          '/social/notifications',
        ]) {
          router.go(path);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            find.byKey(const ValueKey('nav-Beranda')),
            findsNothing,
            reason: 'Bottom bar harus tersembunyi di $path',
          );
          expect(
            find.byTooltip('Kembali'),
            findsWidgets,
            reason: 'Halaman $path harus punya tombol kembali',
          );
        }

        router.go('/home');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const ValueKey('nav-Beranda')), findsOneWidget);
      },
    );

    testWidgets(
      'ProfilePage menyembunyikan Informasi akun, menyinkronkan ikon, dan memperbarui nama lewat sheet Edit Profil',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final initialUser = UserModel(
          id: '01USER00000000000000000001',
          name: 'Farid Lama',
          email: 'farid@student.telkomuniversity.ac.id',
          role: 'MAHASISWA',
          studentId: '1301210001',
          phone: '0811111111',
        );
        final fakeAuth = _FakeAuthService(initialUser);
        final authProvider = AuthProvider(
          authService: fakeAuth,
          initialUser: initialUser,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
              ChangeNotifierProvider(create: (_) => CatProvider()),
              ChangeNotifierProvider(
                create: (_) => FeedingSpotProvider(isDemo: true),
              ),
              ChangeNotifierProvider(
                create: (_) => CatHunterProvider(isDemo: true),
              ),
              ChangeNotifierProvider(create: (_) => AdoptionProvider()),
              ChangeNotifierProvider(create: (_) => IncidentProvider()),
              ChangeNotifierProvider(create: (_) => IdentificationProvider()),
              ChangeNotifierProvider(
                create: (_) => CatSocialProvider(isDemo: true),
              ),
            ],
            child: const MaterialApp(home: ProfilePage()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Informasi akun'), findsNothing);
        expect(find.byType(FeatureArtwork), findsNWidgets(5));
        expect(find.byTooltip('Edit profil'), findsOneWidget);

        await tester.tap(find.byTooltip('Edit profil'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('Edit Profil'), findsOneWidget);
        expect(find.text('Data tetap (tidak dapat diubah)'), findsOneWidget);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Farid Baru');
        await tester.enterText(fields.at(1), '0822222222');
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text('Farid Baru'), findsOneWidget);
        expect(authProvider.user?.phone, '0822222222');
        expect(
          authProvider.user?.email,
          'farid@student.telkomuniversity.ac.id',
        );
      },
    );

    testWidgets(
      'ProfilePage menampilkan dialog konfirmasi sebelum logout',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final initialUser = UserModel(
          id: '01USER00000000000000000002',
          name: 'Farid Uji',
          email: 'farid.uji@student.telkomuniversity.ac.id',
          role: 'MAHASISWA',
        );
        final storage = _MemoryTokenStorage('saved-token');
        final fakeAuth = _FakeAuthService(initialUser);
        final authProvider = AuthProvider(
          authService: fakeAuth,
          initialUser: initialUser,
          tokenStorage: storage,
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
              ChangeNotifierProvider(create: (_) => CatProvider()),
              ChangeNotifierProvider(
                create: (_) => FeedingSpotProvider(isDemo: true),
              ),
              ChangeNotifierProvider(
                create: (_) => CatHunterProvider(isDemo: true),
              ),
              ChangeNotifierProvider(create: (_) => AdoptionProvider()),
              ChangeNotifierProvider(create: (_) => IncidentProvider()),
              ChangeNotifierProvider(create: (_) => IdentificationProvider()),
              ChangeNotifierProvider(
                create: (_) => CatSocialProvider(isDemo: true),
              ),
            ],
            child: const MaterialApp(home: ProfilePage()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        await tester.scrollUntilVisible(find.text('Keluar dari akun'), 250);
        await tester.tap(find.text('Keluar dari akun'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Keluar dari akun?'), findsOneWidget);
        expect(find.text('Batal'), findsOneWidget);
        expect(find.text('Keluar'), findsOneWidget);

        // Tekan Batal -> tetap login
        await tester.tap(find.text('Batal'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Keluar dari akun?'), findsNothing);
        expect(authProvider.isAuthenticated, isTrue);
        expect(storage.token, 'saved-token');
      },
    );

    test(
      'AuthProvider.checkAuthStatus memulihkan sesi tersimpan, menahan token saat error jaringan, dan menghapus saat 401',
      () async {
        final user = UserModel(
          id: '01USER00000000000000000003',
          name: 'Sesi Tersimpan',
          email: 'sesi@student.telkomuniversity.ac.id',
          role: 'MAHASISWA',
        );

        // 1. Token valid -> pulihkan profil
        final storageOk = _MemoryTokenStorage('valid-token');
        final authOk = AuthProvider(
          authService: _FakeAuthService(user),
          tokenStorage: storageOk,
        );
        expect(await authOk.checkAuthStatus(), isTrue);
        expect(authOk.isAuthenticated, isTrue);
        expect(authOk.user?.name, 'Sesi Tersimpan');

        // 2. Error jaringan sementara -> token tetap disimpan
        final storageNet = _MemoryTokenStorage('valid-token');
        final fakeNet = _FakeAuthService(user)
          ..profileError = DioException(
            requestOptions: RequestOptions(path: '/me'),
            type: DioExceptionType.connectionTimeout,
          );
        final authNet = AuthProvider(
          authService: fakeNet,
          tokenStorage: storageNet,
        );
        expect(await authNet.checkAuthStatus(), isFalse);
        expect(storageNet.token, 'valid-token');

        // 3. Error 401 -> token dihapus
        final storage401 = _MemoryTokenStorage('expired-token');
        final fake401 = _FakeAuthService(user)
          ..profileError = DioException(
            requestOptions: RequestOptions(path: '/me'),
            error: ApiException(message: 'Unauthenticated', statusCode: 401),
            response: Response(
              requestOptions: RequestOptions(path: '/me'),
              statusCode: 401,
            ),
          );
        final auth401 = AuthProvider(
          authService: fake401,
          tokenStorage: storage401,
        );
        expect(await auth401.checkAuthStatus(), isFalse);
        expect(storage401.token, isNull);
      },
    );

    testWidgets(
      'HomePage membatasi daftar Kucing kampus maksimal 10 kartu',
      (tester) async {
        tester.view.physicalSize = const Size(412, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final manyCats = List.generate(
          14,
          (i) => CatModel(
            id: '01CAT0000000000000000000${i.toString().padLeft(2, '0')}',
            name: 'Kucing ${i + 1}',
            uniqueCode: 'CAT${(i + 1).toString().padLeft(3, '0')}',
            gender: i.isEven ? 'MALE' : 'FEMALE',
            breed: 'Domestik',
            ageGroup: 'ADULT',
            healthStatus: 'HEALTHY',
            adoptionStatus: 'UNREVIEWED',
            lastSeenLocationName: 'TULT',
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => AuthProvider()),
              ChangeNotifierProvider<CatProvider>(
                create: (_) => _SeededCatProvider(manyCats),
              ),
              ChangeNotifierProvider(
                create: (_) => FeedingSpotProvider(isDemo: true),
              ),
              ChangeNotifierProvider(
                create: (_) => CatHunterProvider(isDemo: true),
              ),
              ChangeNotifierProvider(create: (_) => AdoptionProvider()),
              ChangeNotifierProvider(create: (_) => IncidentProvider()),
              ChangeNotifierProvider(create: (_) => IdentificationProvider()),
              ChangeNotifierProvider(
                create: (_) => CatSocialProvider(isDemo: true),
              ),
            ],
            child: const MaterialApp(home: HomePage()),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));

        final horizontalList = tester.widget<ListView>(
          find.byWidgetPredicate(
            (w) => w is ListView && w.scrollDirection == Axis.horizontal,
          ),
        );
        final delegate =
            horizontalList.childrenDelegate as SliverChildBuilderDelegate;
        // ListView.separated menggunakan childCount = itemCount * 2 - 1
        expect(delegate.estimatedChildCount, 10 * 2 - 1);
      },
    );
  });
}

class _FakeAuthService extends AuthService {
  _FakeAuthService(this._user);
  UserModel _user;
  Object? profileError;

  @override
  Future<UserModel> getProfile() async {
    if (profileError != null) throw profileError!;
    return _user;
  }

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel> updateProfile({required String name, String? phone}) async {
    _user = UserModel(
      id: _user.id,
      name: name.trim(),
      email: _user.email,
      role: _user.role,
      studentId: _user.studentId,
      phone: phone?.trim(),
      emailVerified: _user.emailVerified,
      pointsBalance: _user.pointsBalance,
    );
    return _user;
  }
}

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage(this.token);
  String? token;

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<bool> hasToken() async => token != null && token!.isNotEmpty;
}

class _SeededCatProvider extends CatProvider {
  _SeededCatProvider(this._seeded);
  final List<CatModel> _seeded;

  @override
  List<CatModel> get cats => _seeded;

  @override
  Future<void> fetchCats() async {}
}
