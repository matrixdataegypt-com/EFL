import 'package:flutter/material.dart';
import '../../core/constants/efl_ranks.dart';
import '../../core/theme/efl_colors.dart';

/// Displays EXACTLY ONE current EFL Rank badge using the official artwork in `assets/ranked/`.
class EFLRankBadge extends StatelessWidget {
  const EFLRankBadge({
    super.key,
    required this.level,
    this.size = 44,
    this.showLabel = false,
    this.sublevel,
    this.isArabic = false,
  });

  final int level;
  final double size;
  final bool showLabel;
  final String? sublevel;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final tier = EflRanks.byLevel(level);
    final label = isArabic ? tier.nameAr : tier.name;

    final image = Image.asset(
      tier.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: EflColors.navy,
          shape: BoxShape.circle,
          border: Border.all(color: EflColors.gold, width: 1.6),
        ),
        alignment: Alignment.center,
        child: Text(
          'L${tier.level}',
          style: TextStyle(
            color: EflColors.gold,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.34,
          ),
        ),
      ),
    );

    if (!showLabel) return image;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        image,
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            sublevel != null && sublevel!.isNotEmpty ? '$label $sublevel' : label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: EflColors.gold,
            ),
          ),
        ),
      ],
    );
  }
}
