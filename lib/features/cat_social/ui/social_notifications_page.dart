import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../logic/cat_social_provider.dart';
import 'social_widgets.dart';

class SocialNotificationsPage extends StatelessWidget {
  const SocialNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatSocialProvider>();
    final items = provider.notifications;

    return MeowPage(
      title: 'Notifikasi Komunitas',
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 8, bottom: 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Interaksi like, komentar, dan balasan terbaru.',
                  style: TextStyle(fontSize: 12, color: MeowStyle.brown),
                ),
              ),
              if (provider.unreadNotificationsCount > 0)
                TextButton(
                  onPressed: () => provider.markAllNotificationsRead(),
                  child: const Text('Tandai semua dibaca'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const GlassCard(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    'Belum ada notifikasi interaksi.',
                    style: TextStyle(color: MeowStyle.brown),
                  ),
                ),
              ),
            )
          else
            for (final item in items) ...[
              GlassCard(
                color: item.isRead ? null : const Color(0xFFFFF5EE),
                onTap: () {
                  provider.markNotificationRead(item.id);
                  if (item.targetType == 'cat') {
                    context.push('/social/catalog/${item.targetId}');
                  } else {
                    context.push('/social/posts/${item.targetId}');
                  }
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SocialAvatarBubble(
                      name: item.actorName,
                      size: 38,
                      backgroundColor: item.interactionType == 'like'
                          ? MeowStyle.rose
                          : MeowStyle.teal,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                color: MeowStyle.ink,
                                height: 1.4,
                              ),
                              children: [
                                TextSpan(
                                  text: '${item.actorName} ',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                TextSpan(text: item.message),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            relativeTime(item.createdAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: MeowStyle.brown,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!item.isRead)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 4, left: 6),
                        decoration: const BoxDecoration(
                          color: MeowStyle.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}
