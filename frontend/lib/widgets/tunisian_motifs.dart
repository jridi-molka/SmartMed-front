import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

const _studBlue = Color(0xFF0E448F); // clous sur fond bleu
const _doorBlue = Color(0xFF3E8BE0); // bois de la porte

/// Forme en arc : ronde en haut, presque droite en bas.
BorderRadius archRadius(double width) => BorderRadius.vertical(
      top: Radius.circular(width / 2),
      bottom: const Radius.circular(8),
    );

/// Pose des clous ronds, à intervalle régulier, le long d'un tracé.
void _drawStuds(
    Canvas canvas, Path path, Color color, double gap, double radius) {
  final paint = Paint()..color = color;
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d <= metric.length; d += gap) {
      final tangent = metric.getTangentForOffset(d);
      if (tangent != null) canvas.drawCircle(tangent.position, radius, paint);
    }
  }
}

/// Fond de clous, à placer derrière le haut bleu des pages.
class StudsBackground extends StatelessWidget {
  const StudsBackground({super.key});

  @override
  Widget build(BuildContext context) => const ClipRect(
        child: CustomPaint(size: Size.infinite, painter: _StudsPainter()),
      );
}

class _StudsPainter extends CustomPainter {
  const _StudsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final center = Offset(60, size.height * 0.55);
    for (final r in const [120.0, 92.0, 64.0]) {
      path.addOval(Rect.fromCircle(center: center, radius: r));
    }
    final x = size.width - 150;
    path
      ..moveTo(x, -10)
      ..lineTo(x + 70, 60)
      ..lineTo(x, 130)
      ..lineTo(x - 70, 60)
      ..close();
    _drawStuds(canvas, path, _studBlue, 13, 3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ligne de clous qui remplace les séparateurs.
class StudDivider extends StatelessWidget {
  const StudDivider({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
        height: 8,
        width: double.infinity,
        child: CustomPaint(painter: _DividerPainter()),
      );
}

class _DividerPainter extends CustomPainter {
  const _DividerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.primary;
    for (var x = 4.0; x <= size.width - 4; x += 12) {
      canvas.drawCircle(Offset(x, size.height / 2), 2.5, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// La porte de Sidi Bou Saïd. Avec [number], elle affiche la position.
class TunisianDoor extends StatelessWidget {
  final double width;
  final int? number;

  const TunisianDoor({super.key, this.width = 178, this.number});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, width * 204 / 158),
        painter: _DoorPainter(number),
      );
}

class _DoorPainter extends CustomPainter {
  final int? number;

  const _DoorPainter(this.number);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 158); // dessinée sur 158 x 204, puis agrandie

    // Le mur blanc, puis la porte bleue
    final frame = Path()
      ..moveTo(12, 204)
      ..lineTo(12, 96)
      ..cubicTo(-6, 66, 14, 8, 79, 6)
      ..cubicTo(144, 8, 164, 66, 146, 96)
      ..lineTo(146, 204)
      ..close();
    canvas.drawPath(frame, Paint()..color = Colors.white);

    final leaf = Path()
      ..moveTo(27, 204)
      ..lineTo(27, 94)
      ..cubicTo(12, 68, 30, 24, 79, 22)
      ..cubicTo(128, 24, 146, 68, 131, 94)
      ..lineTo(131, 204)
      ..close();
    canvas.drawPath(leaf, Paint()..color = _doorBlue);

    final line = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawLine(const Offset(79, 22), const Offset(79, 204), line);

    // Les clous : la moitié gauche, puis la même en miroir à droite
    final half = Path()
      ..moveTo(36, 198)
      ..lineTo(36, 94)
      ..cubicTo(24, 70, 40, 34, 79, 32)
      ..moveTo(46, 196)
      ..lineTo(46, 176)
      ..cubicTo(46, 160, 68, 160, 68, 176)
      ..lineTo(68, 196);
    if (number == null) {
      half
        ..moveTo(69, 56)
        ..cubicTo(48, 60, 44, 78, 52, 92)
        ..lineTo(69, 92)
        ..moveTo(54, 110)
        ..lineTo(68, 128)
        ..lineTo(54, 146)
        ..lineTo(42, 128)
        ..close();
    }
    void drawHalf() {
      _drawStuds(canvas, half, AppColors.ink, 8.6, 2.3);
      if (number == null) canvas.drawCircle(const Offset(70, 128), 5, line);
    }

    drawHalf();
    canvas.save();
    canvas.translate(158, 0);
    canvas.scale(-1, 1);
    drawHalf();
    canvas.restore();

    if (number != null) _drawNumber(canvas, '$number');
  }

  void _drawNumber(Canvas canvas, String text) {
    const center = Offset(79, 106);
    canvas.drawCircle(center, 34, Paint()..color = Colors.white);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Alexandria',
          fontSize: 44,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _DoorPainter oldDelegate) =>
      oldDelegate.number != number;
}