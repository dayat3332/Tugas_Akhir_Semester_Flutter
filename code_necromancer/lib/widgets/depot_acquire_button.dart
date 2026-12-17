import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Fase animasi tombol akuisisi IP bergaya Depot Delivery Van.
enum DepotAcquirePhase { idle, running, done }

/// Satu kanal angka animasi dengan kurva easing kustom (port dari Depot TSX).
class _AnimChannel {
  double value;
  double _from;
  double _to;
  double _progress = 1.0;
  double _durationMs = 0.0;
  Curve _curve = Curves.linear;

  _AnimChannel(double initial)
      : value = initial,
        _from = initial,
        _to = initial;

  void animateTo(double target, double durationMs, Curve curve) {
    _from = value;
    _to = target;
    _durationMs = durationMs;
    _curve = curve;
    _progress = durationMs > 0 ? 0.0 : 1.0;
    if (_progress >= 1.0) value = target;
  }

  void setImmediate(double nextValue) {
    value = nextValue;
    _from = nextValue;
    _to = nextValue;
    _progress = 1.0;
  }

  bool tick(double dtMs) {
    if (_progress >= 1.0) return false;
    _progress = (_progress + dtMs / _durationMs).clamp(0.0, 1.0);
    value = _from + (_to - _from) * _curve.transform(_progress);
    return true;
  }
}

/// Extracted Widget tombol CTA animasi untuk "Acquire IP" -> "IP Acquired"
/// menggunakan CustomPainter + Ticker + Cubic easing (Modul 09_01 & Animasi).
class DepotAcquireButton extends StatefulWidget {
  final String label;
  final String doneLabel;
  final bool isAcquired;
  final VoidCallback onToggleAcquired;
  final double height;

  const DepotAcquireButton({
    super.key,
    this.label = 'Acquire IP',
    this.doneLabel = 'IP Acquired',
    required this.isAcquired,
    required this.onToggleAcquired,
    this.height = 54.0,
  });

  @override
  State<DepotAcquireButton> createState() => _DepotAcquireButtonState();
}

class _DepotAcquireButtonState extends State<DepotAcquireButton>
    with TickerProviderStateMixin {
  // Koordinat dalam satuan viewBox 332 x 62
  static const double _offLeft = -130.0;
  static const double _parked = 50.0;
  static const double _offRight = 350.0;
  static const double _bayX = _parked + 46.0;
  static const double _roadX = 89.0;
  static const double _roadY = 36.5;
  static const double _floorY = 24.5;
  static const double _parcelStartY = -12.0;

  // Kurva easing presisi sesuai desain Depot
  static const Curve _linear = Curves.linear;
  static const Curve _easeOut = Cubic(0.0, 0.0, 0.58, 1.0);
  static const Curve _brake = Cubic(0.24, 0.62, 0.30, 1.0);
  static const Curve _launch = Cubic(0.50, 0.0, 0.74, 0.52);
  static const Curve _settle = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve _drop = Cubic(0.42, 0.0, 0.72, 1.0);
  static const Curve _shutterUp = Cubic(0.30, 0.85, 0.35, 1.0);
  static const Curve _shutterDown = Cubic(0.45, 0.0, 0.40, 1.0);
  static const Curve _hopRise = Cubic(0.20, 0.72, 0.40, 1.0);
  static const Curve _hopFall = Cubic(0.50, 0.0, 0.85, 0.60);

  // Kanal animasi terpisah agar setiap komponen membaca angka yang sama
  final _AnimChannel _vx = _AnimChannel(_offLeft);
  final _AnimChannel _shutter = _AnimChannel(1.0);
  final _AnimChannel _pitch = _AnimChannel(0.0);
  final _AnimChannel _bob = _AnimChannel(0.0);
  final _AnimChannel _px = _AnimChannel(_roadX);
  final _AnimChannel _py = _AnimChannel(_parcelStartY);
  final _AnimChannel _dust = _AnimChannel(0.0);

  late final List<_AnimChannel> _channels;
  late final Ticker _ticker;
  late final AnimationController _tickCheckController;

  final List<Timer> _timers = <Timer>[];
  DepotAcquirePhase _phase = DepotAcquirePhase.idle;
  bool _aboard = false;
  bool _isDriving = false;
  bool _isBraking = false;
  bool _isLaunching = false;
  bool _isPressed = false;
  Duration? _lastElapsed;

  @override
  void initState() {
    super.initState();
    _channels = <_AnimChannel>[_vx, _shutter, _pitch, _bob, _px, _py, _dust];
    _phase =
        widget.isAcquired ? DepotAcquirePhase.done : DepotAcquirePhase.idle;

    _tickCheckController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: widget.isAcquired ? 1.0 : 0.0,
    );

    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(covariant DepotAcquireButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_phase != DepotAcquirePhase.running &&
        oldWidget.isAcquired != widget.isAcquired) {
      setState(() {
        _phase =
            widget.isAcquired ? DepotAcquirePhase.done : DepotAcquirePhase.idle;
        _tickCheckController.value = widget.isAcquired ? 1.0 : 0.0;
      });
    }
  }

  @override
  void dispose() {
    _clearTimers();
    _ticker.dispose();
    _tickCheckController.dispose();
    super.dispose();
  }

  void _clearTimers() {
    for (final Timer timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _resetScene() {
    _aboard = false;
    _isDriving = false;
    _isBraking = false;
    _isLaunching = false;
    _vx.setImmediate(_offLeft);
    _shutter.setImmediate(1.0);
    _pitch.setImmediate(0.0);
    _bob.setImmediate(0.0);
    _px.setImmediate(_roadX);
    _py.setImmediate(_parcelStartY);
    _dust.setImmediate(0.0);
  }

  void _kickTicker() {
    if (!_ticker.isActive && mounted) {
      _lastElapsed = null;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final double dtMs = _lastElapsed == null
        ? 16.7
        : math.min(
            64.0,
            (elapsed - _lastElapsed!).inMicroseconds / 1000.0,
          );
    _lastElapsed = elapsed;

    bool moving = false;
    for (final _AnimChannel channel in _channels) {
      if (channel.tick(dtMs)) {
        moving = true;
      }
    }

    if (mounted) {
      setState(() {});
    }

    if (!moving) {
      _ticker.stop();
      _lastElapsed = null;
    }
  }

  void _schedule(int atMs, VoidCallback action) {
    _timers.add(
      Timer(Duration(milliseconds: atMs), () {
        if (!mounted) return;
        action();
        _kickTicker();
        setState(() {});
      }),
    );
  }

  void _runDeliverySequence() {
    _clearTimers();
    _resetScene();
    _tickCheckController.value = 0.0;
    setState(() {
      _phase = DepotAcquirePhase.running;
    });

    // Paket kode turun ke jalan
    _schedule(80, () => _py.animateTo(_roadY, 300, _drop));

    // Van datang dan mengerem
    _schedule(260, () {
      _isDriving = true;
      _vx.animateTo(_parked, 880, _brake);
    });
    _schedule(940, () => _isBraking = true);
    _schedule(1140, () => _pitch.animateTo(1.8, 150, _easeOut));
    _schedule(1300, () {
      _isDriving = false;
      _isBraking = false;
      _pitch.animateTo(0.0, 360, _settle);
    });

    // Roller shutter naik
    _schedule(1380, () => _shutter.animateTo(0.0, 300, _shutterUp));

    // Paket melompat masuk ke bak van
    _schedule(1810, () {
      _px.animateTo(93.0, 210, _linear);
      _py.animateTo(17.5, 210, _hopRise);
    });
    _schedule(2020, () {
      _px.animateTo(_bayX, 160, _linear);
      _py.animateTo(_floorY, 160, _hopFall);
    });
    _schedule(2180, () {
      _aboard = true;
      _bob.animateTo(1.5, 90, _easeOut);
    });
    _schedule(2270, () => _bob.animateTo(0.0, 320, _settle));

    // Roller shutter turun menutup paket
    _schedule(2420, () => _shutter.animateTo(1.0, 280, _shutterDown));

    // Van merunduk belakang lalu melaju keluar ke kanan
    _schedule(2760, () => _pitch.animateTo(-2.0, 160, _easeOut));
    _schedule(2920, () {
      _isDriving = true;
      _isLaunching = true;
      _vx.animateTo(_offRight, 760, _launch);
      _pitch.animateTo(0.5, 340, _settle);
      _dust.setImmediate(0.0);
      _dust.animateTo(1.0, 620, _settle);
    });
    _schedule(3260, () => _pitch.animateTo(0.0, 300, _easeOut));

    // Selesai -> masuk fase "IP Acquired" + animasi centang
    _schedule(3700, () {
      _isDriving = false;
      _isLaunching = false;
      _phase = DepotAcquirePhase.done;
      if (!widget.isAcquired) {
        widget.onToggleAcquired();
      }
      Future<void>.delayed(const Duration(milliseconds: 120), () {
        if (mounted && _phase == DepotAcquirePhase.done) {
          _tickCheckController.forward(from: 0.0);
        }
      });
    });
  }

  void _handlePress() {
    if (_phase == DepotAcquirePhase.running) return;

    if (_phase == DepotAcquirePhase.done) {
      _clearTimers();
      _ticker.stop();
      _resetScene();
      _tickCheckController.value = 0.0;
      setState(() {
        _phase = DepotAcquirePhase.idle;
      });
      if (widget.isAcquired) {
        widget.onToggleAcquired();
      }
      return;
    }

    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _clearTimers();
      _resetScene();
      setState(() {
        _phase = DepotAcquirePhase.done;
      });
      _tickCheckController.value = 1.0;
      if (!widget.isAcquired) {
        widget.onToggleAcquired();
      }
      return;
    }

    _runDeliverySequence();
  }

  @override
  Widget build(BuildContext context) {
    final bool isRunning = _phase == DepotAcquirePhase.running;
    final bool isDone = _phase == DepotAcquirePhase.done;

    return Semantics(
      button: true,
      enabled: !isRunning,
      label: isRunning
          ? 'Memproses akuisisi IP'
          : isDone
              ? '${widget.doneLabel} — ketuk untuk batalkan'
              : widget.label,
      child: GestureDetector(
        onTapDown: isRunning ? null : (_) => setState(() => _isPressed = true),
        onTapUp: isRunning ? null : (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: _handlePress,
        child: AnimatedScale(
          scale: _isPressed && !isRunning ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 160),
          curve: _settle,
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  // Layer 1: Latar aspal gelap (idle & running)
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Color(0xFF2C2723),
                          Color(0xFF191512),
                        ],
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const <double>[0.0, 0.42],
                          colors: <Color>[
                            Colors.white.withValues(alpha: 0.09),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Layer 2: Latar hijau emerald (fade-in saat fase done)
                  AnimatedOpacity(
                    opacity: isDone ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 320),
                    curve: _settle,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0xFF14402F),
                            Color(0xFF0B2A1E),
                          ],
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const <double>[0.0, 0.44],
                            colors: <Color>[
                              Colors.white.withValues(alpha: 0.10),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Layer 3: Animasi jalanan + van + paket kode (saat running)
                  AnimatedOpacity(
                    opacity: isRunning ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 240),
                    child: CustomPaint(
                      painter: _DepotScenePainter(
                        vx: _vx.value,
                        shutter: _shutter.value,
                        pitchDeg: _pitch.value,
                        bobY: _bob.value,
                        px: _px.value,
                        py: _py.value,
                        dustProgress: _dust.value,
                        aboard: _aboard,
                        isDriving: _isDriving,
                        isBraking: _isBraking,
                        isLaunching: _isLaunching,
                      ),
                    ),
                  ),

                  // Layer 4: Label "Acquire IP" (idle)
                  AnimatedSlide(
                    offset: _phase == DepotAcquirePhase.idle
                        ? Offset.zero
                        : const Offset(0.0, -0.35),
                    duration: const Duration(milliseconds: 280),
                    curve: _settle,
                    child: AnimatedOpacity(
                      opacity: _phase == DepotAcquirePhase.idle ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.shopping_bag_outlined,
                              size: 17,
                              color: Color(0xFFF6F1E7),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.label,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF6F1E7),
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Layer 5: Label "IP Acquired" + animated mint tick (done)
                  AnimatedSlide(
                    offset: isDone ? Offset.zero : const Offset(0.0, 0.35),
                    duration: const Duration(milliseconds: 300),
                    curve: _settle,
                    child: AnimatedOpacity(
                      opacity: isDone ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 19,
                              height: 19,
                              child: AnimatedBuilder(
                                animation: _tickCheckController,
                                builder: (_, __) => CustomPaint(
                                  painter: _AnimatedTickPainter(
                                    progress: _settle.transform(
                                      _tickCheckController.value,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.doneLabel,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFF6F1E7),
                                  letterSpacing: -0.1,
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}

/// Painter animasi centang mint dengan efek stroke draw-in.
class _AnimatedTickPainter extends CustomPainter {
  final double progress;

  const _AnimatedTickPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    final double sx = size.width / 24.0;
    final double sy = size.height / 24.0;

    final Path fullPath = Path()
      ..moveTo(4.6 * sx, 12.7 * sy)
      ..lineTo(9.6 * sx, 17.6 * sy)
      ..lineTo(19.4 * sx, 7.2 * sy);

    final Paint paint = Paint()
      ..color = const Color(0xFF5BE9A8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metric in fullPath.computeMetrics()) {
      final Path partial = metric.extractPath(0.0, metric.length * progress);
      canvas.drawPath(partial, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedTickPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Painter seluruh adegan Depot (viewBox 332 x 62): jalanan, van, shutter, roda, dan paket.
class _DepotScenePainter extends CustomPainter {
  final double vx;
  final double shutter;
  final double pitchDeg;
  final double bobY;
  final double px;
  final double py;
  final double dustProgress;
  final bool aboard;
  final bool isDriving;
  final bool isBraking;
  final bool isLaunching;

  static const double _vbW = 332.0;
  static const double _vbH = 62.0;
  static const double _wheelRadPerUnit = 7.639 * math.pi / 180.0;
  static const double _pitchOx = 77.5;
  static const double _pitchOy = 34.5;
  static const double _shutterTop = 8.0;
  static const double _bayH = 24.0;
  static const List<double> _tickXs = <double>[
    6,
    46,
    86,
    126,
    166,
    206,
    246,
    286,
  ];

  static const Color _brand = Color(0xFFF2A93B);
  static const Color _cream = Color(0xFFF6F1E7);
  static const Color _lamp = Color(0xFFFFD08A);
  static const Color _shell = Color(0xFFF4EEE2);
  static const Color _shellLit = Color(0xFFFFFDF8);
  static const Color _glass = Color(0xFF2A2622);
  static const Color _tyre = Color(0xFF17140F);
  static const Color _slatA = Color(0xFFCFC6B4);
  static const Color _slatB = Color(0xFFA99E8B);
  static const Color _kraft = Color(0xFFC98A4B);

  const _DepotScenePainter({
    required this.vx,
    required this.shutter,
    required this.pitchDeg,
    required this.bobY,
    required this.px,
    required this.py,
    required this.dustProgress,
    required this.aboard,
    required this.isDriving,
    required this.isBraking,
    required this.isLaunching,
  });

  Path _buildBodyPath() {
    return Path()
      ..moveTo(4, 34)
      ..lineTo(4, 9)
      ..quadraticBezierTo(4, 4, 9, 4)
      ..lineTo(80, 4)
      ..lineTo(80, 12)
      ..lineTo(97, 12)
      ..lineTo(107, 22)
      ..lineTo(112, 22)
      ..quadraticBezierTo(117, 22, 117, 28)
      ..lineTo(117, 34)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Skala proporsional xMidYMid slice (persis preserveAspectRatio="xMidYMid slice")
    final double scale = math.max(size.width / _vbW, size.height / _vbH);
    final double dx = (size.width - _vbW * scale) / 2.0;
    final double dy = (size.height - _vbH * scale) / 2.0;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    _paintRoad(canvas);
    _paintVanAndParcel(canvas);

    canvas.restore();
  }

  void _paintRoad(Canvas canvas) {
    // Lamp pool glow
    const Rect poolRect = Rect.fromLTWH(42, 32.5, 172, 30);
    final Paint poolPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 1.0),
        radius: 0.72,
        colors: <Color>[
          _lamp.withValues(alpha: 0.17),
          _lamp.withValues(alpha: 0.0),
        ],
      ).createShader(poolRect);
    canvas.drawOval(poolRect, poolPaint);

    // Road edge
    final Paint edgePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.17)
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(-20, 47.5), const Offset(352, 47.5), edgePaint);

    // Road ticks
    final Paint ticksPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (final double tx in _tickXs) {
      canvas.drawLine(Offset(tx, 53), Offset(tx + 18, 53), ticksPaint);
    }
  }

  void _paintVanAndParcel(Canvas canvas) {
    canvas.save();
    canvas.translate(vx, 3.5);

    // Speed lines saat launching
    if (isLaunching) {
      final Paint speedPaint = Paint()
        ..color = _cream.withValues(alpha: 0.5)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-24, 12), const Offset(-6, 12), speedPaint);
      canvas.drawLine(const Offset(-30, 21), const Offset(-8, 21), speedPaint);
      canvas.drawLine(const Offset(-22, 30), const Offset(-5, 30), speedPaint);
    }

    // Dust puffs saat launching
    if (dustProgress > 0.0 && dustProgress < 1.0) {
      final double dustOpacity = dustProgress < 0.22
          ? (dustProgress / 0.22) * 0.22
          : (1.0 - (dustProgress - 0.22) / 0.78) * 0.22;
      final double dustScale = 0.4 + dustProgress * 1.2;
      final double dustTx = -18.0 * dustProgress;
      final double dustTy = -5.0 * dustProgress;

      canvas.save();
      canvas.translate(dustTx, dustTy);
      final Paint dustPaint = Paint()
        ..color = _cream.withValues(alpha: dustOpacity.clamp(0.0, 1.0));
      canvas.drawCircle(const Offset(10, 41), 3.4 * dustScale, dustPaint);
      canvas.drawCircle(const Offset(1, 38), 2.6 * dustScale, dustPaint);
      canvas.drawCircle(const Offset(-6, 42), 2.0 * dustScale, dustPaint);
      canvas.restore();
    }

    // Body (bob + pitch)
    canvas.save();
    canvas.translate(0.0, bobY);
    canvas.translate(_pitchOx, _pitchOy);
    canvas.rotate(pitchDeg * math.pi / 180.0);
    canvas.translate(-_pitchOx, -_pitchOy);

    final Path bodyPath = _buildBodyPath();
    canvas.drawPath(bodyPath, Paint()..color = _shell);

    // Stripes & roof clipped to body
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawRect(
      const Rect.fromLTWH(0, 26.5, 122, 4),
      Paint()..color = _brand,
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 30.5, 122, 4),
      Paint()..color = _tyre.withValues(alpha: 0.12),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 4, 82, 2.6),
      Paint()..color = _shellLit,
    );
    canvas.restore();

    // Cargo bay interior
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 8, 32, 24),
        const Radius.circular(1.2),
      ),
      Paint()..color = const Color(0xFF100D0B),
    );
    canvas.drawRect(
      const Rect.fromLTWH(30, 30.6, 32, 1.4),
      Paint()..color = const Color(0xFF4A4038),
    );

    // Roller shutter curtain (scales vertically from top edge)
    if (shutter > 0.001) {
      canvas.save();
      canvas.translate(0.0, _shutterTop);
      canvas.scale(1.0, shutter);
      canvas.translate(0.0, -_shutterTop);

      canvas.drawRect(
        const Rect.fromLTWH(30, 8, 32, 24),
        Paint()..color = _slatA,
      );
      final Paint slatLinePaint = Paint()..color = _slatB;
      for (double sy = 8.0 + 2.3; sy < 32.0; sy += 3.4) {
        canvas.drawRect(Rect.fromLTWH(30, sy, 32, 1.1), slatLinePaint);
      }
      canvas.restore();
    }

    // Shutter bottom rail
    final double railDy = (shutter - 1.0) * _bayH;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(29.4, 30.0 + railDy, 33.2, 2.2),
        const Radius.circular(1.1),
      ),
      Paint()..color = _slatB,
    );

    // Bay frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(29.4, 7.4, 33.2, 25.2),
        const Radius.circular(1.6),
      ),
      Paint()
        ..color = _tyre.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Cab windows
    final Paint glassPaint = Paint()..color = _glass;
    canvas.drawRect(const Rect.fromLTWH(82.5, 14, 6.9, 7), glassPaint);
    final Path windscreen = Path()
      ..moveTo(91, 14)
      ..lineTo(96, 14)
      ..lineTo(103.6, 21)
      ..lineTo(91, 21)
      ..close();
    canvas.drawPath(windscreen, glassPaint);

    // Door seam, handle, mirror
    canvas.drawLine(
      const Offset(80.8, 12.4),
      const Offset(80.8, 33),
      Paint()
        ..color = _tyre.withValues(alpha: 0.22)
        ..strokeWidth = 0.8,
    );
    canvas.drawLine(
      const Offset(83.6, 24.4),
      const Offset(87.4, 24.4),
      Paint()
        ..color = _tyre.withValues(alpha: 0.35)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      const Offset(96.6, 12.6),
      const Offset(100.4, 10.4),
      Paint()
        ..color = _glass
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );

    // Side mark "NECRO"
    final TextPainter markPainter = TextPainter(
      text: const TextSpan(
        text: 'NECRO',
        style: TextStyle(
          color: Color(0xFF3A332C),
          fontSize: 5.2,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    markPainter.paint(canvas, const Offset(7.2, 13.8));

    // Tail lamp
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(4.4, 24, 2.6, 4.4),
        const Radius.circular(1.2),
      ),
      Paint()..color = _lamp.withValues(alpha: isBraking ? 1.0 : 0.34),
    );

    // Head lamp
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(113.6, 23.8, 3.4, 3.6),
        const Radius.circular(1.4),
      ),
      Paint()..color = _lamp.withValues(alpha: isDriving ? 1.0 : 0.5),
    );

    // Headlight beam
    if (isDriving) {
      final Path beamPath = Path()
        ..moveTo(116, 24)
        ..lineTo(155, 16)
        ..lineTo(155, 34)
        ..lineTo(116, 29)
        ..close();
      final Paint beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            _lamp.withValues(alpha: 0.50),
            _lamp.withValues(alpha: 0.0),
          ],
        ).createShader(const Rect.fromLTWH(116, 16, 39, 18));
      canvas.drawPath(beamPath, beamPaint);
    }

    canvas.restore(); // end body bob/pitch

    // Wheels (rotate proportionally to vx so they never slip)
    final double wheelAngle = vx * _wheelRadPerUnit;
    _paintWheel(canvas, 22.0, wheelAngle);
    _paintWheel(canvas, 99.0, wheelAngle);

    // Parcel (cancels vx so it stands still on road until aboard)
    canvas.save();
    canvas.translate(px - vx, py);
    final double hidden = aboard ? math.max(0.0, shutter * _bayH - 9.0) : -40.0;
    canvas.clipRect(Rect.fromLTWH(-20.0, -7.5 + hidden, 40.0, 60.0));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7.5, -7.5, 15, 15),
        const Radius.circular(1.4),
      ),
      Paint()..color = _kraft,
    );
    final Paint tapePaint = Paint()
      ..color = _brand
      ..strokeWidth = 1.5;
    canvas.drawLine(const Offset(-7.5, -1.4), const Offset(7.5, -1.4), tapePaint);
    canvas.drawLine(const Offset(1.2, -7.5), const Offset(1.2, 7.5), tapePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5.4, -6.0, 5.2, 3.6),
        const Radius.circular(0.8),
      ),
      Paint()..color = _shell,
    );
    canvas.restore();

    canvas.restore(); // end van translate
  }

  void _paintWheel(Canvas canvas, double cx, double angleRad) {
    canvas.save();
    canvas.translate(cx, 36.5);
    canvas.rotate(angleRad);

    canvas.drawCircle(Offset.zero, 7.5, Paint()..color = _tyre);
    canvas.drawCircle(Offset.zero, 4.2, Paint()..color = _shell);

    final Paint spokesPaint = Paint()
      ..color = _tyre
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, -4.2), const Offset(0, 4.2), spokesPaint);
    canvas.drawLine(
      const Offset(-3.64, -2.1),
      const Offset(3.64, 2.1),
      spokesPaint,
    );
    canvas.drawLine(
      const Offset(-3.64, 2.1),
      const Offset(3.64, -2.1),
      spokesPaint,
    );

    canvas.drawCircle(Offset.zero, 1.5, Paint()..color = _tyre);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DepotScenePainter oldDelegate) {
    return oldDelegate.vx != vx ||
        oldDelegate.shutter != shutter ||
        oldDelegate.pitchDeg != pitchDeg ||
        oldDelegate.bobY != bobY ||
        oldDelegate.px != px ||
        oldDelegate.py != py ||
        oldDelegate.dustProgress != dustProgress ||
        oldDelegate.aboard != aboard ||
        oldDelegate.isDriving != isDriving ||
        oldDelegate.isBraking != isBraking ||
        oldDelegate.isLaunching != isLaunching;
  }
}
