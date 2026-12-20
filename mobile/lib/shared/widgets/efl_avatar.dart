import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_config.dart';
import '../../core/theme/efl_colors.dart';

/// Unified reusable avatar across Profile, Arena, Matchmaking, and Leaderboards.
class EFLAvatar extends StatelessWidget {
  const EFLAvatar({
    super.key,
    this.avatarUrl,
    required this.name,
    this.size = 44,
    this.borderStyle = 'gold',
    this.showBorder = true,
  });

  final String? avatarUrl;
  final String name;
  final double size;
  final String borderStyle;
  final bool showBorder;

  Color _borderColor() {
    switch (borderStyle) {
      case 'red':
        return EflColors.red;
      case 'emerald':
        return EflColors.green;
      case 'navy':
        return EflColors.navy;
      case 'gold':
      default:
        return EflColors.gold;
    }
  }

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2);
    final res = parts.map((e) => e[0].toUpperCase()).join();
    return res.isEmpty ? 'EF' : res;
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(avatarUrl);
    final borderColor = _borderColor();
    final borderWidth = showBorder ? (size >= 80 ? 3.0 : 1.8) : 0.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: showBorder ? Border.all(color: borderColor, width: borderWidth) : null,
        color: EflColors.navy,
      ),
      child: ClipOval(
        child: resolved != null
            ? CachedNetworkImage(
                imageUrl: resolved,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (_, __) => _fallback(),
                errorWidget: (_, __, ___) => _fallback(),
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => Container(
        color: EflColors.red,
        alignment: Alignment.center,
        child: Text(
          _initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}
