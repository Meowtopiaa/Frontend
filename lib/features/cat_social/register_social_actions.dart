import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/hub/cat_action_registry.dart';

void registerSocialCatActions() {
  CatActionRegistry.register(
    CatActionSpec(
      id: 'social.review',
      label: 'Ulasan & AI Overview',
      icon: Icons.auto_awesome_rounded,
      onTap: (context, catId) {
        context.push('/social/catalog/$catId');
      },
    ),
  );
}
