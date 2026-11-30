import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/feeding_session.dart';
import '../logic/feeding_spot_provider.dart';
import 'feeding_widgets.dart';

class FeedingSubmissionPage extends StatefulWidget {
  const FeedingSubmissionPage({super.key, required this.submissionId});
  final String submissionId;

  @override
  State<FeedingSubmissionPage> createState() => _FeedingSubmissionPageState();
}

class _FeedingSubmissionPageState extends State<FeedingSubmissionPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FeedingSpotProvider>();
      if (!provider.isDemo &&
          provider.submissionById(widget.submissionId) == null) {
        provider.fetchMyActivities();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedingSpotProvider>();
    final item = provider.submissionById(widget.submissionId);
    if (item == null) {
      return MeowPage(
        title: 'Status Pengajuan',
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: provider.isLoadingHistory
              ? const Center(child: LoadingIndicator())
              : FeedingMessage(
                  provider.historyErrorMessage ??
                      'Pengajuan tidak ditemukan. Silakan muat ulang riwayat aktivitasmu.',
                  action: 'Lihat aktivitas',
                  onAction: () => context.go('/activity'),
                ),
        ),
      );
    }
    final verified = item.status == FeedingStatus.verified;
    final rejected = item.status == FeedingStatus.rejected;
    return MeowPage(
      title: 'Status Pengajuan',
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 0, bottom: 30),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: SizedBox(
              height: 300,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/figma/ginger-cat-hero.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x55283044), Color(0xF20A0E14)],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: MeowStyle.peach,
                                border: Border.all(
                                  color: MeowStyle.orange,
                                  width: 3,
                                ),
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/images/figma/meowtopia-badge.png',
                                  width: 56,
                                  height: 56,
                                ),
                              ),
                            ),
                            Positioned(
                              top: -3,
                              right: -3,
                              child: CircleAvatar(
                                radius: 13,
                                backgroundColor: verified
                                    ? MeowStyle.green
                                    : rejected
                                    ? MeowStyle.danger
                                    : MeowStyle.orange,
                                child: Icon(
                                  verified
                                      ? Icons.check_rounded
                                      : rejected
                                      ? Icons.priority_high_rounded
                                      : Icons.schedule_rounded,
                                  color: Colors.white,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          verified
                              ? 'Kebaikanmu terverifikasi!'
                              : rejected
                              ? 'Bukti perlu ditinjau kembali'
                              : provider.isDemo
                              ? 'Pengajuan contoh dibuat!'
                              : 'Bukti berhasil dikirim!',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          verified
                              ? 'Terima kasih telah merawat kucing kampus.'
                              : rejected
                              ? 'Lihat alasan pemeriksaan pada ringkasan.'
                              : 'Terima kasih sudah peduli.\nBukti menunggu pemeriksaan.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFCED4DE),
                            fontSize: 13,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 20),
                        MeowPill(
                          item.statusLabel,
                          color: const Color(0x99283044),
                          foreground: MeowStyle.peach,
                          icon: verified
                              ? Icons.verified_outlined
                              : Icons.schedule_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle(
                  'Ringkasan Pengajuan',
                  icon: Icons.receipt_long_outlined,
                ),
                const SizedBox(height: 10),
                Text(
                  'Ref ${item.feedingRecordRef ?? item.id} · ID ${item.id}',
                  style: const TextStyle(fontSize: 10, color: MeowStyle.brown),
                ),
                const Divider(height: 28, color: MeowStyle.lilac),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: item.photo != null
                      ? Image.memory(
                          item.photo!.bytes,
                          height: 175,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : item.firstEvidenceUrl != null
                      ? Image.network(
                          item.firstEvidenceUrl!,
                          height: 175,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        )
                      : provider.isDemo
                      ? Image.asset(
                          'assets/images/figma/feeding-proof-summary.png',
                          height: 175,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : const SizedBox.shrink(),
                ),
                if (item.evidence.length > 1) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final photo in item.evidence.skip(1))
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              photo.bytes,
                              width: 70,
                              height: 60,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                _ReportLine(
                  label: 'LOKASI TITIK',
                  value: item.spot.name,
                  icon: Icons.location_on_outlined,
                ),
                _ReportLine(
                  label: 'PAKAN DIBERIKAN',
                  value: '${item.foodLabel}\n${item.quantity}',
                  icon: Icons.restaurant_rounded,
                ),
                _ReportLine(
                  label: 'WAKTU PENGAJUAN',
                  value:
                      '${relativeTime(item.createdAt)}\n${wibTime(item.createdAt)}',
                  icon: Icons.schedule_rounded,
                ),
                if (item.notes.isNotEmpty)
                  _ReportLine(
                    label: 'CATATAN',
                    value: item.notes,
                    icon: Icons.notes_rounded,
                  ),
                if (item.reason != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9E8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.reason!,
                      style: const TextStyle(
                        color: MeowStyle.danger,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
                if (item.appealStatus == 'PENDING' && item.appealReason != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Banding sedang ditinjau reviewer',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.appealReason!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF92400E),
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (rejected && item.appealStatus != 'PENDING') ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.gavel_rounded, size: 17),
                      label: const Text('Ajukan Banding (AFS-12)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MeowStyle.orangeDark,
                        side: const BorderSide(color: MeowStyle.orange),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final ctrl = TextEditingController();
                        final reason = await showDialog<String>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Ajukan Banding'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jelaskan mengapa pengajuan ini perlu ditinjau ulang (minimal 10 karakter):',
                                  style: TextStyle(fontSize: 13),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: ctrl,
                                  maxLines: 3,
                                  maxLength: 500,
                                  decoration: const InputDecoration(
                                    hintText: 'Contoh: Foto diambil langsung di spot setelah mengisi mangkuk...',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text('Batal'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
                                child: const Text('Kirim Banding'),
                              ),
                            ],
                          ),
                        );
                        if (reason == null || reason.isEmpty || !context.mounted) return;
                        try {
                          await context.read<FeedingSpotProvider>().appealSubmission(item.id, reason);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Banding berhasil dikirim dan masuk antrean review.'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.toString().replaceFirst('Bad state: ', '')),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ],
                if (item.rewardCapped) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      border: Border.all(color: const Color(0xFFFFEDD5)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: Color(0xFFC2410C), size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Aktivitas terverifikasi penuh, namun kuota reward pakan harian Anda sudah tercapai (reward capped). Poin tidak ditambahkan lagi hari ini.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF9A3412),
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Row(
              children: [
                const IconBubble(
                  Icons.stars_outlined,
                  color: MeowStyle.mint,
                  foreground: MeowStyle.green,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Status reward',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.creditedPoints > 0
                            ? '${item.rewardStatusLabel} · +${item.creditedPoints} poin ${provider.isDemo ? 'contoh' : 'dikreditkan'}'
                            : item.rewardStatusLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: MeowStyle.green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.potentialPoints != null && !verified
                            ? 'Potensi ${item.potentialPoints} poin · mengikuti hasil pemeriksaan.'
                            : 'Status kegiatan dan status poin dicatat terpisah.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: MeowStyle.brown,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (provider.isDemo) ...[
            const SizedBox(height: 14),
            const Text(
              'Pengajuan ini adalah simulasi lokal. Tidak dikirim ke reviewer dan tidak mengubah saldo akun.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: MeowStyle.brown,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 28),
          MeowButton(
            label: 'Kembali ke Beranda',
            icon: Icons.home_outlined,
            onPressed: () => context.go('/home'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => context.go('/activity'),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Lihat riwayat aktivitas'),
          ),
        ],
      ),
    );
  }
}

class _ReportLine extends StatelessWidget {
  const _ReportLine({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: MeowStyle.lavender)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconBubble(icon, size: 30),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: MeowStyle.brown,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}
