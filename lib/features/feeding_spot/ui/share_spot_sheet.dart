import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/native_share_service.dart';
import '../data/feeding_spot_model.dart';

String buildSpotShareUrl(
  FeedingSpotModel spot, {
  required bool isDemo,
  String? apiBaseUrl,
}) {
  if (!isDemo) {
    final rawBase = (apiBaseUrl ?? AppConstants.apiBaseUrl).trim();
    final originBase = rawBase.replaceFirst(RegExp(r'/api/v1/?$'), '');
    final uri = Uri.tryParse(originBase);
    final host = uri?.host.toLowerCase() ?? '';
    final isLocalOnly =
        host.isEmpty ||
        host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        host == '0.0.0.0';
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        !isLocalOnly &&
        spot.code.trim().isNotEmpty) {
      return '${uri.origin}/spots/${Uri.encodeComponent(spot.code.trim())}';
    }
  }
  return 'https://maps.google.com/?q=${spot.latitude},${spot.longitude}';
}

String buildSpotShareMessage(
  FeedingSpotModel spot, {
  required bool isDemo,
  String? apiBaseUrl,
}) {
  final url = buildSpotShareUrl(
    spot,
    isDemo: isDemo,
    apiBaseUrl: apiBaseUrl,
  );

  final headline = !spot.isActive
      ? '${spot.name} sedang tutup sementara.'
      : spot.isFresh
      ? '${spot.name} baru saja diisi pakan.'
      : spot.isMediumActivity
      ? 'Pakan di ${spot.name} mungkin mulai menipis.'
      : '${spot.name} butuh diisi pakan nih!';

  final lines = <String>[
    headline,
    'Lokasi: ${spot.locationName}',
  ];

  final catNames = spot.cats
      .map((c) => c.name.trim())
      .where((n) => n.isNotEmpty)
      .take(3)
      .toList();
  if (catNames.length == 1) {
    lines.add('Ada ${catNames.first} yang sering mampir di sini.');
  } else if (catNames.length > 1) {
    final last = catNames.removeLast();
    lines.add('Ada ${catNames.join(', ')} dan $last di sekitar sini.');
  }

  if (spot.code.trim().isNotEmpty) {
    lines.add('Kode spot: ${spot.code}');
  }
  lines.add('Lihat kondisi terbaru & arah lokasi: $url');
  return lines.join('\n');
}

String _formatRelativeLastFed(DateTime? lastFedAt) {
  if (lastFedAt == null) return 'Belum ada catatan';
  final diff = DateTime.now().difference(lastFedAt);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}

Future<void> showShareSpotSheet(
  BuildContext context, {
  required FeedingSpotModel spot,
  required bool isDemo,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => ShareSpotSheet(
      spot: spot,
      isDemo: isDemo,
      messenger: messenger,
    ),
  );
}

class ShareSpotSheet extends StatefulWidget {
  const ShareSpotSheet({
    super.key,
    required this.spot,
    required this.isDemo,
    this.messenger,
  });

  final FeedingSpotModel spot;
  final bool isDemo;
  final ScaffoldMessengerState? messenger;

  @override
  State<ShareSpotSheet> createState() => _ShareSpotSheetState();
}

class _ShareSpotSheetState extends State<ShareSpotSheet> {
  final GlobalKey _posterKey = GlobalKey();
  String? _busyAction;

  void _showFeedback(String message) {
    final messenger = widget.messenger ?? ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<Uint8List?> _capturePosterPng() async {
    try {
      final boundary =
          _posterKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _shareToTarget({
    required String actionKey,
    required String? target,
    required String targetLabel,
  }) async {
    if (_busyAction != null) return;
    setState(() => _busyAction = actionKey);

    try {
      final message = buildSpotShareMessage(
        widget.spot,
        isDemo: widget.isDemo,
      );
      final title = 'Bagikan ${widget.spot.name}';
      var sharedNatively = false;

      if (!kIsWeb) {
        final pngBytes = await _capturePosterPng();
        if (pngBytes != null && pngBytes.isNotEmpty) {
          final safeCode = widget.spot.code.replaceAll(
            RegExp(r'[^A-Za-z0-9_-]'),
            '_',
          );
          final tempFile = File(
            '${Directory.systemTemp.path}/meowtopia_spot_$safeCode.png',
          );
          await tempFile.writeAsBytes(pngBytes, flush: true);
          sharedNatively = await NativeShareService.shareImage(
            filePath: tempFile.path,
            text: message,
            title: title,
            target: target,
          );
        } else {
          sharedNatively = await NativeShareService.shareText(
            text: message,
            title: title,
            target: target,
          );
        }
      }

      if (!sharedNatively) {
        await Clipboard.setData(ClipboardData(text: message));
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      _showFeedback(
        sharedNatively
            ? 'Kartu spot siap dibagikan lewat $targetLabel.'
            : 'Pesan dan tautan spot disalin, siap ditempel di $targetLabel.',
      );
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _copyLink() async {
    if (_busyAction != null) return;
    setState(() => _busyAction = 'copy');
    try {
      final message = buildSpotShareMessage(
        widget.spot,
        isDemo: widget.isDemo,
      );
      await Clipboard.setData(ClipboardData(text: message));
      if (!mounted) return;
      Navigator.of(context).pop();
      _showFeedback('Tautan dan info spot disalin.');
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFAF6F0),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6C9BA),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bagikan Spot',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF231914),
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ajak teman kampus cek atau isi pakan di titik ini',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF5C4B40),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF231914),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              RepaintBoundary(
                key: _posterKey,
                child: _SpotSharePosterCard(
                  spot: widget.spot,
                  isDemo: widget.isDemo,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _ShareTargetButton(
                      label: 'WhatsApp',
                      icon: Icons.chat_rounded,
                      background: const Color(0xFF1D8A4E),
                      foreground: Colors.white,
                      busy: _busyAction == 'whatsapp',
                      onTap: () => _shareToTarget(
                        actionKey: 'whatsapp',
                        target: 'whatsapp',
                        targetLabel: 'WhatsApp',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareTargetButton(
                      label: 'IG Story',
                      icon: Icons.amp_stories_rounded,
                      background: const Color(0xFFC93867),
                      foreground: Colors.white,
                      busy: _busyAction == 'ig_story',
                      onTap: () => _shareToTarget(
                        actionKey: 'ig_story',
                        target: 'instagram_story',
                        targetLabel: 'Instagram Story',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareTargetButton(
                      label: 'Instagram',
                      icon: Icons.camera_alt_rounded,
                      background: const Color(0xFF8E2D6B),
                      foreground: Colors.white,
                      busy: _busyAction == 'instagram',
                      onTap: () => _shareToTarget(
                        actionKey: 'instagram',
                        target: 'instagram',
                        targetLabel: 'Instagram',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareTargetButton(
                      label: 'Lainnya',
                      icon: Icons.ios_share_rounded,
                      background: const Color(0xFF2B211C),
                      foreground: Colors.white,
                      busy: _busyAction == 'other',
                      onTap: () => _shareToTarget(
                        actionKey: 'other',
                        target: null,
                        targetLabel: 'aplikasi pilihanmu',
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ShareTargetButton(
                      label: 'Salin Link',
                      icon: Icons.link_rounded,
                      background: const Color(0xFFEFE5D8),
                      foreground: const Color(0xFF231914),
                      busy: _busyAction == 'copy',
                      onTap: _copyLink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotSharePosterCard extends StatelessWidget {
  const _SpotSharePosterCard({
    required this.spot,
    required this.isDemo,
  });

  final FeedingSpotModel spot;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    final (Color dotColor, Color textColor, String statusLabel) =
        !spot.isActive
        ? (
            const Color(0xFF75685F),
            const Color(0xFF4A3F38),
            'Tutup sementara',
          )
        : spot.isFresh
        ? (
            const Color(0xFF1F8248),
            const Color(0xFF165E34),
            'Baru diisi',
          )
        : spot.isMediumActivity
        ? (
            const Color(0xFFD47E08),
            const Color(0xFF8A4D04),
            'Mungkin sedikit',
          )
        : (
            const Color(0xFFD63A34),
            const Color(0xFF9E1F1B),
            'Makanan kosong',
          );

    final catNames = spot.cats
        .map((c) => c.name.trim())
        .where((n) => n.isNotEmpty)
        .take(3)
        .toList();

    final firstCatPhoto = spot.cats
        .map((c) => c.photoUrl?.trim() ?? '')
        .firstWhere((u) => u.isNotEmpty, orElse: () => '');

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E8DA),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5D9CA)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 152,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildHeroMedia(firstCatPhoto),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xF5FFFFFF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xBF231914),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Telkom University',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spot.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF231914),
                      letterSpacing: -0.3,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: Color(0xFFC04914),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          spot.locationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5C4B40),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Terakhir diisi: ${_formatRelativeLastFed(spot.lastFedAt)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF5C4B40),
                        ),
                      ),
                      if (catNames.isNotEmpty)
                        Text(
                          'Kucing: ${catNames.join(', ')}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF3E2F26),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: Color(0xFFECE2D6)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.asset(
                          'assets/images/figma/meowtopia-logo.png',
                          width: 26,
                          height: 26,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 26,
                            height: 26,
                            color: const Color(0xFFF3E8DA),
                            child: const Icon(
                              Icons.pets_rounded,
                              size: 15,
                              color: Color(0xFFC04914),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Meowtopia',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF231914),
                              ),
                            ),
                            Text(
                              'Bantu cek atau isi pakan',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: Color(0xFF5C4B40),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (spot.code.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4ECE2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFE2D4C3),
                            ),
                          ),
                          child: Text(
                            spot.code,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF231914),
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroMedia(String firstCatPhoto) {
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6E7D6), Color(0xFFECD7BF)],
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.pets_rounded,
        size: 46,
        color: Color(0xFFA97D5A),
      ),
    );

    if (isDemo) {
      return Image.asset(
        spot.imageAsset,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    final photoUrl = (spot.imageUrl != null && spot.imageUrl!.trim().isNotEmpty)
        ? spot.imageUrl!.trim()
        : firstCatPhoto;

    if (photoUrl.isEmpty) return fallback;

    return Image.network(
      photoUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

class _ShareTargetButton extends StatelessWidget {
  const _ShareTargetButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: busy
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: foreground,
                      ),
                    )
                  : Icon(icon, size: 22, color: foreground),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF231914),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
