import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/cat_social/register_social_actions.dart';
import '../../features/feeding_spot/feeding_spot_actions.dart';
import 'cat_action_registry.dart';

void registerDefaultCatActions() {
  // 1. Aksi Main Game (Meowtopia Game): membuka modul game dari profil kucing
  //    hasil pindai QR. Rute modul game ada di /hunter (lihat cat_hunter_routes).
  CatActionRegistry.register(
    CatActionSpec(
      id: 'game.encounter',
      label: 'Main Game',
      icon: Icons.sports_esports_rounded,
      onTap: (context, catId) {
        context.push('/hunter');
      },
    ),
  );

  // 2. Adoption Action (Cat Adoption)
  CatActionRegistry.register(
    CatActionSpec(
      id: 'adoption.apply',
      label: 'Ajukan Adopsi',
      icon: Icons.favorite,
      onTap: (context, catId) {
        context.push('/cat-adoption/apply', extra: {'cat_id': catId});
      },
    ),
  );

  // 3. Emergency Incident Action (Incident Report)
  CatActionRegistry.register(
    CatActionSpec(
      id: 'incident.report',
      label: 'Laporkan Kondisi/Insiden',
      icon: Icons.warning_amber_rounded,
      onTap: (context, catId) {
        context.push('/incident-report/create', extra: {'cat_id': catId});
      },
    ),
  );

  // 4. Feeding Spot Action (Adopt Feeding Spot)
  registerFeedingSpotActions();

    // 5. Social & AI Overview Action (Rekans-Caps)
  registerSocialCatActions();
}

