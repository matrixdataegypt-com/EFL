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
    final activeColor = isDark ? EflColors.gold : EflColors.navy;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? EflColors.darkSurfaceAlt : const Color(0xFFE8EDF3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
                decoration: BoxDecoration(
                  color: active ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: active
                      ? [BoxShadow(color: activeColor.withValues(alpha: 0.16), blurRadius: 8, offset: const Offset(0, 2))]
                      : null,
                ),
                child: Center(
                  child: Text(
                    tabs[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? (isDark ? EflColors.navyDark : Colors.white)
                          : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.72),
                    ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Theme.of(context).colorScheme.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: EflColors.gold.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(icon, size: 34, color: EflColors.gold),
                ),
                const SizedBox(height: 16),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
                if (message != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    message!,
                    style: TextStyle(fontSize: 13, height: 1.45, color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: isDark ? 0.72 : 0.66)),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 18),
                  SizedBox(width: 190, child: ElevatedButton(onPressed: onAction, child: Text(actionLabel!))),
                ],
              ],
            ),
          ),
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
