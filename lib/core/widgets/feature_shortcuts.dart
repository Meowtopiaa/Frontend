import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigation/app_feature.dart';
import '../theme/meow_style.dart';

/// Compact app-wide shortcuts. The raised artwork is drawn locally in Flutter.
class FeatureShortcuts extends StatelessWidget {
  const FeatureShortcuts({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = (constraints.maxWidth / 5 - 12).clamp(44.0, 62.0);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final feature in AppFeature.values)
            Expanded(
              child: Semantics(
                button: true,
                label: feature.label,
                child: InkWell(
                  key: ValueKey('feature-${feature.name}'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.go(feature.route),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 2,
                    ),
                    child: Column(
                      children: [
                        FeatureArtwork(feature: feature, size: size),
                        const SizedBox(height: 10),
                        Text(
                          feature.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class FeatureArtwork extends StatelessWidget {
  const FeatureArtwork({super.key, required AppFeature feature, this.size = 58})
    : _feature = feature,
      _icon = null,
      _color = null;

  const FeatureArtwork.custom({
    super.key,
    required IconData icon,
    required Color color,
    this.size = 58,
  }) : _feature = null,
       _icon = icon,
       _color = color;

  final AppFeature? _feature;
  final IconData? _icon;
  final Color? _color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = _feature?.icon ?? _icon!;
    final color = _feature?.color ?? _color!;
    final dark = Color.lerp(color, MeowStyle.ink, .22)!;
    final light = Color.lerp(color, Colors.white, .38)!;
    final symbolSize = size * .57;
    final scale = (size / 58).clamp(0.45, 1.2);
    final edgeInset = 4 * scale;
    final glossInset = 7 * scale;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: edgeInset,
            right: edgeInset,
            bottom: -2 * scale,
            height: size * .38,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dark.withValues(alpha: .25),
                borderRadius: BorderRadius.circular(size * .3),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: .22),
                    blurRadius: 12 * scale,
                    offset: Offset(0, 5 * scale),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * .31),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [light, color, dark],
                  stops: const [0, .6, 1],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: .6),
                  width: 1.2,
                ),
              ),
            ),
          ),
          Positioned(
            top: 3 * scale,
            left: glossInset,
            right: glossInset,
            height: size * .34,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size * .25),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: .25),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Transform.rotate(
              angle: -.10,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final offset in [
                    const Offset(3, 4),
                    const Offset(2, 3),
                    const Offset(1, 2),
                  ])
                    Transform.translate(
                      offset: offset * scale,
                      child: Icon(
                        icon,
                        size: symbolSize,
                        color: dark.withValues(alpha: .5),
                      ),
                    ),
                  Icon(
                    icon,
                    size: symbolSize,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: dark.withValues(alpha: .25),
                        blurRadius: 6 * scale,
                        offset: Offset(0, 2 * scale),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
