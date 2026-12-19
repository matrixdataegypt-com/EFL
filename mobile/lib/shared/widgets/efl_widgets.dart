import 'package:flutter/material.dart';
import '../../core/network/api_config.dart';
import '../../core/theme/efl_colors.dart';

class ClubBadge extends StatelessWidget {
  const ClubBadge({
    super.key,
    required this.code,
    this.colorHex,
    this.logoUrl,
    this.size = 40,
  });

  final String code;
  final String? colorHex;
  final String? logoUrl;
  final double size;

  Color _parseColor() {
    if (colorHex == null || colorHex!.isEmpty) return EflColors.navy;
    final clean = colorHex!.replaceAll('#', '');
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    return EflColors.navy;
  }

  Widget _fallback() {
    final bg = _parseColor();
    final isWhite = bg.computeLuminance() > 0.75;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isWhite ? Colors.white : bg,
        shape: BoxShape.circle,
        border: Border.all(
          color: isWhite ? EflColors.red : Colors.transparent,
          width: isWhite ? 1.8 : 0,
        ),
      ),
      child: Center(
        child: Text(
          code.length > 3 ? code.substring(0, 3) : code,
          style: TextStyle(
            color: isWhite ? EflColors.red : Colors.white,
            fontSize: size * 0.28,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(logoUrl);
    if (resolved == null) return _fallback();
    return ClipOval(
      child: Image.network(
        resolved,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      ),
    );
  }
}

class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    this.photoUrl,
    required this.clubCode,
    this.clubColorHex,
    this.clubLogoUrl,
    this.size = 42,
  });

  final String? photoUrl;
  final String clubCode;
  final String? clubColorHex;
  final String? clubLogoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(photoUrl);
    if (resolved == null) {
      return ClubBadge(
        code: clubCode,
        colorHex: clubColorHex,
        logoUrl: clubLogoUrl,
        size: size,
      );
    }
    return ClipOval(
      child: Image.network(
        resolved,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => ClubBadge(
          code: clubCode,
          colorHex: clubColorHex,
          logoUrl: clubLogoUrl,
          size: size,
        ),
      ),
    );
  }
}

class EflSegmentedTabs extends StatelessWidget {
  const EflSegmentedTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? EflColors.darkSurfaceAlt : EflColors.lightSurfaceAlt,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active
                      ? (isDark ? EflColors.gold : EflColors.navy)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: active
                          ? (isDark ? EflColors.navyDark : Colors.white)
                          : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.72),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class EflStatusView extends StatelessWidget {
  const EflStatusView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: EflColors.gold),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.65),
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: 180,
                child: ElevatedButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FdrBadge extends StatelessWidget {
  const FdrBadge({super.key, required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: EflColors.fdrBg(rating),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'FDR $rating',
        style: TextStyle(
          color: EflColors.fdrColor(rating),
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Official developer attribution footer — always rendered in exact English.
class PoweredByMatrixWidget extends StatelessWidget {
  const PoweredByMatrixWidget({
    super.key,
    this.onDarkBackground = false,
    this.padding = const EdgeInsets.symmetric(vertical: 12),
  });

  final bool onDarkBackground;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = onDarkBackground
        ? Colors.white.withValues(alpha: 0.72)
        : (isDark ? EflColors.darkMuted : EflColors.lightMuted);
    return Padding(
      padding: padding,
      child: Center(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            'Powered by Matrix Data Egypt',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}
