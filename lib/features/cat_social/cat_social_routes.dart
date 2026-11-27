import 'package:go_router/go_router.dart';

import 'ui/catalog_cat_detail_page.dart';
import 'ui/create_post_page.dart';
import 'ui/post_detail_page.dart';
import 'ui/share_post_page.dart';
import 'ui/social_hub_page.dart';
import 'ui/social_notifications_page.dart';

final List<RouteBase> catSocialRoutes = [
  GoRoute(
    path: '/social',
    builder: (context, state) => const SocialHubPage(),
    routes: [
      GoRoute(
        path: 'create',
        builder: (context, state) => const CreatePostPage(),
      ),
      GoRoute(
        path: 'posts/:postId',
        builder: (context, state) => PostDetailPage(
          postId: state.pathParameters['postId'] ?? '',
        ),
        routes: [
          GoRoute(
            path: 'share',
            builder: (context, state) => SharePostPage(
              postId: state.pathParameters['postId'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: 'catalog/:catId',
        builder: (context, state) => CatalogCatDetailPage(
          catId: state.pathParameters['catId'] ?? '',
        ),
      ),
      GoRoute(
        path: 'notifications',
        builder: (context, state) => const SocialNotificationsPage(),
      ),
    ],
  ),
];
