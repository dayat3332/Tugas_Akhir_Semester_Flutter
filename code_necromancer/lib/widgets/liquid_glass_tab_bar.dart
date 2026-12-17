import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../constants/app_assets.dart';

/// Item tab untuk [LiquidGlassTabBar].
class LiquidGlassTabItem {
  final String id;
  final String label;
  final IconData icon;
  final String? svgAsset;

  const LiquidGlassTabItem({
    required this.id,
    required this.label,
    required this.icon,
    this.svgAsset,
  });
}

/// Native Flutter port dari React `LiquidGlassTabBar`.
///
/// Fitur utama:
/// - Floating frosted-glass pill bar (`BackdropFilter` + specular highlight).
/// - Simulasi fisika spring real-time (posisi + lift + velocity squash/stretch + rubber-band).
/// - Lensa Liquid Glass dengan pembesaran (`scale 1.0 -> 1.16`) dan dispersi kromatik cyan-oranye.
/// - Pemotongan siluet (`PathFillType.evenOdd`) pada layer ikon dasar agar transisi warna tajam.
class LiquidGlassTabBar extends StatefulWidget {
  final List<LiquidGlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color activeColor;
  final Color inactiveColor;
  final double height;
  final double maxWidth;

  const LiquidGlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.activeColor = const Color(0xFF007AFF),
    this.inactiveColor = const Color(0xFF18181B),
    this.height = 64,
    this.maxWidth = 450,
  });

  @override
  State<LiquidGlassTabBar> createState() => _LiquidGlassTabBarState();
}

class _LiquidGlassTabBarState extends State<LiquidGlassTabBar>
    with SingleTickerProviderStateMixin {
  static const double _barPadding = 5.0;

  late final Ticker _ticker;
  final _PhysicsNotifier _physics = _PhysicsNotifier();

  Duration? _lastElapsed;
  Timer? _settleTimer;

  // Gesture tracking
  double _downX = 0;
  DateTime _downTime = DateTime.now();
  bool _didDrag = false;
  double _startCenterX = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(covariant LiquidGlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex &&
        _physics.initialized &&
        !_physics.dragging) {
      _physics.targetX = _getTabCenter(
        widget.currentIndex,
        _physics.slotWidth,
        _barPadding,
      );
      _startLoop();
    }
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _ticker.dispose();
    _physics.dispose();
    super.dispose();
  }

  static double _rubberBandClamp(
    double val,
    double min,
    double max, {
    double overscroll = 14.0,
  }) {
    if (val < min) {
      final excess = min - val;
      return min - overscroll * (1 - math.exp(-excess / 42));
    }
    if (val > max) {
      final excess = val - max;
      return max + overscroll * (1 - math.exp(-excess / 42));
    }
    return val;
  }

  double _getTabCenter(int index, double slotW, double pad) {
    return pad + (index + 0.5) * slotW;
  }

  int _findNearestIndex(double x, double slotW, double pad) {
    final rawIdx = ((x - pad) / math.max(1.0, slotW) - 0.5).round();
    return rawIdx.clamp(0, widget.items.length - 1);
  }

  void _startLoop() {
    if (_ticker.isActive) return;
    _lastElapsed = null;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == null
        ? 1 / 60
        : ((elapsed - _lastElapsed!).inMicroseconds / 1e6).clamp(0.001, 0.032);
    _lastElapsed = elapsed;

    final p = _physics;

    final posStiffness = p.dragging ? 540.0 : 280.0;
    final posDamping = p.dragging ? 31.0 : 20.5;
    final ax = (p.targetX - p.x) * posStiffness - p.vx * posDamping;
    p.vx += ax * dt;
    p.x += p.vx * dt;

    final liftStiffness = p.targetLift > p.lift ? 420.0 : 280.0;
    final liftDamping = p.targetLift > p.lift ? 23.0 : 22.0;
    final aLift =
        (p.targetLift - p.lift) * liftStiffness - p.vLift * liftDamping;
    p.vLift += aLift * dt;
    p.lift += p.vLift * dt;
    if (p.lift < 0) p.lift = 0;

    final settled = !p.dragging &&
        (p.targetX - p.x).abs() < 0.06 &&
        p.vx.abs() < 0.35 &&
        (p.targetLift - p.lift).abs() < 0.002 &&
        p.vLift.abs() < 0.015;

    if (settled) {
      p.x = p.targetX;
      p.vx = 0;
      p.lift = p.targetLift;
      p.vLift = 0;
      p.notify();
      _ticker.stop();
      return;
    }

    p.notify();
  }

  void _syncLayout(double barWidth, double barHeight) {
    final innerW = math.max(0.0, barWidth - _barPadding * 2);
    final slotW = innerW / math.max(1, widget.items.length);
    final p = _physics;

    final sizeChanged = (p.barWidth - barWidth).abs() > 0.1 ||
        (p.barHeight - barHeight).abs() > 0.1;

    p.barWidth = barWidth;
    p.barHeight = barHeight;
    p.slotWidth = slotW;

    final centerX = _getTabCenter(
      widget.currentIndex.clamp(0, widget.items.length - 1),
      slotW,
      _barPadding,
    );

    if (!p.initialized) {
      p.x = centerX;
      p.targetX = centerX;
      p.initialized = true;
    } else if (sizeChanged && !p.dragging) {
      p.x = centerX;
      p.targetX = centerX;
    }
  }

  void _commitTab(int index, {bool withFlight = false}) {
    final clamped = index.clamp(0, widget.items.length - 1);
    final p = _physics;
    p.targetX = _getTabCenter(clamped, p.slotWidth, _barPadding);

    if (withFlight) {
      p.targetLift = 1.0;
      _settleTimer?.cancel();
      _settleTimer = Timer(const Duration(milliseconds: 210), () {
        if (mounted && !_physics.dragging) {
          _physics.targetLift = 0.0;
          _startLoop();
        }
      });
    }

    _startLoop();
    if (clamped != widget.currentIndex) {
      widget.onTap(clamped);
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    _settleTimer?.cancel();
    final p = _physics;
    if (p.slotWidth <= 0) return;

    final localX = e.localPosition.dx;
    final touchedIdx = _findNearestIndex(localX, p.slotWidth, _barPadding);
    final exactCenter = _getTabCenter(touchedIdx, p.slotWidth, _barPadding);

    p.dragging = true;
    p.targetLift = 1.0;
    p.targetX = exactCenter;

    _downX = e.position.dx;
    _downTime = DateTime.now();
    _didDrag = false;
    _startCenterX = exactCenter;

    _startLoop();
  }

  void _onPointerMove(PointerMoveEvent e) {
    final p = _physics;
    if (!p.dragging || p.slotWidth <= 0) return;

    final deltaX = e.position.dx - _downX;
    if (!_didDrag) {
      if (deltaX.abs() <= 3.0) return;
      _didDrag = true;
    }

    final minX = _getTabCenter(0, p.slotWidth, _barPadding);
    final maxX = _getTabCenter(
      widget.items.length - 1,
      p.slotWidth,
      _barPadding,
    );
    p.targetX = _rubberBandClamp(_startCenterX + deltaX, minX, maxX);
    _startLoop();
  }

  void _onPointerEnd() {
    final p = _physics;
    if (!p.dragging) return;
    p.dragging = false;

    final elapsedMs = DateTime.now().difference(_downTime).inMilliseconds;
    final isQuickTap = !_didDrag && elapsedMs < 240;

    final projectedX = _didDrag ? p.targetX + p.vx * 0.03 : p.targetX;
    final targetIdx = _findNearestIndex(projectedX, p.slotWidth, _barPadding);

    if (isQuickTap) {
      _commitTab(targetIdx, withFlight: true);
    } else {
      p.targetLift = 0.0;
      _commitTab(targetIdx, withFlight: false);
    }
  }

  Widget _buildTabRow(Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _barPadding),
      child: Row(
        children: widget.items.map((item) {
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (item.svgAsset != null)
                  AppSvgIcon(
                    assetName: item.svgAsset!,
                    width: 21,
                    height: 21,
                    color: color,
                  )
                else
                  Icon(item.icon, size: 22, color: color),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: color,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: (_) => _onPointerEnd(),
          onPointerCancel: (_) => _onPointerEnd(),
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barW = constraints.maxWidth;
                final barH = constraints.maxHeight;
                _syncLayout(barW, barH);

                final darkRow = _buildTabRow(widget.inactiveColor);
                final activeRow = _buildTabRow(widget.activeColor);

                return AnimatedBuilder(
                  animation: _physics,
                  builder: (context, _) {
                    final p = _physics;
                    final clampedLift = p.lift.clamp(0.0, 1.18);
                    final visualLift = p.lift.clamp(0.0, 1.0);

                    final restW = p.slotWidth;
                    final restH = barH - 8.0;
                    final liftedW = p.slotWidth + 24.0;
                    final liftedH = barH + 18.0;

                    final speed = reduceMotion ? 0.0 : p.vx.abs();
                    final velNorm = (speed / 1150.0).clamp(0.0, 1.0);
                    final velStretchX = 1.0 + velNorm * 0.28 * visualLift;
                    final velSquashY = 1.0 - velNorm * 0.14 * visualLift;

                    final lensW =
                        (restW + (liftedW - restW) * clampedLift) * velStretchX;
                    final lensH = math.max(
                      restH,
                      (restH + (liftedH - restH) * clampedLift) * velSquashY,
                    );

                    final bx = p.x - lensW / 2;
                    final by = barH / 2 - lensH / 2;

                    final restFillOpacity =
                        (1.0 - visualLift * 1.9).clamp(0.0, 1.0);
                    final glassShellOpacity =
                        (visualLift * 1.25).clamp(0.0, 1.0);

                    final mag = reduceMotion ? 1.0 : 1.0 + 0.16 * visualLift;
                    final tx = lensW / 2 - p.x * mag;
                    final ty = lensH / 2 - (barH / 2) * mag;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // 1. Base Frosted Glass Pill Bar
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 30,
                                  spreadRadius: -8,
                                  offset: const Offset(0, 12),
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                                child: CustomPaint(
                                  foregroundPainter: _GlassRimPainter(
                                    borderWidth: 1.4,
                                    chromaticOpacity: 0.0,
                                    rimOpacity: 0.65,
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.black
                                            .withValues(alpha: 0.06),
                                        width: 1,
                                      ),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        stops: const [0.0, 0.55, 1.0],
                                        colors: [
                                          Colors.white.withValues(alpha: 0.76),
                                          Colors.white.withValues(alpha: 0.60),
                                          Colors.white.withValues(alpha: 0.70),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 2. Layer 1: Ikon dasar gelap (dipotong mengikuti siluet lensa)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: ClipPath(
                              clipper: _EvenOddCapsuleClipper(
                                rect: Rect.fromLTWH(bx, by, lensW, lensH),
                              ),
                              child: darkRow,
                            ),
                          ),
                        ),

                        // 3. Layer 2: Lensa Liquid Glass
                        Positioned(
                          left: bx,
                          top: by,
                          width: lensW,
                          height: lensH,
                          child: IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: glassShellOpacity > 0.02
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.16 * glassShellOpacity,
                                          ),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: Stack(
                                  clipBehavior: Clip.hardEdge,
                                  children: [
                                    // Rest pill fill (saat diam)
                                    if (restFillOpacity > 0.005)
                                      Positioned.fill(
                                        child: Opacity(
                                          opacity: restFillOpacity,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.068),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.55),
                                                width: 0.8,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),

                                    // Layer ikon aktif (biru + magnified)
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      width: barW,
                                      height: barH,
                                      child: Transform(
                                        alignment: Alignment.topLeft,
                                        transform: Matrix4.identity()
                                          ..translateByDouble(tx, ty, 0.0, 1.0)
                                          ..scaleByDouble(mag, mag, 1.0, 1.0),
                                        child: activeRow,
                                      ),
                                    ),

                                    // Optical Liquid Glass Shell (muncul saat lift/drag)
                                    if (glassShellOpacity > 0.005)
                                      Positioned.fill(
                                        child: Opacity(
                                          opacity: glassShellOpacity,
                                          child: CustomPaint(
                                            painter: _GlassRimPainter(
                                              borderWidth: 1.6,
                                              chromaticOpacity: 0.65,
                                              rimOpacity: 0.96,
                                            ),
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                gradient: RadialGradient(
                                                  center: Alignment.center,
                                                  radius: 0.9,
                                                  stops: const [0.45, 0.85, 1.0],
                                                  colors: [
                                                    Colors.white.withValues(
                                                        alpha: 0.02),
                                                    Colors.white.withValues(
                                                        alpha: 0.14),
                                                    Colors.white.withValues(
                                                        alpha: 0.28),
                                                  ],
                                                ),
                                                border: Border.all(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.07),
                                                  width: 0.75,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PhysicsNotifier extends ChangeNotifier {
  double x = 0;
  double vx = 0;
  double targetX = 0;

  double lift = 0;
  double vLift = 0;
  double targetLift = 0;

  bool dragging = false;
  bool initialized = false;

  double barWidth = 0;
  double barHeight = 64;
  double slotWidth = 0;

  void notify() => notifyListeners();
}

/// Memotong area lensa dari layer ikon dasar menggunakan `PathFillType.evenOdd`.
class _EvenOddCapsuleClipper extends CustomClipper<Path> {
  final Rect rect;
  const _EvenOddCapsuleClipper({required this.rect});

  @override
  Path getClip(Size size) {
    final outer = Rect.fromLTRB(-120, -120, size.width + 120, size.height + 120);
    final radius = math.max(0.0, math.min(rect.width, rect.height) / 2);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(outer)
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
  }

  @override
  bool shouldReclip(covariant _EvenOddCapsuleClipper oldClipper) =>
      oldClipper.rect != rect;
}

/// Menggambar ring spekular putih atas/bawah & dispersi kromatik cyan-oranye di tepi kiri/kanan.
class _GlassRimPainter extends CustomPainter {
  final double borderWidth;
  final double rimOpacity;
  final double chromaticOpacity;

  const _GlassRimPainter({
    required this.borderWidth,
    required this.rimOpacity,
    required this.chromaticOpacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(borderWidth / 2),
      Radius.circular(size.height / 2),
    );

    if (rimOpacity > 0) {
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.48, 1.0],
          colors: [
            Colors.white.withValues(alpha: 0.98 * rimOpacity),
            Colors.white.withValues(alpha: 0.30 * rimOpacity),
            Colors.white.withValues(alpha: 0.90 * rimOpacity),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, rimPaint);
    }

    if (chromaticOpacity > 0) {
      final chromaPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth + 0.5
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0.0, 0.20, 0.80, 1.0],
          colors: [
            const Color(0xFF38BDF8).withValues(alpha: 0.55 * chromaticOpacity),
            Colors.transparent,
            Colors.transparent,
            const Color(0xFFFB923C).withValues(alpha: 0.45 * chromaticOpacity),
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, chromaPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) =>
      oldDelegate.borderWidth != borderWidth ||
      oldDelegate.rimOpacity != rimOpacity ||
      oldDelegate.chromaticOpacity != chromaticOpacity;
}
