/// Centralized EFL 9-Rank System & Existing Artwork Mapping
/// Reuses the 9 official artwork files from `assets/ranked/` (copied from `E:\EFL\ranked`).
class EflRankTier {
  final int level;
  final String name;
  final String nameAr;
  final int minXp;
  final String assetPath;

  const EflRankTier({
    required this.level,
    required this.name,
    required this.nameAr,
    required this.minXp,
    required this.assetPath,
  });
}

class EflRanks {
  EflRanks._();

  static const List<String> sublevels = ['I', 'II', 'III', 'IV', 'V'];

  static const List<EflRankTier> tiers = [
    EflRankTier(
      level: 1,
      name: 'Rookie',
      nameAr: 'مبتدئ',
      minXp: 0,
      assetPath: 'assets/ranked/Metallic Green Rookie Soccer Shield.png',
    ),
    EflRankTier(
      level: 2,
      name: 'Contender',
      nameAr: 'منافس',
      minXp: 250,
      assetPath: 'assets/ranked/Neon Blue Contender Soccer Crest.png',
    ),
    EflRankTier(
      level: 3,
      name: 'Rising Star',
      nameAr: 'نجم صاعد',
      minXp: 700,
      assetPath: 'assets/ranked/Glossy Purple Rising Star Badge.png',
    ),
    EflRankTier(
      level: 4,
      name: 'Playmaker',
      nameAr: 'صانع ألعاب',
      minXp: 1500,
      assetPath: 'assets/ranked/PLAYMAKER Tactical Esports Badge.png',
    ),
    EflRankTier(
      level: 5,
      name: 'Tactician',
      nameAr: 'تكتيكي',
      minXp: 2800,
      assetPath: 'assets/ranked/Tactician Knight Esports Emblem.png',
    ),
    EflRankTier(
      level: 6,
      name: 'Elite',
      nameAr: 'نخبة',
      minXp: 4500,
      assetPath: 'assets/ranked/Elite Golden Shield Badge.png',
    ),
    EflRankTier(
      level: 7,
      name: 'Master',
      nameAr: 'خبير',
      minXp: 7000,
      assetPath: 'assets/ranked/Master Crown Shield Emblem.png',
    ),
    EflRankTier(
      level: 8,
      name: 'Legend',
      nameAr: 'أسطورة',
      minXp: 10500,
      assetPath: 'assets/ranked/EFL Legend Golden Lion Crest.png',
    ),
    EflRankTier(
      level: 9,
      name: 'EFL Unreal',
      nameAr: 'أسطورة EFL',
      minXp: 15000,
      assetPath: 'assets/ranked/EFL Unreal Golden Crest.png',
    ),
  ];

  static EflRankTier byLevel(int level) {
    final clamped = level.clamp(1, tiers.length);
    return tiers[clamped - 1];
  }

  static EflRankTier byXp(int lifetimeXp) {
    final xp = lifetimeXp < 0 ? 0 : lifetimeXp;
    EflRankTier current = tiers.first;
    for (final tier in tiers) {
      if (xp >= tier.minXp) {
        current = tier;
      } else {
        break;
      }
    }
    return current;
  }

  static String sublevelForXp(int lifetimeXp) {
    final current = byXp(lifetimeXp);
    final idx = tiers.indexOf(current);
    if (idx == tiers.length - 1) return 'V';
    final next = tiers[idx + 1];
    final span = (next.minXp - current.minXp).clamp(1, 1 << 30);
    final pct = ((lifetimeXp - current.minXp) / span).clamp(0.0, 0.9999);
    return sublevels[(pct * 5).floor().clamp(0, 4)];
  }
}
