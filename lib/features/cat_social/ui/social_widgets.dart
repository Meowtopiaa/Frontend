import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../data/cat_social_models.dart';

class SocialAvatarBubble extends StatelessWidget {
  const SocialAvatarBubble({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 38,
    this.backgroundColor = MeowStyle.orange,
  });

  final String name;
  final String? avatarUrl;
  final double size;
  final Color backgroundColor;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'MK';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          _initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.34,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class SocialPhotoBox extends StatelessWidget {
  const SocialPhotoBox({
    super.key,
    this.imageUrl,
    this.assetImage,
    this.localImagePath,
    this.height = 190,
    this.width = double.infinity,
    this.borderRadius = 18,
  });

  final String? imageUrl;
  final String? assetImage;
  final String? localImagePath;
  final double height;
  final double width;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    Widget? content;
    if (localImagePath != null && localImagePath!.isNotEmpty) {
      content = kIsWeb
          ? Image.network(
              localImagePath!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _placeholder(),
            )
          : Image.file(
              File(localImagePath!),
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _placeholder(),
            );
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      content = Image.network(
        imageUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    } else if (assetImage != null && assetImage!.isNotEmpty) {
      content = Image.asset(
        assetImage!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    if (content == null) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: content,
    );
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: MeowStyle.peach.withValues(alpha: .45),
        alignment: Alignment.center,
        child: const Icon(Icons.pets_rounded, size: 42, color: MeowStyle.orangeDark),
      );
}

class SocialCommentTile extends StatelessWidget {
  const SocialCommentTile({
    super.key,
    required this.comment,
    required this.onLike,
    required this.onReply,
    this.likeLabel = 'Membantu',
  });

  final SocialCommentModel comment;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final String likeLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SocialAvatarBubble(
                name: comment.authorName,
                avatarUrl: comment.authorAvatarUrl,
                size: 34,
                backgroundColor: MeowStyle.teal,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            comment.authorName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          relativeTime(comment.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: MeowStyle.brown,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      comment.content,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: MeowStyle.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Strict format: [Icon] [Number] [Label]
                    Row(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: onLike,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  comment.isLiked
                                      ? Icons.thumb_up_rounded
                                      : Icons.thumb_up_outlined,
                                  size: 16,
                                  color: comment.isLiked
                                      ? MeowStyle.rose
                                      : MeowStyle.brown,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${comment.likesCount} $likeLabel',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: comment.isLiked
                                        ? MeowStyle.rose
                                        : MeowStyle.brown,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: onReply,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.reply_rounded,
                                  size: 16,
                                  color: MeowStyle.teal,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${comment.replies.length} Balas',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: MeowStyle.teal,
                                  ),
                                ),
                              ],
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
          if (comment.replies.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              margin: const EdgeInsets.only(left: 22),
              padding: const EdgeInsets.only(left: 12),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: MeowStyle.lilac, width: 2),
                ),
              ),
              child: Column(
                children: [
                  for (final reply in comment.replies)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SocialAvatarBubble(
                            name: reply.authorName,
                            size: 24,
                            backgroundColor: MeowStyle.violet,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      reply.authorName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      relativeTime(reply.createdAt),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: MeowStyle.brown,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  reply.content,
                                  style: const TextStyle(fontSize: 12, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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
