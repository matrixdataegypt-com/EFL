import 'package:flutter/material.dart';
import '../../core/theme/efl_colors.dart';

class PitchPlayerNode {
  final String id;
  final String name;
  final String clubCode;
  final String clubColorHex;
  final String position;
  final int shirtNumber;
  final double price;
  final int points;
  final bool isCaptain;
  final bool isViceCaptain;

  const PitchPlayerNode({
    required this.id,
    required this.name,
    required this.clubCode,
    required this.clubColorHex,
    required this.position,
    required this.shirtNumber,
    required this.price,
    required this.points,
    this.isCaptain = false,
    this.isViceCaptain = false,
  });
}

class FootballPitch extends StatelessWidget {
  const FootballPitch({
    super.key,
    required this.players,
    required this.onPlayerTap,
  });

  final List<PitchPlayerNode> players;
  final ValueChanged<PitchPlayerNode> onPlayerTap;

  @override
  Widget build(BuildContext context) {
    final gks = players.where((p) => p.position == 'GK').toList();
    final defs = players.where((p) => p.position == 'DEF').toList();
    final mids = players.where((p) => p.position == 'MID').toList();
    final fwds = players.where((p) => p.position == 'FWD').toList();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [EflColors.pitchGreen, EflColors.pitchGreenDark],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border.all(color: EflColors.green, width: 1.5),
      ),
      child: CustomPaint(
        painter: _PitchLinesPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          child: Column(
            children: [
              _buildRow(gks),
              const SizedBox(height: 18),
              _buildRow(defs),
              const SizedBox(height: 18),
              _buildRow(mids),
              const SizedBox(height: 18),
              _buildRow(fwds),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<PitchPlayerNode> row) {
    if (row.isEmpty) return const SizedBox(height: 60);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: row.map((p) => _PlayerMarker(node: p, onTap: () => onPlayerTap(p))).toList(),
    );
  }
}

class _PlayerMarker extends StatelessWidget {
  const _PlayerMarker({required this.node, required this.onTap});
  final PitchPlayerNode node;
  final VoidCallback onTap;

  Color _parseColor(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) return Color(int.parse('FF$clean', radix: 16));
    return EflColors.red;
  }

  @override
  Widget build(BuildContext context) {
    final bg = _parseColor(node.clubColorHex);
    final isWhite = bg.computeLuminance() > 0.75;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isWhite ? EflColors.red : Colors.white,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '#${node.shirtNumber}',
                        style: TextStyle(
                          color: isWhite ? EflColors.red : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          height: 1.0,
                        ),
                      ),
                      Text(
                        node.clubCode,
                        style: TextStyle(
                          color: (isWhite ? EflColors.red : Colors.white).withValues(alpha: 0.9),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (node.isCaptain || node.isViceCaptain)
                  Positioned(
                    right: -4,
                    top: -2,
                    child: Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        color: node.isCaptain ? EflColors.gold : EflColors.navy,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Center(
                        child: Text(
                          node.isCaptain ? 'C' : 'V',
                          style: TextStyle(
                            color: node.isCaptain ? EflColors.navyDark : Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: EflColors.navyDark,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                children: [
                  Text(
                    node.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'EGP ${node.price.toStringAsFixed(1)}M · ${node.points}p',
                    style: const TextStyle(
                      color: EflColors.gold,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PitchLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = EflColors.pitchLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final rect = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    canvas.drawRect(rect, paint);

    // Halfway line
    final midY = size.height / 2;
    canvas.drawLine(Offset(8, midY), Offset(size.width - 8, midY), paint);
    canvas.drawCircle(Offset(size.width / 2, midY), 38, paint);

    // Penalty boxes
    final boxW = size.width * 0.48;
    const boxH = 54.0;
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, 8, boxW, boxH),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxW) / 2, size.height - 8 - boxH, boxW, boxH),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
