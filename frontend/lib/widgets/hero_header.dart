import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'tunisian_motifs.dart';

/// Bandeau bleu en haut de chaque écran : coins du bas arrondis, clous de
/// porte tunisienne en fond, un titre, un sous-titre et une illustration.
class HeroHeader extends StatelessWidget {
  /// Petit mot tunisien au-dessus du titre (facultatif).
  final String? greeting;
  final String? title;
  final String? subtitle;
  final Widget? illustration;
  final Widget? leading;
  final Widget? trailing;
  final Widget? bottom;
  final Widget? content;
  final bool showBack;

  const HeroHeader({
    super.key,
    this.greeting,
    this.title,
    this.subtitle,
    this.illustration,
    this.leading,
    this.trailing,
    this.bottom,
    this.content,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = showBack && Navigator.of(context).canPop();
    final hasTopBar = canPop || leading != null || trailing != null;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: Container(
        color: AppColors.primary,
        child: Stack(
          children: [
            const Positioned.fill(child: StudsBackground()),
            SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hasTopBar)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                if (canPop)
                                  HeroRoundButton(
                                    icon: Icons.arrow_back,
                                    tooltip: 'Retour',
                                    onPressed: () =>
                                        Navigator.of(context).maybePop(),
                                  ),
                                if (leading != null)
                                  Expanded(child: leading!)
                                else
                                  const Spacer(),
                                ?trailing,
                              ],
                            ),
                          ),
                        if (greeting != null) ...[
                          Text(
                            greeting!,
                            style: const TextStyle(
                              fontSize: 20,
                              color: AppColors.heroSubtitle,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (content != null) content! else _buildTitleRow(),
                        if (bottom != null) ...[
                          const SizedBox(height: 20),
                          bottom!,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleRow() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(
                  title!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.heroSubtitle,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (illustration != null) ...[const SizedBox(width: 16), illustration!],
      ],
    );
  }
}

/// Bouton rond translucide posé sur le bandeau (retour, actions).
class HeroRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const HeroRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withAlpha(40),
        foregroundColor: Colors.white,
      ),
      icon: Icon(icon),
    );
  }
}

/// Illustration : arc blanc avec une icône bleue.
class HeroIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const HeroIcon({super.key, required this.icon, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: archRadius(size),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withAlpha(60),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(icon, color: AppColors.primary, size: size * 0.5),
    );
  }
}

/// Illustration : ligne de battement de cœur.
class HeartbeatLine extends StatelessWidget {
  final double width;
  final double height;

  const HeartbeatLine({super.key, this.width = 96, this.height = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: const CustomPaint(painter: _HeartbeatPainter()),
    );
  }
}

class _HeartbeatPainter extends CustomPainter {
  const _HeartbeatPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mid = h * 0.6;
    final path = Path()
      ..moveTo(0, mid)
      ..lineTo(w * 0.28, mid)
      ..lineTo(w * 0.36, h * 0.35)
      ..lineTo(w * 0.46, h * 0.95)
      ..lineTo(w * 0.56, 0)
      ..lineTo(w * 0.64, mid)
      ..lineTo(w, mid);

    final paint = Paint()
      ..color = Colors.white.withAlpha(200)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
    canvas.drawCircle(Offset(w, mid), 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
