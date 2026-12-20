import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../cat_dex/data/models/cat_model.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_dimensions.dart';
import '../../logic/cat_hunter_provider.dart';
import '../../qr_scan/views/qr_scan_screen.dart';
import '../../widgets/app_header_bar.dart';
import '../../widgets/primary_button.dart';
import '../models/territory_model.dart';

class TerritoryDetailScreen extends StatelessWidget {
  final TerritoryModel territory;

  const TerritoryDetailScreen({
    super.key,
    required this.territory,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatHunterProvider>();
    final latestTerritory = provider.territories.firstWhere(
      (t) => t.id == territory.id || (territory.code.isNotEmpty && t.code == territory.code),
      orElse: () => territory,
    );

    final residentCats = latestTerritory.residentCatIds
        .map(provider.findCatByIdOrNull)
        .whereType<CatModel>()
        .toList();

    if (residentCats.isEmpty) {
      residentCats.addAll(
        provider.allCats.where(
          (c) =>
              c.zone == latestTerritory.name ||
              (latestTerritory.code.isNotEmpty && c.zoneCode == latestTerritory.code),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg(context),
      appBar: AppHeaderBar(
        title: latestTerritory.name,
        subtitle: 'Zona Kampus Tel-U',
        statusText: '${residentCats.length} Kucing',
        showBackButton: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.marginHorizontal,
            vertical: AppDimensions.spaceMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Zone Banner Card
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                  boxShadow: AppDimensions.cardShadow,
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        latestTerritory.imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: AppColors.primaryPeach,
                          child: const Icon(Icons.location_city_rounded,
                              size: 48, color: AppColors.primary),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.8),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Text(
                          latestTerritory.landmark,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppDimensions.spaceMd),

              // Description Card
              Container(
                padding: const EdgeInsets.all(AppDimensions.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.cardBg(context),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
                  border: Border.all(color: AppColors.borderOf(context)),
                  boxShadow: AppDimensions.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tentang Teritorial Ini',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      latestTerritory.description,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondaryOf(context),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppDimensions.spaceLg),

              // Resident Cats Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Kucing Penghuni Wilayah (${residentCats.length})',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimaryOf(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Sering Terpantau',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryOf(context),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppDimensions.spaceSm),

              if (residentCats.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg(context),
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusCard),
                    border: Border.all(color: AppColors.borderOf(context)),
                  ),
                  child: Text(
                    'Belum ada kucing terdata di zona ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondaryOf(context),
                    ),
                  ),
                )
              else
                ...residentCats
                    .map((cat) => _buildResidentCatTile(context, cat)),

              const SizedBox(height: AppDimensions.spaceLg),

              // Shortcut CTA: Pindai QR di Zona Ini
              PrimaryButton(
                label: 'Pindai QR di Zona ${latestTerritory.name}',
                icon: Icons.qr_code_scanner_rounded,
                onPressed: () {
                  final initialTarget =
                      residentCats.isNotEmpty ? residentCats.first.id : null;
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => QrScanScreen(initialCatId: initialTarget),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppDimensions.spaceMd),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResidentCatTile(BuildContext context, CatModel cat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBg(context),
        borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
        border: Border.all(color: AppColors.borderOf(context)),
        boxShadow: AppDimensions.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.catAvatarBgOf(context),
              border: Border.all(
                  color: AppColors.primaryOf(context), width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              cat.avatarAsset,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        cat.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimaryOf(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (cat.isCollected)
                      const Icon(Icons.check_circle_rounded,
                          size: 14, color: AppColors.sweetSpotGreen)
                    else
                      Icon(Icons.help_outline_rounded,
                          size: 14, color: AppColors.textTertiaryOf(context)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  cat.locationDetail,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondaryOf(context),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  cat.personality,
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: AppColors.peachTextOf(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            color: AppColors.textSecondaryOf(context),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => QrScanScreen(initialCatId: cat.id),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
