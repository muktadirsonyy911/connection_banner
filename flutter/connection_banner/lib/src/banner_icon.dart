import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'model.dart';

/// The banner's icons, drawn in code: the package needs no icon font, and on
/// web nothing has to download while offline. A null [kind] is the close icon.
class BannerIcon extends StatelessWidget {
  const BannerIcon(this.kind, {super.key});

  final BannerKind? kind;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size.square(18), painter: _IconPainter(kind));
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.kind);

  final BannerKind? kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final Paint pen = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), pen);
    void dot(double x, double y) =>
        canvas.drawCircle(Offset(x, y), 1.2, Paint()..color = pen.color);
    void arc(double radius) => canvas.drawArc(
      Rect.fromCircle(center: const Offset(12, 20), radius: radius),
      -math.pi * 0.75,
      math.pi / 2,
      false,
      pen,
    );
    void wifi() {
      dot(12, 19.5);
      const <double>[5, 10, 15].forEach(arc);
    }

    switch (kind) {
      case BannerKind.offline:
        wifi();
        line(3, 3, 21, 21);
      case BannerKind.mobileNoInternet:
        line(3, 20, 3, 17);
        line(8, 20, 8, 13);
        line(13, 20, 13, 9);
        line(17, 4, 22, 9);
        line(22, 4, 17, 9);
      case BannerKind.wifiNoInternet:
        arc(15);
        line(12, 11, 12, 16);
        dot(12, 20);
      case BannerKind.vpnNoInternet:
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(12, 3),
            Offset(20, 6),
            Offset(20, 12),
            Offset(17, 18),
            Offset(12, 21),
            Offset(7, 18),
            Offset(4, 12),
            Offset(4, 6),
          ], true),
          pen,
        );
        line(12, 8, 12, 12);
        dot(12, 16);
      case BannerKind.appBlocked:
        canvas.drawCircle(const Offset(12, 12), 9, pen);
        line(5.6, 5.6, 18.4, 18.4);
      case BannerKind.wrongClock:
        canvas.drawCircle(const Offset(12, 12), 9, pen);
        line(12, 7, 12, 12);
        line(12, 12, 15.5, 14);
      case BannerKind.backOnline:
        wifi();
      case BannerKind.serverUnreachable:
        for (final double top in const [3, 13]) {
          canvas.drawRRect(
            RRect.fromLTRBR(2, top, 22, top + 8, const Radius.circular(2)),
            pen,
          );
          dot(6, top + 4);
        }
      case BannerKind.captivePortal:
        canvas.drawPath(
          Path()
            ..moveTo(15, 3)
            ..lineTo(19, 3)
            ..arcToPoint(const Offset(21, 5), radius: const Radius.circular(2))
            ..lineTo(21, 19)
            ..arcToPoint(const Offset(19, 21), radius: const Radius.circular(2))
            ..lineTo(15, 21)
            ..moveTo(10, 17)
            ..lineTo(15, 12)
            ..lineTo(10, 7)
            ..moveTo(15, 12)
            ..lineTo(3, 12),
          pen,
        );
      case BannerKind.slow:
        line(4, 20, 4, 18);
        line(9, 20, 9, 14);
        dot(14, 20);
        dot(19, 20);
      case null:
        line(6, 6, 18, 18);
        line(18, 6, 6, 18);
    }
  }

  @override
  bool shouldRepaint(_IconPainter oldDelegate) => oldDelegate.kind != kind;
}
