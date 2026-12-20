import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_feature.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/data/user_model.dart';
import '../../auth/logic/auth_provider.dart';
import '../../cat_adoption/logic/adoption_provider.dart';
import '../../cat_hunter/logic/cat_hunter_provider.dart';
import '../../feeding_spot/logic/feeding_spot_provider.dart';
import '../../incident_report/logic/incident_provider.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Timer? _purrTimer;
  bool _purring = false;

  @override
  void dispose() {
    _purrTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      if (auth.isAuthenticated) {
        context.read<CatHunterProvider>().loadAll().catchError((_) {});
        context.read<FeedingSpotProvider>().fetchMyActivities(
          silentAuthError: true,
        );
        context.read<IncidentProvider>().fetchMyIncidents().catchError((_) {});
      }
    });
  }

  void _triggerPurr() {
    _purrTimer?.cancel();
    setState(() => _purring = true);
    _purrTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _purring = false);
    });
  }

  void _showEditProfileSheet(BuildContext context, UserModel user) {
    final formKey = GlobalKey<FormState>();
    String nameValue = user.name;
    String phoneValue = user.phone ?? '';
    String? submitError;
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFBF7),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          Future<void> submit() async {
            if (!formKey.currentState!.validate() || saving) return;
            setSheetState(() {
              saving = true;
              submitError = null;
            });
            final auth = context.read<AuthProvider>();
            final ok = await auth.updateProfile(
              name: nameValue,
              phone: phoneValue,
            );
            if (!sheetCtx.mounted) return;
            if (ok) {
              Navigator.pop(sheetCtx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profil berhasil diperbarui.')),
                );
              }
              return;
            }
            setSheetState(() {
              saving = false;
              submitError =
                  auth.errorMessage ?? 'Gagal memperbarui profil. Coba lagi.';
            });
          }

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                10,
                20,
                20 + MediaQuery.viewInsetsOf(sheetCtx).bottom,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2D6C8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Edit Profil',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: Color(0xFF231914),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup',
                            onPressed: saving
                                ? null
                                : () => Navigator.pop(sheetCtx),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const _FieldLabel('Nama lengkap'),
                      const SizedBox(height: 6),
                      TextFormField(
                        initialValue: nameValue,
                        onChanged: (v) => nameValue = v,
                        enabled: !saving,
                        textCapitalization: TextCapitalization.words,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(255),
                        ],
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama lengkap wajib diisi.';
                          }
                          return null;
                        },
                        decoration: _sheetInputDecoration('Masukkan nama'),
                      ),
                      const SizedBox(height: 14),
                      const _FieldLabel('Nomor telepon'),
                      const SizedBox(height: 6),
                      TextFormField(
                        initialValue: phoneValue,
                        onChanged: (v) => phoneValue = v,
                        enabled: !saving,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [LengthLimitingTextInputFormatter(20)],
                        decoration: _sheetInputDecoration(
                          'Contoh: 081234567890 (opsional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2EBE2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE6DBD0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13.5,
                                  color: Color(0xFF7B6759),
                                ),
                                SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    'Data tetap (tidak dapat diubah)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF7B6759),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _LockedInfoRow(label: 'Email', value: user.email),
                            if (user.role.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              _LockedInfoRow(
                                label: 'Peran',
                                value: _formatUserRole(user.role),
                              ),
                            ],
                            if (user.studentId != null &&
                                user.studentId!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              _LockedInfoRow(
                                label: 'NIM / ID',
                                value: user.studentId!,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (submitError != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          submitError!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFB42318),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: MeowStyle.orange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: saving ? null : submit,
                          child: saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Simpan Perubahan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  InputDecoration _sheetInputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF9A8577)),
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE6DBD0)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFE6DBD0)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: MeowStyle.orange, width: 1.4),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final feeding = context.watch<FeedingSpotProvider>();
    final hunter = context.watch<CatHunterProvider>();
    final incidents = context.watch<IncidentProvider>();
    final adoption = context.watch<AdoptionProvider>();

    final points = feeding.isDemo
        ? feeding.creditedPoints
        : (user?.pointsBalance ?? 0);
    final feedingCount = feeding.history.length;
    final catDexValue = hunter.totalCatalogCats > 0
        ? '${hunter.totalCatsCollected}/${hunter.totalCatalogCats}'
        : '${hunter.totalCatsCollected}';
    final bottomPadding =
        math.max(MediaQuery.paddingOf(context).bottom, 84.0) + 28;

    return MeowPage(
      back: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: Column(
                      children: [
                  InteractiveCatCompanion(
                    size: 86,
                    circular: true,
                    onPetted: _triggerPurr,
                    mood: _purring
                        ? CatCompanionMood.happy
                        : CatCompanionMood.curious,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? 'Teman Kucing',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: MeowStyle.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _purring
                        ? 'Meong! Makasih sudah peduli kucing kampus.'
                        : (user?.email ??
                            'Masuk untuk menyimpan kepedulianmu.'),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MeowStyle.brown,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        if (user.role.trim().isNotEmpty)
                          MeowPill(
                            _formatUserRole(user.role),
                            color: MeowStyle.peach.withValues(alpha: 0.7),
                            foreground: MeowStyle.orangeDark,
                          ),
                        if (hunter.totalEncounters > 0)
                          MeowPill(
                            hunter.dynamicTitle,
                            color: MeowStyle.lilac,
                            foreground: const Color(0xFF5D3FD3),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF4EDE4),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFFE8DED1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ProfileMetric(
                              value: '$points',
                              label: 'Poin',
                              accent: MeowStyle.orangeDark,
                              onTap: () => context.go('/activity'),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: kMeowCardBorder,
                          ),
                          Expanded(
                            child: _ProfileMetric(
                              value: '$feedingCount',
                              label: 'Pakan',
                              accent: MeowStyle.green,
                              onTap: () => context.go('/activity'),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: kMeowCardBorder,
                          ),
                          Expanded(
                            child: _ProfileMetric(
                              value: catDexValue,
                              label: 'Cat-Dex',
                              accent: const Color(0xFF5D3FD3),
                              onTap: () => context.go('/hunter'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 18),
                    MeowButton(
                      label: 'Masuk ke akun',
                      icon: Icons.login_rounded,
                      onPressed: () => context.push('/login'),
                    ),
                  ],
                      ],
                    ),
                  ),
                  if (user != null)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Tooltip(
                        message: 'Edit profil',
                        child: Material(
                          color: const Color(0xFFF6EFE7),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _showEditProfileSheet(context, user),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                Icons.edit_outlined,
                                size: 19,
                                color: Color(0xFF231914),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionTitle('Koleksi & Status Saya'),
            const SizedBox(height: 10),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _FeatureMenuTile(
                    feature: AppFeature.hunter,
                    title: 'Cat-Dex & Kafe Kucing',
                    subtitle: hunter.selectedAvatarCat != null
                        ? 'Avatar aktif: ${hunter.selectedAvatarCat!.name}'
                        : 'Kumpulkan stiker & pilih kucing favoritmu',
                    onTap: () => context.go('/hunter'),
                  ),
                  const Divider(
                    height: 1,
                    indent: 66,
                    endIndent: 18,
                    color: kMeowCardBorder,
                  ),
                  _FeatureMenuTile(
                    feature: AppFeature.adoption,
                    title: 'Pengajuan & Adopsi Saya',
                    subtitle: adoption.myActiveAdoptions.isNotEmpty
                        ? '${adoption.myActiveAdoptions.length} adopsi aktif'
                        : 'Pantau status adopsi kucing kampus',
                    onTap: () => context.go('/adoption'),
                  ),
                  const Divider(
                    height: 1,
                    indent: 66,
                    endIndent: 18,
                    color: kMeowCardBorder,
                  ),
                  _FeatureMenuTile(
                    feature: AppFeature.incident,
                    title: 'Laporan Insiden Saya',
                    subtitle: incidents.myIncidents.isNotEmpty
                        ? '${incidents.myIncidents.length} laporan tercatat'
                        : 'Pantau penanganan laporan darurat',
                    onTap: () => context.go('/incidents'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SimpleMenuTile(
                    icon: Icons.local_hospital_rounded,
                    color: MeowStyle.teal,
                    title: 'Kontak Dokter Hewan',
                    subtitle: 'Daftar klinik terdekat sekitar kampus',
                    onTap: () => context.push('/incidents/vets'),
                  ),
                  const Divider(
                    height: 1,
                    indent: 66,
                    endIndent: 18,
                    color: kMeowCardBorder,
                  ),
                  _SimpleMenuTile(
                    icon: Icons.info_rounded,
                    color: MeowStyle.orange,
                    title: 'Tentang Meowtopia',
                    subtitle: 'Versi 1.0.0 · Universitas Telkom',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: AppConstants.appName,
                      applicationVersion: '1.0.0',
                      applicationIcon: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 48,
                          height: 48,
                        ),
                      ),
                      children: const [
                        Text(
                          'Ekosistem kepedulian dan kesejahteraan kucing kampus. Capstone Design Project, Universitas Telkom.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (user != null) ...[
              const SizedBox(height: 22),
              MeowButton(
                label: 'Keluar dari akun',
                icon: Icons.logout_rounded,
                secondary: true,
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogCtx) => AlertDialog(
                      title: const Text('Keluar dari akun?'),
                      content: const Text(
                        'Kamu perlu masuk lagi untuk mencatat pemberian pakan dan melihat poinmu.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogCtx, false),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: MeowStyle.orange,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(dialogCtx, true),
                          child: const Text('Keluar'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !context.mounted) return;
                  try {
                    await auth.logout();
                    if (context.mounted) {
                      context.read<FeedingSpotProvider>().clearUserData();
                      context.go('/home');
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Belum dapat keluar. Silakan coba lagi.',
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatUserRole(String raw) {
    final upper = raw.trim().toUpperCase();
    return switch (upper) {
      'MAHASISWA' => 'Mahasiswa',
      'DOSEN' => 'Dosen',
      'STAF' || 'STAFF' => 'Staf Kampus',
      'ADMIN' || 'SUPER_ADMIN' => 'Pengelola Kampus',
      _ => raw,
    };
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.value,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String value;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: Color(0xFF4A3A30),
      ),
    );
  }
}

class _LockedInfoRow extends StatelessWidget {
  const _LockedInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF7B6759)),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF4A3A30),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureMenuTile extends StatelessWidget {
  const _FeatureMenuTile({
    required this.feature,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final AppFeature feature;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minVerticalPadding: 11,
      leading: FeatureArtwork(feature: feature, size: 38),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: MeowStyle.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: MeowStyle.brown),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: MeowStyle.brown,
      ),
      onTap: onTap,
    );
  }
}

class _SimpleMenuTile extends StatelessWidget {
  const _SimpleMenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minVerticalPadding: 11,
      leading: FeatureArtwork.custom(icon: icon, color: color, size: 38),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: MeowStyle.ink,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: MeowStyle.brown),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: MeowStyle.brown,
      ),
      onTap: onTap,
    );
  }
}
