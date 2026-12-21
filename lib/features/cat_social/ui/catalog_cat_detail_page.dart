import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/hub/cat_action_registry.dart';
import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../data/cat_social_models.dart';
import '../logic/cat_social_provider.dart';
import 'social_widgets.dart';

class CatalogCatDetailPage extends StatefulWidget {
  const CatalogCatDetailPage({super.key, required this.catId});

  final String catId;

  @override
  State<CatalogCatDetailPage> createState() => _CatalogCatDetailPageState();
}

class _CatalogCatDetailPageState extends State<CatalogCatDetailPage> {
  final _reviewController = TextEditingController();
  String? _replyToCommentId;
  String? _replyToAuthorName;
  String? _selectedTopicLabel;
  bool _isAiExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CatSocialProvider>().fetchCatalogDetail(widget.catId);
      }
    });
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    final text = _reviewController.text.trim();
    if (text.isEmpty) return;

    final provider = context.read<CatSocialProvider>();
    final userName = context.read<AuthProvider>().user?.name ?? 'Budi Mahasiswa';
    final isReply = _replyToCommentId != null;

    final ok = await provider.addCatComment(
      catId: widget.catId,
      content: text,
      parentId: _replyToCommentId,
      authorName: userName,
    );

    if (ok && mounted) {
      _reviewController.clear();
      setState(() {
        _replyToCommentId = null;
        _replyToAuthorName = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isReply
                ? 'Balasan komentar terkirim.'
                : 'Ulasan tersimpan dan AI Overview diperbarui.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatSocialProvider>();
    final cat = provider.catalogCatById(widget.catId);

    if (cat == null) {
      return MeowPage(
        title: 'Katalog Kucing',
        child: Center(
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Profil kucing katalog tidak ditemukan.'),
                const SizedBox(height: 12),
                MeowButton(
                  label: 'Kembali ke Komunitas',
                  onPressed: () => context.go('/social'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final hubActions = CatActionRegistry.all()
        .where((a) => a.id != 'social.review')
        .toList();

    List<SocialCommentModel> displayedComments = cat.comments;
    if (_selectedTopicLabel != null && cat.aiOverview != null) {
      final matchedTopic = cat.aiOverview!.topics.where(
        (t) => t.label == _selectedTopicLabel,
      );
      if (matchedTopic.isNotEmpty) {
        final topic = matchedTopic.first;
        displayedComments = cat.comments.where(topic.matchesComment).toList();
      }
    }

    return MeowPage(
      title: cat.name,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyToAuthorName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Text(
                    'Membalas ulasan $_replyToAuthorName',
                    style: const TextStyle(
                      fontSize: 12,
                      color: MeowStyle.teal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() {
                      _replyToCommentId = null;
                      _replyToAuthorName = null;
                    }),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontSize: 12, color: MeowStyle.danger),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _reviewController,
                  decoration: InputDecoration(
                    hintText: _replyToAuthorName != null
                        ? 'Tulis balasan...'
                        : 'Tulis ulasan tentang ciri atau kebiasaan kucing...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: MeowStyle.orange,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  shape: const StadiumBorder(),
                ),
                onPressed: provider.isSubmitting ? null : _submitReview,
                child: const Text('Kirim'),
              ),
            ],
          ),
        ],
      ),
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 8, bottom: 24),
        children: [
          // 1. Profile Hero Card (Amino Wiki Style)
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SocialPhotoBox(
                      imageUrl: cat.photoUrl,
                      assetImage: cat.assetImage,
                      width: 96,
                      height: 96,
                      borderRadius: 20,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cat.name,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: cat.isLiked
                                      ? const Color(0xFFFFE4E6)
                                      : MeowStyle.background,
                                ),
                                onPressed: () => provider.toggleCatLike(cat.id),
                                icon: Icon(
                                  cat.isLiked
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: cat.isLiked
                                      ? MeowStyle.rose
                                      : MeowStyle.brown,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${cat.likesCount} Favorit · ${cat.comments.length} Review',
                            style: const TextStyle(
                              fontSize: 12,
                              color: MeowStyle.brown,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              MeowPill(
                                cat.healthLabel,
                                color: const Color(0xFFE7F4EE),
                                foreground: MeowStyle.green,
                              ),
                              MeowPill(cat.sterilizedLabel),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: MeowStyle.lilac),
                const SizedBox(height: 12),
                _attrRow('Warna Bulu', cat.furColor),
                _attrRow('Pola Bulu', cat.furPattern),
                _attrRow('Jenis Kelamin', cat.genderLabel),
                _attrRow('Zona Sering Muncul', cat.zoneName),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. MeowCare Banner BETWEEN Profile & AI Overview
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.push(
              '/incidents/create',
              extra: {'cat_id': cat.id, 'cat_name': cat.name},
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFECDD3)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.health_and_safety_outlined,
                    color: Color(0xFF9F1239),
                    size: 22,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Apakah kucing sakit? Lapor di sini.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF9F1239),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Terhubung langsung ke laporan kondisi MeowCare',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFFBE123C),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Color(0xFF9F1239)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. Collapsible AI Overview Card (Default = collapsed so user can expand/minimize)
          if (cat.aiOverview != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF5EE), Color(0xFFF2F3FF)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: MeowStyle.orange.withValues(alpha: .32),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _isAiExpanded = !_isAiExpanded),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const MeowPill(
                              'AI Overview',
                              color: MeowStyle.orange,
                              foreground: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Berdasarkan ${cat.aiOverview!.sourceCommentsCount} ulasan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: MeowStyle.brown,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .85),
                                shape: BoxShape.circle,
                                border: Border.all(color: MeowStyle.peach),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                _isAiExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 20,
                                color: MeowStyle.orangeDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          cat.aiOverview!.summaryText,
                          maxLines: _isAiExpanded ? null : 2,
                          overflow: _isAiExpanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  if (_isAiExpanded) ...[
                    const SizedBox(height: 10),
                    if (cat.aiOverview!.extractedTraits != null)
                      _aiBullet('Ciri Fisik', cat.aiOverview!.extractedTraits!),
                    if (cat.aiOverview!.extractedHabits != null)
                      _aiBullet('Kebiasaan', cat.aiOverview!.extractedHabits!),
                    if (cat.aiOverview!.extractedActiveHours != null)
                      _aiBullet('Jam Aktif', cat.aiOverview!.extractedActiveHours!),
                    if (cat.aiOverview!.topics.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: MeowStyle.peach),
                      const SizedBox(height: 10),
                      const Text(
                        'Topik yang sering disebut (ketuk untuk filter ulasan):',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: MeowStyle.brown,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final topic in cat.aiOverview!.topics)
                            ChoiceChip(
                              label: Text(topic.displayText),
                              selected: _selectedTopicLabel == topic.label,
                              selectedColor: MeowStyle.orange,
                              backgroundColor: Colors.white,
                              showCheckmark: false,
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _selectedTopicLabel == topic.label
                                    ? Colors.white
                                    : MeowStyle.orangeDark,
                              ),
                              onSelected: (_) => setState(() {
                                _selectedTopicLabel =
                                    _selectedTopicLabel == topic.label
                                        ? null
                                        : topic.label;
                              }),
                            ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),

          if (hubActions.isNotEmpty) ...[
            const SizedBox(height: 14),
            const SectionTitle('Aksi SuperApp Terkait', icon: Icons.apps_rounded),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final action in hubActions)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(action.icon, size: 16, color: MeowStyle.orangeDark),
                        label: Text(action.label, style: const TextStyle(fontSize: 12)),
                        onPressed: () => action.onTap(context, cat.id),
                      ),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SectionTitle(
                  'Ulasan (${displayedComments.length})',
                  icon: Icons.rate_review_outlined,
                ),
              ),
              if (_selectedTopicLabel != null)
                TextButton(
                  onPressed: () => setState(() => _selectedTopicLabel = null),
                  child: Text('Reset "$_selectedTopicLabel"'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (displayedComments.isEmpty)
            const GlassCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Belum ada ulasan yang cocok.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: MeowStyle.brown),
                  ),
                ),
              ),
            )
          else
            for (final comment in displayedComments) ...[
              SocialCommentTile(
                comment: comment,
                onLike: () => provider.toggleCatCommentLike(cat.id, comment.id),
                onReply: () => setState(() {
                  _replyToCommentId = comment.id;
                  _replyToAuthorName = comment.authorName;
                }),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _attrRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
              width: 130,
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: MeowStyle.brown),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  Widget _aiBullet(String title, String content) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: MeowStyle.brown,
              height: 1.4,
            ),
            children: [
              TextSpan(
                text: '$title: ',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: MeowStyle.ink,
                ),
              ),
              TextSpan(text: content),
            ],
          ),
        ),
      );
}
