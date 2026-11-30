import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../logic/cat_social_provider.dart';
import 'social_widgets.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({super.key, required this.postId});

  final String postId;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final _commentController = TextEditingController();
  String? _replyToCommentId;
  String? _replyToAuthorName;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final provider = context.read<CatSocialProvider>();
    final userName = context.read<AuthProvider>().user?.name ?? 'Budi Mahasiswa';
    final ok = await provider.addPostComment(
      postId: widget.postId,
      content: text,
      parentId: _replyToCommentId,
      authorName: userName,
    );

    if (ok && mounted) {
      _commentController.clear();
      setState(() {
        _replyToCommentId = null;
        _replyToAuthorName = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatSocialProvider>();
    final post = provider.postById(widget.postId);

    if (post == null) {
      return MeowPage(
        title: 'Detail Postingan',
        child: Center(
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Postingan tidak ditemukan.'),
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

    return MeowPage(
      title: 'Detail Postingan',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyToAuthorName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Text(
                    'Membalas $_replyToAuthorName',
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
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: _replyToAuthorName != null
                        ? 'Tulis balasan komentar...'
                        : 'Tulis komentar di postingan ini...',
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
                onPressed: _sendComment,
                child: const Text('Kirim'),
              ),
            ],
          ),
        ],
      ),
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 8, bottom: 24),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SocialAvatarBubble(name: post.authorName),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.authorName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${post.authorHandle} · ${relativeTime(post.createdAt)}',
                            style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(post.content, style: const TextStyle(fontSize: 14, height: 1.5)),
                const SizedBox(height: 10),
                if (post.catId != null && post.catName != null)
                  InkWell(
                    onTap: () => context.push('/social/catalog/${post.catId}'),
                    child: MeowPill(
                      'Lihat Katalog ${post.catName} →',
                      color: const Color(0xFFE5F8F5),
                      foreground: MeowStyle.green,
                    ),
                  ),
                if (post.imageUrl != null ||
                    post.assetImage != null ||
                    post.localImagePath != null) ...[
                  const SizedBox(height: 12),
                  SocialPhotoBox(
                    imageUrl: post.imageUrl,
                    assetImage: post.assetImage,
                    localImagePath: post.localImagePath,
                    height: 220,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => provider.togglePostLike(post.id),
                      icon: Icon(
                        post.isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: post.isLiked ? MeowStyle.rose : MeowStyle.brown,
                      ),
                      label: Text('${post.likesCount} Likes'),
                    ),
                    TextButton.icon(
                      onPressed: () => context.push('/social/posts/${post.id}/share'),
                      icon: const Icon(Icons.share_outlined),
                      label: Text('${post.sharesCount} Shares'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle('Komentar (${post.comments.length})', icon: Icons.forum_outlined),
          const SizedBox(height: 10),
          if (post.comments.isEmpty)
            const GlassCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Belum ada komentar. Jadilah yang pertama berkomentar.',
                    style: TextStyle(color: MeowStyle.brown),
                  ),
                ),
              ),
            )
          else
            for (final comment in post.comments) ...[
              SocialCommentTile(
                comment: comment,
                likeLabel: 'Membantu',
                onLike: () => provider.togglePostCommentLike(post.id, comment.id),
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
}
