import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/services/native_share_service.dart';
import '../../../core/theme/meow_style.dart';
import '../logic/cat_social_provider.dart';
import 'social_widgets.dart';

enum SharePhotoMode { story, pesan }

class SharePostPage extends StatefulWidget {
  const SharePostPage({super.key, required this.postId});

  final String postId;

  @override
  State<SharePostPage> createState() => _SharePostPageState();
}

class _SharePostPageState extends State<SharePostPage> {
  final GlobalKey _posterBoundaryKey = GlobalKey();
  SharePhotoMode _mode = SharePhotoMode.story;
  bool _isExporting = false;

  Future<void> _exportAndShare(String fallbackText) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final boundary = _posterBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      Uint8List? pngBytes;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        pngBytes = byteData?.buffer.asUint8List();
      }

      var sharedNatively = false;
      if (!kIsWeb && pngBytes != null && pngBytes.isNotEmpty) {
        final tempFile = File(
          '${Directory.systemTemp.path}/meowtopia_share_${widget.postId}.png',
        );
        await tempFile.writeAsBytes(pngBytes, flush: true);
        sharedNatively = await NativeShareService.shareImage(
          filePath: tempFile.path,
          text: fallbackText,
          title: 'Bagikan ke ${_mode == SharePhotoMode.story ? 'Story' : 'Pesan'}',
        );
      }

      if (!sharedNatively) {
        await Clipboard.setData(ClipboardData(text: fallbackText));
      }

      if (!mounted) return;
      context.read<CatSocialProvider>().recordPostShare(widget.postId);

      final targetLabel = _mode == SharePhotoMode.story ? 'Story' : 'Pesan';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sharedNatively
                ? 'Native Share Sheet terbuka untuk dibagikan ke $targetLabel.'
                : 'Teks kartu disalin (${((pngBytes?.length ?? 0) / 1024).round()} KB PNG siap).',
          ),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/social');
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = context.watch<CatSocialProvider>().postById(widget.postId);
    if (post == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF0B0B0E),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B0B0E),
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text(
            'Postingan tidak ditemukan.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    final formattedDate = DateFormat('d MMM yyyy').format(post.createdAt);
    final isStory = _mode == SharePhotoMode.story;
    final shareFallback = '${post.authorName} di Meowtopia: ${post.content}';

    return Scaffold(
      backgroundColor: const Color(0xFF0B0B0E),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Circular Back Button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF22242C),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/social'),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                ],
              ),
            ),

            // Center Poster Preview Canvas
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: RepaintBoundary(
                    key: _posterBoundaryKey,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 340,
                      constraints: BoxConstraints(minHeight: isStory ? 520 : 390),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6581F),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (isStory) const SizedBox(height: 16),
                          // White Inner Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x22000000),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.asset(
                                        'assets/images/figma/meowtopia-logo.png',
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            post.authorName,
                                            style: const TextStyle(
                                              color: MeowStyle.ink,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            formattedDate,
                                            style: const TextStyle(
                                              color: MeowStyle.brown,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  post.content,
                                  style: const TextStyle(
                                    color: MeowStyle.ink,
                                    fontSize: 13,
                                    height: 1.45,
                                  ),
                                ),
                                if (post.catName != null || post.spotText != null) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      if (post.catName != null)
                                        _cardTag(post.catName!),
                                      if (post.spotText != null)
                                        _cardTag(post.spotText!),
                                    ],
                                  ),
                                ],
                                if (post.imageUrl != null ||
                                    post.assetImage != null ||
                                    post.localImagePath != null) ...[
                                  const SizedBox(height: 12),
                                  SocialPhotoBox(
                                    imageUrl: post.imageUrl,
                                    assetImage: post.assetImage,
                                    localImagePath: post.localImagePath,
                                    height: isStory ? 185 : 135,
                                    borderRadius: 16,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Bottom-Right Download Watermark
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Download',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: Image.asset(
                                        'assets/images/figma/meowtopia-logo.png',
                                        width: 18,
                                        height: 18,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Text(
                                      'Meowtopia di',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _storeBadge(
                                      icon: Icons.play_arrow_rounded,
                                      iconColor: const Color(0xFF34D399),
                                      topText: 'GET IT ON',
                                      storeName: 'Google Play',
                                    ),
                                    const SizedBox(width: 6),
                                    _storeBadge(
                                      icon: Icons.apple_rounded,
                                      iconColor: Colors.white,
                                      topText: 'Download on the',
                                      storeName: 'App Store',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Action Bar: Story | Pesan | Bagikan
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  _modeToggleButton(
                    selected: isStory,
                    icon: Icons.stay_current_portrait_rounded,
                    label: 'Story',
                    onTap: () => setState(() => _mode = SharePhotoMode.story),
                  ),
                  const SizedBox(width: 8),
                  _modeToggleButton(
                    selected: !isStory,
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'Pesan',
                    onTap: () => setState(() => _mode = SharePhotoMode.pesan),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD6581F),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: _isExporting ? null : () => _exportAndShare(shareFallback),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      _isExporting ? 'Menyiapkan...' : 'Bagikan',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardTag(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1E6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: MeowStyle.orangeDark,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _storeBadge({
    required IconData icon,
    required Color iconColor,
    required String topText,
    required String storeName,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                topText,
                style: const TextStyle(color: Colors.white70, fontSize: 6),
              ),
              Text(
                storeName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeToggleButton({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? Colors.white : const Color(0xFF22242C),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? MeowStyle.ink : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? MeowStyle.ink : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
