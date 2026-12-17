import 'package:flutter/material.dart';

/// Extracted Widget (StatelessWidget + const constructor) untuk Welcome Banner
/// pada halaman utama Marketplace (Modul 09_01 Widget Extraction).
class WelcomeBannerWidget extends StatelessWidget {
  const WelcomeBannerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 128,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF7B8EC8),
          width: 1.4,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.5),
        child: Row(
          children: [
            const Expanded(
              flex: 5,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Welcome!',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E3264),
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Let's explore your\nblueprints",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF475569),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: CustomPaint(
                painter: _DevDeskIllustrationPainter(),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ilustrasi vektor developer di depan multi-monitor untuk Welcome Banner.
class _DevDeskIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft periwinkle organic blob backdrop
    final blobPaint = Paint()..color = const Color(0xFFDCE3F2);
    final blobPath = Path()
      ..moveTo(w * 0.14, h)
      ..cubicTo(w * 0.08, h * 0.42, w * 0.24, h * 0.12, w * 0.56, h * 0.14)
      ..cubicTo(w * 0.86, h * 0.16, w * 0.96, h * 0.48, w * 0.92, h)
      ..close();
    canvas.drawPath(blobPath, blobPaint);

    // 2. Triple monitors (top + 2 bottom)
    final monitorPaint = Paint()..color = const Color(0xFF26334D);
    final standPaint = Paint()..color = const Color(0xFF475569);
    final screenHighlight = Paint()..color = const Color(0xFF3B4D70);

    // Top monitor
    final topMon = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.46, h * 0.20, w * 0.26, h * 0.24),
      const Radius.circular(3),
    );
    canvas.drawRRect(topMon, monitorPaint);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.575, h * 0.44, w * 0.03, h * 0.07),
      standPaint,
    );

    // Bottom-right monitor
    final rightMon = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.56, h * 0.54, w * 0.25, h * 0.24),
      const Radius.circular(3),
    );
    canvas.drawRRect(rightMon, monitorPaint);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.59, h * 0.59, w * 0.12, 2.5),
      screenHighlight,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.59, h * 0.65, w * 0.16, 2.5),
      screenHighlight,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.67, h * 0.78, w * 0.03, h * 0.07),
      standPaint,
    );

    // Bottom-left monitor (partially behind dev)
    final leftMon = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.34, h * 0.56, w * 0.18, h * 0.22),
      const Radius.circular(3),
    );
    canvas.drawRRect(leftMon, monitorPaint);

    // 3. Desk surface
    final deskPaint = Paint()..color = const Color(0xFFCBD5E1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.85, w * 0.62, h * 0.06),
        const Radius.circular(2),
      ),
      deskPaint,
    );

    // 4. Office chair backrest
    final chairPaint = Paint()..color = const Color(0xFF1E293B);
    final chairPath = Path()
      ..moveTo(w * 0.16, h * 0.98)
      ..lineTo(w * 0.08, h * 0.54)
      ..quadraticBezierTo(w * 0.08, h * 0.48, w * 0.14, h * 0.49)
      ..lineTo(w * 0.24, h * 0.98)
      ..close();
    canvas.drawPath(chairPath, chairPaint);

    // 5. Developer silhouette (head + navy torso + arm typing)
    final skinPaint = Paint()..color = const Color(0xFFF1F5F9);
    final hairPaint = Paint()..color = const Color(0xFF1E293B);
    final shirtPaint = Paint()..color = const Color(0xFF0F295C);

    // Head
    canvas.drawCircle(Offset(w * 0.35, h * 0.42), h * 0.085, skinPaint);
    // Hair cap
    final hairPath = Path()
      ..addArc(
        Rect.fromCircle(center: Offset(w * 0.345, h * 0.41), radius: h * 0.09),
        2.5,
        3.6,
      )
      ..close();
    canvas.drawPath(hairPath, hairPaint);

    // Torso
    final torsoPath = Path()
      ..moveTo(w * 0.23, h * 0.98)
      ..lineTo(w * 0.23, h * 0.58)
      ..quadraticBezierTo(w * 0.27, h * 0.50, w * 0.37, h * 0.54)
      ..lineTo(w * 0.46, h * 0.80)
      ..lineTo(w * 0.56, h * 0.83)
      ..lineTo(w * 0.56, h * 0.87)
      ..lineTo(w * 0.41, h * 0.87)
      ..lineTo(w * 0.39, h * 0.98)
      ..close();
    canvas.drawPath(torsoPath, shirtPaint);

    // 6. Potted plant on right
    final potPaint = Paint()..color = const Color(0xFF475569);
    final potPath = Path()
      ..moveTo(w * 0.81, h * 0.82)
      ..lineTo(w * 0.89, h * 0.82)
      ..lineTo(w * 0.875, h * 0.94)
      ..lineTo(w * 0.825, h * 0.94)
      ..close();
    canvas.drawPath(potPath, potPaint);

    final leafPaint = Paint()..color = const Color(0xFF1E3264);
    for (final offset in [
      Offset(w * 0.85, h * 0.72),
      Offset(w * 0.81, h * 0.76),
      Offset(w * 0.89, h * 0.76),
      Offset(w * 0.83, h * 0.68),
      Offset(w * 0.87, h * 0.68),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: offset, width: w * 0.045, height: h * 0.08),
        leafPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
