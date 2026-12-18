import 'package:go_router/go_router.dart';

import 'ui/cat_detail_page.dart';

final List<RouteBase> catRoutes = [
  GoRoute(
    path: '/cats/:id',
    builder: (context, state) {
      final id = state.pathParameters['id'] ?? '';
      return CatDetailPage(catId: id);
    },
  ),
];
