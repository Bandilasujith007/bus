
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'auth.dart';

const _blue = Color(0xFF2563EB);
const _yellow = Color(0xFFFFC107);
const _totalMs = 3200;

// Animated YSRAFU logo shown before the login screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _totalMs),
  );

  bool leaving = false;

  @override
  void initState() {
    super.initState();
    controller.forward().whenComplete(goToLogin);
  }

  void goToLogin() {
    if (leaving || !mounted) return;

    leaving = true;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _blue,
      body: Semantics(
        label: 'YSRAFU College Bus Tracker splash screen',
        hint: 'Double tap to skip the introduction',
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: goToLogin,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 460,
                  maxHeight: 460,
                ),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(
                    painter: _LogoPainter(controller),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Draws the logo on a 1024 x 1024 canvas.
class _LogoPainter extends CustomPainter {
  _LogoPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  // Progress of one animation step from start to end milliseconds.
  double step(
    int start,
    int end, [
    Curve curve = Curves.easeOut,
  ]) {
    return Interval(
      start / _totalMs,
      end / _totalMs,
      curve: curve,
    ).transform(animation.value);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024);

    drawRipple(canvas);
    drawPin(canvas);
    drawBus(canvas);

    drawText(
      canvas,
      'YSRAFU',
      baseline: 880,
      fontSize: 130,
      spacing: 8,
      color: Colors.white,
      weight: FontWeight.bold,
      t: step(1700, 2300),
    );

    drawText(
      canvas,
      'BUS TRACKER',
      baseline: 950,
      fontSize: 50,
      spacing: 10,
      color: _yellow,
      weight: FontWeight.normal,
      t: step(2000, 2600),
    );

    canvas.restore();
  }

  // Animated location ripple.
  void drawRipple(Canvas canvas) {
    final t = step(650, 1850);

    if (t <= 0 || t >= 1) return;

    final grow = 0.2 + 2 * t;

    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(512, 740),
        width: 300 * grow,
        height: 72 * grow,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = _yellow.withValues(alpha: 0.7 * (1 - t)),
    );
  }

  // Animated location pin.
  void drawPin(Canvas canvas) {
    final drop = step(0, 900, Curves.easeOutBack);

    if (drop <= 0) return;

    final path = Path()
      ..moveTo(512, 90)
      ..cubicTo(355, 90, 232, 212, 232, 366)
      ..cubicTo(232, 556, 512, 740, 512, 740)
      ..cubicTo(512, 740, 792, 556, 792, 366)
      ..cubicTo(792, 212, 669, 90, 512, 90)
      ..close();

    canvas.save();
    canvas.translate(0, -900 * (1 - drop));

    canvas.drawPath(
      path,
      Paint()..color = Colors.white,
    );

    canvas.restore();
  }

  // Animated bus.
  void drawBus(Canvas canvas) {
    final drive = step(800, 1600, Curves.easeOutBack);

    if (drive <= 0) return;

    canvas.save();
    canvas.translate(-160 * (1 - drive), 0);

    // Fade the complete bus in as one layer.
    canvas.saveLayer(
      null,
      Paint()
        ..color = Colors.white.withValues(
          alpha: step(800, 1200),
        ),
    );

    // Bus body and route board.
    box(canvas, 362, 218, 300, 300, 46, _blue);
    box(canvas, 452, 240, 120, 22, 11, _yellow);

    // First window.
    pop(
      canvas,
      const Offset(448, 338),
      step(1450, 1850, Curves.easeOutBack),
      () => box(canvas, 392, 282, 112, 112, 14, Colors.white),
    );

    // Second window.
    pop(
      canvas,
      const Offset(576, 338),
      step(1600, 2000, Curves.easeOutBack),
      () => box(canvas, 520, 282, 112, 112, 14, Colors.white),
    );

    // Headlights blink three times.
    final blink = math.sin(
      step(1850, 2900, Curves.linear) * math.pi * 3,
    ).abs();

    final light = Paint()
      ..color = _yellow.withValues(alpha: 1 - 0.8 * blink);

    canvas.drawCircle(
      const Offset(418, 452),
      24 + 6 * blink,
      light,
    );

    canvas.drawCircle(
      const Offset(606, 452),
      24 + 6 * blink,
      light,
    );

    // Wheels bounce.
    final bounce = 8 *
        math.sin(
          step(900, 1800, Curves.linear) * math.pi * 3,
        ).abs();

    box(canvas, 392, 505 + bounce, 54, 52, 14, _blue);
    box(canvas, 578, 505 + bounce, 54, 52, 14, _blue);

    canvas.restore(); // Bus layer.
    canvas.restore(); // Bus movement.
  }

  // Draw a rounded rectangle.
  void box(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    double r,
    Color color,
  ) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(r),
      ),
      Paint()..color = color,
    );
  }

  // Scale an element from its center.
  void pop(
    Canvas canvas,
    Offset center,
    double scale,
    VoidCallback draw,
  ) {
    if (scale <= 0) return;

    canvas.save();

    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    canvas.translate(-center.dx, -center.dy);

    draw();

    canvas.restore();
  }

  // Animated text.
  void drawText(
    Canvas canvas,
    String text, {
    required double baseline,
    required double fontSize,
    required double spacing,
    required Color color,
    required FontWeight weight,
    required double t,
  }) {
    if (t <= 0) return;

    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color.withValues(alpha: t),
          fontSize: fontSize,
          fontWeight: weight,
          letterSpacing: spacing,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final top = baseline -
        painter.computeDistanceToActualBaseline(
          TextBaseline.alphabetic,
        );

    painter.paint(
      canvas,
      Offset(
        512 - painter.width / 2,
        top + 50 * (1 - t),
      ),
    );

    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) {
    return oldDelegate.animation != animation;
  }
}
