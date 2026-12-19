import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/adoption_enums.dart';
import 'adoption_theme.dart';

const _monthsId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Tanggal ringkas berbahasa Indonesia dalam WIB, misalnya "5 Nov 2026".
/// Waktu dari server disimpan UTC (PRD 2), jadi dikonversi ke UTC+7 dulu.
String formatAdoptionDate(DateTime date) {
  final wib = date.isUtc ? date.add(const Duration(hours: 7)) : date;
  return '${wib.day} ${_monthsId[wib.month - 1]} ${wib.year}';
}

// ═══════════════════════════════════════════════════════════════════════════
// TOMBOL
// ═══════════════════════════════════════════════════════════════════════════

/// Tombol utama adopsi.
class AdoptionPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double? minWidth;

  const AdoptionPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.minWidth,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: minWidth,
      child: FilledButton(
        style: AdoptionTheme.primaryButtonStyle,
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AdoptionTheme.textHint),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
                ],
              ),
      ),
    );
  }
}

/// Tombol sekunder adopsi untuk aksi tambahan.
class AdoptionSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  const AdoptionSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: AdoptionTheme.secondaryButtonStyle,
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17),
            const SizedBox(width: 6),
          ],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TATA LETAK BAGIAN
// ═══════════════════════════════════════════════════════════════════════════

/// Satu bagian halaman dalam kartu kaca: judul, keterangan opsional, lalu isi.
class AdoptionSection extends StatelessWidget {
  final String title;
  final String? description;
  final Widget child;
  final Widget? trailing;

  const AdoptionSection({
    super.key,
    required this.title,
    required this.child,
    this.description,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AdoptionTheme.sp16),
      child: Container(
        width: double.infinity,
        padding: AdoptionTheme.padCard,
        decoration: AdoptionTheme.cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(title, style: AdoptionTheme.sectionTitleStyle)),
                if (trailing != null) trailing!,
              ],
            ),
            if (description != null) ...[
              const SizedBox(height: AdoptionTheme.sp4),
              Text(description!, style: AdoptionTheme.bodyStyle),
            ],
            const SizedBox(height: AdoptionTheme.sp12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Baris label dan nilai untuk ringkasan data (detail, pengambilan, dsb.).
class AdoptionInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const AdoptionInfoRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(label, style: AdoptionTheme.bodyStyle),
          ),
          const SizedBox(width: AdoptionTheme.sp12),
          Expanded(
            child: Text(
              value,
              style: AdoptionTheme.bodyStyle.copyWith(
                color: AdoptionTheme.textMain,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Latar krem dengan semburat oranye di atas, sama dengan MeowPage milik Core.
class AdoptionBackground extends StatelessWidget {
  final Widget child;

  const AdoptionBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AdoptionTheme.pageGradient),
      child: SizedBox.expand(child: child),
    );
  }
}

/// Jarak gulir halaman. Bagian bawah ditambah tinggi navigasi melayang dari
/// shell (MediaQuery.padding.bottom), sama seperti MeowPage.scrollPadding,
/// supaya tombol dan isi terakhir tidak tertutup navigasi.
EdgeInsets adoptionScrollPadding(
  BuildContext context, {
  double top = 12,
  double bottom = 28,
}) {
  return EdgeInsets.fromLTRB(
      20, top, 20, bottom + MediaQuery.paddingOf(context).bottom);
}

/// Pembungkus halaman: latar gradasi, lebar konten dibatasi, dan jarak bawah
/// yang aman dari navigasi.
class AdoptionPageBody extends StatelessWidget {
  final List<Widget> children;

  const AdoptionPageBody({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return AdoptionBackground(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AdoptionTheme.maxContentWidth),
          child: ListView(
              padding: adoptionScrollPadding(context), children: children),
        ),
      ),
    );
  }
}

/// App bar halaman adopsi, sama dengan MeowPage: judul rata kiri dan tombol
/// kembali bulat. Tanpa riwayat navigasi, kembali ke Beranda.
class AdoptionAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;

  const AdoptionAppBar({super.key, required this.title, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AdoptionTheme.pageBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      automaticallyImplyLeading: false,
      leadingWidth: 60,
      titleSpacing: 12,
      leading: Padding(
        padding: const EdgeInsets.only(left: 20),
        child: Align(
          alignment: Alignment.centerLeft,
          child: MeowCircleButton(
            tooltip: 'Kembali',
            icon: Icons.arrow_back_rounded,
            onTap: () => context.canPop() ? context.pop() : context.go('/home'),
          ),
        ),
      ),
      title: Text(title, style: AdoptionTheme.appBarTitleStyle),
      centerTitle: false,
      actions: actions == null
          ? null
          : [
              for (final action in actions!)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: action,
                ),
              const SizedBox(width: 20),
            ],
    );
  }
}

/// Tombol ikon bulat untuk aksi di [AdoptionAppBar].
class AdoptionAppBarAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const AdoptionAppBarAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return MeowCircleButton(tooltip: tooltip, icon: icon, onTap: onPressed);
  }
}

/// Kartu ringkasan di atas halaman adopsi, sama gayanya dengan kartu
/// ringkasan Spot Makan: ikon timbul warna Adopsi lalu judul dan keterangan.
class AdoptionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? overline;
  final IconData icon;
  final Widget? footer;

  const AdoptionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.overline,
    this.icon = Icons.pets_rounded,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AdoptionTheme.sp16),
      child: Container(
        width: double.infinity,
        padding: AdoptionTheme.padCard,
        decoration: AdoptionTheme.cardDecoration,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: FeatureArtwork.custom(
                icon: icon,
                color: MeowStyle.rose,
                size: 48,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (overline != null) ...[
                    Text(
                      overline!,
                      style: AdoptionTheme.captionStyle.copyWith(
                        color: AdoptionTheme.accentDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                  Text(
                    title,
                    style: AdoptionTheme.headlineStyle.copyWith(fontSize: 20),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(subtitle!, style: AdoptionTheme.bodyStyle),
                  ],
                  if (footer != null) ...[
                    const SizedBox(height: 12),
                    footer!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu sambutan oranye dengan maskot, sama gayanya dengan kartu utama di
/// Beranda. Dipakai di halaman utama Adopsi dan Kucing Saya.
class AdoptionHeroCard extends StatelessWidget {
  final String title;
  final String message;
  final Widget? action;
  final String mascotAsset;

  const AdoptionHeroCard({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.mascotAsset = 'assets/images/mascot_cartoon_happy.png',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final mascot = constraints.maxWidth < 300
            ? 72.0
            : compact
                ? 92.0
                : 124.0;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFA94D),
                Color(0xFFFF8A34),
                AdoptionTheme.accent
              ],
              stops: [0, .55, 1],
            ),
            border: Border.all(
                color: Colors.white.withValues(alpha: .72), width: 1.4),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x2CF97316),
                  blurRadius: 24,
                  offset: Offset(0, 10)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                Positioned(
                  left: -32,
                  top: -36,
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: .14),
                    ),
                  ),
                ),
                Positioned(
                  right: -24,
                  bottom: -28,
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        Colors.white.withValues(alpha: .34),
                        Colors.white.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(compact ? 18 : 22, 20, 8, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Inter',
                                  fontSize: compact ? 21 : 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.6,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                message,
                                style: const TextStyle(
                                  color: Color(0xFFFFF6EE),
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  height: 1.45,
                                ),
                              ),
                              if (action != null) ...[
                                const SizedBox(height: 14),
                                action!,
                              ],
                            ],
                          ),
                        ),
                      ),
                      ExcludeSemantics(
                        child: Image.asset(
                          mascotAsset,
                          width: mascot,
                          height: mascot,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => SizedBox(width: mascot),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Tombol putih di atas kartu oranye.
class AdoptionHeroButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  const AdoptionHeroButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AdoptionTheme.accentDark,
        elevation: 0,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (icon != null) ...[
            const SizedBox(width: 6),
            Icon(icon, size: 17),
          ],
        ],
      ),
    );
  }
}

/// Judul bagian di luar kartu, seperti "Daftar spot" di Spot Makan.
class AdoptionSectionHeading extends StatelessWidget {
  final String title;
  final String? trailing;

  const AdoptionSectionHeading(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -.35,
              color: AdoptionTheme.textMain,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AdoptionTheme.textHint,
            ),
          ),
      ],
    );
  }
}

/// Kartu pintasan kecil berikon, seperti kartu ringkasan di Beranda.
class AdoptionQuickTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const AdoptionQuickTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AdoptionTheme.cardDecoration.copyWith(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                ExcludeSemantics(
                  child:
                      FeatureArtwork.custom(icon: icon, color: color, size: 40),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AdoptionTheme.textMain,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AdoptionTheme.captionStyle,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    size: 20, color: AdoptionTheme.textHint),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FOTO KUCING
// ═══════════════════════════════════════════════════════════════════════════

/// Foto contoh untuk kucing tiruan di mode demo, dipilih dari nama dan
/// warna bulu. Di jalur API tidak dipakai supaya tidak menampilkan kucing lain.
String adoptionDemoCatAsset(String name, [String? colorPattern]) {
  final hay = '${colorPattern ?? ''} $name'.toLowerCase();
  if (hay.contains('calico') || hay.contains('miko')) {
    return 'assets/images/figma/mochi.png';
  }
  if (hay.contains('tuxedo') || hay.contains('hitam')) {
    return 'assets/images/cat_hitam_happy.png';
  }
  if (hay.contains('putih') || hay.contains('luna')) {
    return 'assets/images/cat_putih_happy.png';
  }
  if (hay.contains('abu') || hay.contains('tabby') || hay.contains('boni')) {
    return 'assets/images/cat_photo_oyen.png';
  }
  return 'assets/images/figma/oyen.png';
}

/// Latar foto kosong: krem hangat dengan jejak kaki, sama dengan kartu
/// kucing di Beranda.
class AdoptionPhotoPlaceholder extends StatelessWidget {
  final double iconSize;

  const AdoptionPhotoPlaceholder({super.key, this.iconSize = 36});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AdoptionTheme.photoBg,
      child: Center(
        child: Icon(
          Icons.pets_rounded,
          size: iconSize,
          color: AdoptionTheme.photoIcon,
        ),
      ),
    );
  }
}

/// Foto kucing. [photoUrl] kosong memakai [fallbackAsset] (mode demo) atau
/// latar krem dengan jejak kaki.
class CatPhotoBox extends StatelessWidget {
  final String? photoUrl;
  final String? fallbackAsset;
  final BorderRadius? borderRadius;
  final double? height;
  final double aspectRatio;

  const CatPhotoBox({
    super.key,
    this.photoUrl,
    this.fallbackAsset,
    this.borderRadius,
    this.height,
    this.aspectRatio = 4 / 3,
  });

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? AdoptionTheme.borderPhoto;
    const placeholder = AdoptionPhotoPlaceholder();
    final hasUrl = photoUrl != null && photoUrl!.isNotEmpty;

    final Widget image;
    if (hasUrl) {
      image = CachedNetworkImage(
        imageUrl: photoUrl!,
        fit: BoxFit.cover,
        height: height,
        placeholder: (_, __) => const ColoredBox(color: AdoptionTheme.photoBg),
        errorWidget: (_, __, ___) => placeholder,
      );
    } else if (fallbackAsset != null) {
      image = Image.asset(
        fallbackAsset!,
        fit: BoxFit.cover,
        cacheWidth: 480,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else {
      image = placeholder;
    }

    return ClipRRect(
      borderRadius: br,
      child: AspectRatio(aspectRatio: aspectRatio, child: image),
    );
  }
}

/// Slot foto dari kamera aplikasi (galeri tidak dipakai, PRD 4.7).
class CameraPhotoSlot extends StatelessWidget {
  final String? localPath;
  final VoidCallback onTap;
  final String hint;

  const CameraPhotoSlot({
    super.key,
    required this.onTap,
    this.localPath,
    this.hint = 'Ambil foto',
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = localPath != null && localPath!.isNotEmpty;

    return Semantics(
      button: true,
      label:
          hasPhoto ? 'Foto sudah diambil. Ketuk untuk mengambil ulang' : hint,
      child: Material(
        color:
            hasPhoto ? AdoptionTheme.successLight : AdoptionTheme.accentSurface,
        shape: RoundedRectangleBorder(
          borderRadius: AdoptionTheme.borderMd,
          side: BorderSide(
            color: hasPhoto ? AdoptionTheme.success : AdoptionTheme.accentLight,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AdoptionTheme.borderMd,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: [
                Icon(
                  hasPhoto ? Icons.check_rounded : Icons.photo_camera_outlined,
                  size: 22,
                  color:
                      hasPhoto ? AdoptionTheme.success : AdoptionTheme.accent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasPhoto ? 'Foto sudah diambil' : hint,
                        style: AdoptionTheme.bodyStyle.copyWith(
                          color: AdoptionTheme.textMain,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasPhoto
                            ? 'Ketuk untuk mengambil ulang'
                            : 'Kamera akan terbuka. Foto dari galeri tidak bisa dipakai.',
                        style: AdoptionTheme.captionStyle,
                      ),
                    ],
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

// ═══════════════════════════════════════════════════════════════════════════
// BANNER INFO
// ═══════════════════════════════════════════════════════════════════════════

/// Pesan sebaris di dalam halaman. [variant]: 'info' | 'warning' | 'success' | 'danger'.
/// Tampil sebagai blok datar dengan garis warna di kiri.
class AdoptionBanner extends StatelessWidget {
  final String message;
  final String? title;
  final String variant;
  final IconData? icon;
  final Widget? action;

  const AdoptionBanner({
    super.key,
    required this.message,
    this.title,
    this.variant = 'info',
    this.icon,
    this.action,
  });

  Color get _bg => switch (variant) {
        'warning' => AdoptionTheme.warningLight,
        'success' => AdoptionTheme.successLight,
        'danger' => AdoptionTheme.dangerLight,
        _ => AdoptionTheme.chipBg,
      };

  Color get _fg => switch (variant) {
        'warning' => AdoptionTheme.warning,
        'success' => AdoptionTheme.success,
        'danger' => AdoptionTheme.danger,
        _ => AdoptionTheme.textSub,
      };

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(
            title!,
            style: AdoptionTheme.bodyStyle.copyWith(
              color: _fg,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
        ],
        Text(
          message,
          style:
              AdoptionTheme.bodyStyle.copyWith(color: AdoptionTheme.textMain),
        ),
        if (action != null) ...[
          const SizedBox(height: 10),
          action!,
        ],
      ],
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: AdoptionTheme.borderMd,
        border: Border.all(color: _fg.withValues(alpha: .16)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: icon == null
          ? body
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(icon, size: 20, color: _fg),
                ),
                const SizedBox(width: 10),
                Expanded(child: body),
              ],
            ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// STATE KOSONG & STATE GAGAL
// ═══════════════════════════════════════════════════════════════════════════

/// State kosong: kalimat yang menjelaskan keadaan dan langkah berikutnya.
class AdoptionEmptyState extends StatelessWidget {
  final String message;
  final String? submessage;
  final IconData icon;
  final Widget? action;

  const AdoptionEmptyState({
    super.key,
    required this.message,
    this.submessage,
    this.icon = Icons.pets_rounded,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AdoptionTheme.sp16),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      decoration: AdoptionTheme.cardDecoration,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: FeatureArtwork.custom(
              icon: icon,
              color: MeowStyle.rose,
              size: 56,
            ),
          ),
          const SizedBox(height: AdoptionTheme.sp16),
          Text(
            message,
            style: AdoptionTheme.subtitleStyle,
            textAlign: TextAlign.center,
          ),
          if (submessage != null) ...[
            const SizedBox(height: AdoptionTheme.sp4),
            Text(
              submessage!,
              style: AdoptionTheme.bodyStyle,
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AdoptionTheme.sp16),
            action!,
          ],
        ],
      ),
    );
  }
}

/// State gagal muat (jaringan atau server).
class AdoptionErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const AdoptionErrorState({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AdoptionTheme.sp32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExcludeSemantics(
              child: FeatureArtwork.custom(
                icon: Icons.cloud_off_rounded,
                color: MeowStyle.orange,
                size: 56,
              ),
            ),
            const SizedBox(height: AdoptionTheme.sp16),
            const Text('Data belum bisa dimuat',
                style: AdoptionTheme.subtitleStyle),
            const SizedBox(height: AdoptionTheme.sp4),
            Text(
              message,
              style: AdoptionTheme.bodyStyle,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AdoptionTheme.sp16),
              AdoptionSecondaryButton(
                label: 'Coba lagi',
                onPressed: onRetry,
                icon: Icons.refresh_rounded,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LABEL STATUS
// ═══════════════════════════════════════════════════════════════════════════

/// Label status ringkas: teks berwarna di latar lembut, tanpa garis tepi.
class AdoptionStatusChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color? backgroundColor;

  const AdoptionStatusChip({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return _StatusLabel(
      label: label,
      color: color,
      background: backgroundColor ?? color.withValues(alpha: 0.1),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const _StatusLabel({
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AdoptionTheme.borderPill,
      ),
      child: Text(
        label,
        style: AdoptionTheme.captionStyle.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Label status kelayakan adopter (ADP-01..04).
class ApplicationStatusBadge extends StatelessWidget {
  final ApplicationStatus status;

  const ApplicationStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return _StatusLabel(
      label: status.labelId,
      color: status.color,
      background: status.backgroundColor,
    );
  }
}

/// Label status adopsi aktif (ADP-08).
class ActiveAdoptionStatusBadge extends StatelessWidget {
  final ActiveAdoptionStatus status;

  const ActiveAdoptionStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return _StatusLabel(
      label: status.labelId,
      color: status.color,
      background: status.backgroundColor,
    );
  }
}

/// Pemberitahuan bahwa adopsi hanya untuk mahasiswa (ADP-01).
/// Tombol ganti tipe akun hanya muncul di mode debug untuk uji data tiruan.
class StudentRequirementBanner extends StatelessWidget {
  final String currentUserType;
  final VoidCallback? onSwitchToStudent;

  const StudentRequirementBanner({
    super.key,
    required this.currentUserType,
    this.onSwitchToStudent,
  });

  @override
  Widget build(BuildContext context) {
    final isStudent = currentUserType.toLowerCase() == 'mahasiswa';
    if (isStudent) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AdoptionTheme.sp16),
      child: AdoptionBanner(
        variant: 'danger',
        title: 'Adopsi hanya untuk mahasiswa',
        message:
            'Akunmu terdaftar sebagai $currentUserType. Pengajuan adopsi hanya bisa dibuat '
            'dengan akun mahasiswa yang emailnya sudah terverifikasi.',
        action: (kDebugMode && onSwitchToStudent != null)
            ? TextButton(
                onPressed: onSwitchToStudent,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 32),
                  foregroundColor: AdoptionTheme.accent,
                ),
                child: const Text('Uji sebagai mahasiswa (debug)'),
              )
            : null,
      ),
    );
  }
}

/// Tahapan pengajuan: Draf, Dikirim, Keputusan admin.
class ApplicationStatusTimeline extends StatelessWidget {
  final ApplicationStatus currentStatus;
  final bool precheckPassed;

  const ApplicationStatusTimeline({
    super.key,
    required this.currentStatus,
    required this.precheckPassed,
  });

  @override
  Widget build(BuildContext context) {
    final decisionLabel = switch (currentStatus) {
      ApplicationStatus.REVISION_REQUESTED => 'Perlu revisi',
      ApplicationStatus.REJECTED => 'Ditolak',
      ApplicationStatus.APPROVED => 'Disetujui',
      _ => 'Keputusan admin',
    };
    final steps = ['Draf', 'Dikirim', decisionLabel];
    final activeIndex = switch (currentStatus) {
      ApplicationStatus.DRAFT => 0,
      ApplicationStatus.SUBMITTED => 1,
      _ => 2,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(steps.length, (i) {
            final reached = i <= activeIndex;
            final color = i == activeIndex && activeIndex == 2
                ? currentStatus.color
                : (reached ? AdoptionTheme.accent : AdoptionTheme.divider);
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == steps.length - 1 ? 0 : 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      steps[i],
                      style: AdoptionTheme.captionStyle.copyWith(
                        color: i == activeIndex
                            ? AdoptionTheme.textMain
                            : AdoptionTheme.textHint,
                        fontWeight: i == activeIndex
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        if (currentStatus != ApplicationStatus.DRAFT) ...[
          const SizedBox(height: AdoptionTheme.sp12),
          Text(
            precheckPassed
                ? 'Pemeriksaan otomatis: data lengkap.'
                : 'Pemeriksaan otomatis: ada syarat yang belum terpenuhi.',
            style: AdoptionTheme.captionStyle.copyWith(
              color: precheckPassed
                  ? AdoptionTheme.success
                  : AdoptionTheme.warning,
            ),
          ),
        ],
      ],
    );
  }
}
