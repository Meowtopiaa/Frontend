import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../cat/data/cat_model.dart';
import '../../cat/logic/cat_provider.dart';
import '../logic/identification_provider.dart';

class ResultPage extends StatelessWidget {
  const ResultPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IdentificationProvider>();
    final cat = provider.matchedCat;
    final confidence = provider.confidence;

    return MeowPage(
      title: 'Hasil Identifikasi',
      bottom: cat != null
          ? MeowButton(
              label: 'Buka Profil Lengkap Kucing',
              icon: Icons.pets_rounded,
              onPressed: () {
                context.read<CatProvider>().setSelectedCat(cat);
                context.push('/cats/${cat.id}');
              },
            )
          : MeowButton(
              label: 'Pindai Ulang',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: () => context.go('/identify'),
            ),
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 8, bottom: 28),
        children: [
          if (cat != null) ...[
            _MatchedHeroCard(cat: cat, confidence: confidence),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle(
                    'Ringkasan Ciri',
                    icon: Icons.fact_check_outlined,
                  ),
                  const SizedBox(height: 14),
                  _SummaryRow('Warna & Pola', cat.displayColorPattern),
                  _SummaryRow('Jenis Kelamin', cat.genderLabel),
                  _SummaryRow('Kondisi', cat.healthLabel),
                  _SummaryRow(
                    'Sterilisasi',
                    cat.sterilizationStatus ? 'Sudah steril' : 'Belum steril',
                  ),
                  if (cat.lastSeenLocationName != null)
                    _SummaryRow('Area Terakhir', cat.lastSeenLocationName!),
                  if (cat.description != null &&
                      cat.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      cat.description!.trim(),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: MeowStyle.brown,
                        height: 1.55,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => context.go('/identify'),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Pindai kucing lainnya'),
            ),
          ] else ...[
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const IconBubble(
                    Icons.search_off_rounded,
                    color: Color(0xFFFFE9E8),
                    foreground: MeowStyle.danger,
                    size: 56,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Belum Ada Kecocokan Pasti',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  MeowPill(
                    'Kecocokan ${confidence.toStringAsFixed(0)}%',
                    color: MeowStyle.lilac,
                    foreground: MeowStyle.brown,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Kucing ini mungkin belum terdaftar di database kampus atau ciri fisiknya mirip dengan beberapa kucing lain.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: MeowStyle.brown,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 18),
                  MeowButton(
                    label: 'Jawab Ulang Ciri Fisik',
                    icon: Icons.refresh_rounded,
                    secondary: true,
                    onPressed: () => context.pushReplacement('/identify/question'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go('/home'),
                    child: const Text('Kembali ke Beranda'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MatchedHeroCard extends StatelessWidget {
  const _MatchedHeroCard({required this.cat, required this.confidence});

  final CatModel cat;
  final double confidence;

  @override
  Widget build(BuildContext context) {
    final code = cat.uniqueCode?.trim();
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x169D4300),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
          height: 270,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cat.primaryPhotoUrl != null && cat.primaryPhotoUrl!.isNotEmpty)
                Image.network(
                  cat.primaryPhotoUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    cat.resolvedFallbackAsset,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Image.asset(cat.resolvedFallbackAsset, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x38131B2E),
                      Colors.transparent,
                      Color(0xDE131B2E),
                    ],
                    stops: [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    MeowPill(
                      confidence >= 99.5
                          ? 'Teridentifikasi · 100%'
                          : 'Kecocokan ${confidence.toStringAsFixed(0)}%',
                      color: const Color(0xFFDCFCE7),
                      foreground: MeowStyle.green,
                      icon: Icons.verified_rounded,
                    ),
                    if (code != null && code.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.56),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cat.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${cat.displayColorPattern} · ${cat.genderLabel}',
                      style: const TextStyle(
                        color: Color(0xFFFDEBD8),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MeowStyle.lavender)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: MeowStyle.brown,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: MeowStyle.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
