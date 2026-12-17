import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Satu tier harga pada [PriceEffortSlider].
class PriceTierInfo {
  final String id;
  final String label;
  final int? maxPrice;

  const PriceTierInfo({
    required this.id,
    required this.label,
    this.maxPrice,
  });
}

/// 6 tingkatan harga untuk filter blueprint CodeNecromancer.
/// Tier terakhir (`enterprise`) mengaktifkan efek Ultracode (pixel trail, pulses, sparks, shimmer).
const List<PriceTierInfo> kPriceTiers = [
  PriceTierInfo(id: 'starter', label: '≤ Rp 500rb', maxPrice: 500000),
  PriceTierInfo(id: 'standard', label: '≤ Rp 1 Jt', maxPrice: 1000000),
  PriceTierInfo(id: 'pro', label: '≤ Rp 2,5 Jt', maxPrice: 2500000),
  PriceTierInfo(id: 'business', label: '≤ Rp 5 Jt', maxPrice: 5000000),
  PriceTierInfo(id: 'scale', label: '≤ Rp 10 Jt', maxPrice: 10000000),
  PriceTierInfo(id: 'enterprise', label: 'Enterprise', maxPrice: null),
];

/// Native Flutter port dari React `EffortSlider` yang diadaptasi menjadi Slider Harga.
///
/// Fitur:
/// - 6 stop harga dengan under-damped spring snap & glide-to-press.
/// - Picker-wheel 3D rolling label (plus gradient shimmer di tier Enterprise).
/// - Pixel dot-lattice trail, light pulses, shock beam, 110 pixel sparks,
///   3 ripple rings, flash, dan breathing glow saat mendarat di tier terakhir.
class PriceEffortSlider extends StatefulWidget {
  final int selectedIndex;
  final int recommendedIndex;
  final ValueChanged<int>? onChanged;
  final ValueChanged<int>? onInput;
  final bool disabled;

  const PriceEffortSlider({
    super.key,
    this.selectedIndex = 5,
    this.recommendedIndex = 1,
    this.onChanged,
    this.onInput,
    this.disabled = false,
  });

  @override
  State<PriceEffortSlider> createState() => _PriceEffortSliderState();
}

class _PriceEffortSliderState extends State<PriceEffortSlider>
    with SingleTickerProviderStateMixin {
  static const int _last = 5;
  static const double _thumbW = 16.0;
  static const double _trackH = 24.0;
  static const double _trackPad = _thumbW / 2;
  static const double _dotPitch = 3.5;
  static const double _dotSize = 1.5;
  static const double _trailLength = 0.75;
  static const double _growSeconds = 0.6;
  static const double _retractSeconds = 0.35;

  static const Color _lumesec = Color(0xFF6219F3);
  static const Color _lumesecGlint = Color(0xFFC9BDFF);
  static const Color _mutedFg = Color(0xFF64748B);

  late final Ticker _ticker;
  final _SliderMotion _motion = _SliderMotion();
  final math.Random _rng = math.Random();

  Duration? _lastElapsed;
  int? _liveIndex;
  bool _noteOpen = false;
  int _rollDirection = 1;
  int _prevShownIndex = 5;

  int get _shownIndex => _liveIndex ?? widget.selectedIndex.clamp(0, _last);

  @override
  void initState() {
    super.initState();
    final idx = widget.selectedIndex.clamp(0, _last);
    _prevShownIndex = idx;
    _motion.init(idx, _last);
    _ticker = createTicker(_onTick);
    if (idx == _last) {
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant PriceEffortSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIdx = widget.selectedIndex.clamp(0, _last);
    if (!_motion.dragging && _motion.index != nextIdx) {
      _rollDirection = nextIdx >= _prevShownIndex ? 1 : -1;
      _prevShownIndex = nextIdx;
      _motion.index = nextIdx;
      _motion.target = nextIdx.toDouble();
      _kick();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _motion.dispose();
    super.dispose();
  }

  void _kick() {
    if (!_ticker.isActive) {
      _lastElapsed = null;
      _ticker.start();
    }
  }

  double _xFor(double pos, double width) {
    return _trackPad + (pos / _last) * (width - 2 * _trackPad);
  }

  double _positionOnTrack(double localX, double width) {
    final usable = math.max(1.0, width - 2 * _trackPad);
    final t = ((localX - _trackPad) / usable).clamp(0.0, 1.0);
    return t * _last;
  }

  void _ensureLattice(double width, double height) {
    if ((_motion.trackWidth - width).abs() < 0.5 &&
        (_motion.trackHeight - height).abs() < 0.5 &&
        _motion.dots.isNotEmpty) {
      return;
    }
    _motion.trackWidth = width;
    _motion.trackHeight = height;

    final cols = ((width - 4) / _dotPitch).floor();
    final rows = ((height - 4) / _dotPitch).floor();
    if (cols <= 0 || rows <= 0) {
      _motion.dots = const [];
      return;
    }
    final left = (width - (cols - 1) * _dotPitch) / 2;
    final top = (height - (rows - 1) * _dotPitch) / 2;
    final dots = <_LatticeDot>[];
    for (int c = 0; c < cols; c++) {
      for (int r = 0; r < rows; r++) {
        final seed = c * 31.0 + r * 7.0 + 1.0;
        dots.add(_LatticeDot(
          x: left + c * _dotPitch,
          y: top + r * _dotPitch,
          density: _hash(seed),
          jitter: _hash(seed + 1.13),
          phase: _hash(seed + 0.37) * math.pi * 2,
          speed: 2.0 + _hash(seed + 0.71) * 5.0,
        ));
      }
    }
    _motion.dots = dots;
  }

  void _fireArrival(double nowMs, double thumbX) {
    _motion.ultraLive = true;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) return;

    _motion.burstStartMs = nowMs;
    final cy = _trackH / 2;

    for (int i = 0; i < 100; i++) {
      final alongTrail = i < 72;
      final angle = alongTrail
          ? math.pi + (_rng.nextDouble() - 0.5) * 1.3
          : _rng.nextDouble() * math.pi * 2;
      final speed = alongTrail
          ? 150.0 + _rng.nextDouble() * 480.0
          : 65.0 + _rng.nextDouble() * 210.0;
      _motion.sparks.add(_TrailSpark(
        x: thumbX + (_rng.nextDouble() - 0.5) * 6,
        y: cy + (_rng.nextDouble() - 0.5) * 14,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed * (alongTrail ? 0.72 : 1.0),
        age: 0,
        life: 0.45 + _rng.nextDouble() * 0.7,
        size: _rng.nextDouble() < 0.25 ? 2.5 : 1.5,
        mix: _rng.nextDouble(),
      ));
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == null
        ? 1 / 60
        : ((elapsed - _lastElapsed!).inMicroseconds / 1e6).clamp(0.001, 0.032);
    _lastElapsed = elapsed;

    final nowMs = elapsed.inMicroseconds / 1000.0;
    _motion.timeSec = nowMs / 1000.0;

    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    // 1. Under-damped spring snap
    if (!_motion.dragging || _motion.grabGlide) {
      if (reduceMotion) {
        _motion.position = _motion.target;
        _motion.velocity = 0;
      } else {
        const stiffness = 320.0;
        const damping = 22.0;
        final accel =
            (_motion.target - _motion.position) * stiffness -
                _motion.velocity * damping;
        _motion.velocity += accel * dt;
        _motion.position += _motion.velocity * dt;
        _motion.position = _motion.position.clamp(-0.15, _last + 0.15);
      }
    }

    // 2. Trail growth / retraction
    final ultraOn = _motion.dragging
        ? _motion.position.clamp(0.0, _last.toDouble()).round() == _last
        : _motion.index == _last;
    final thumbX = _xFor(
      _motion.position.clamp(0.0, _last.toDouble()),
      _motion.trackWidth,
    );

    if (!ultraOn) {
      _motion.ultraLive = false;
    } else if (!_motion.ultraLive && _motion.position >= _last - 0.12) {
      _fireArrival(nowMs, thumbX);
    }

    final goal = (ultraOn && _motion.ultraLive) ? 1.0 : 0.0;
    if (reduceMotion) {
      _motion.ultra = goal;
    } else if (_motion.ultra < goal) {
      _motion.ultra = math.min(goal, _motion.ultra + dt / _growSeconds);
    } else if (_motion.ultra > goal) {
      _motion.ultra = math.max(goal, _motion.ultra - dt / _retractSeconds);
    }
    _motion.growing = ultraOn;

    // 3. Update sparks physics
    if (_motion.sparks.isNotEmpty) {
      final drag = math.exp(-dt * 3.4);
      final alive = <_TrailSpark>[];
      for (final s in _motion.sparks) {
        s.age += dt;
        if (s.age >= s.life) continue;
        s.vx *= drag;
        s.vy *= drag;
        s.x += s.vx * dt;
        s.y += s.vy * dt;
        alive.add(s);
      }
      _motion.sparks = alive;
    }

    _motion.notify();

    final bursting = _motion.sparks.isNotEmpty ||
        (_motion.burstStartMs > 0 && nowMs - _motion.burstStartMs < 1300);
    final settled = !_motion.dragging &&
        (_motion.position - _motion.target).abs() < 0.0005 &&
        _motion.velocity.abs() < 0.001 &&
        _motion.ultra == goal;
    final ambient = !reduceMotion && _motion.ultra > 0;

    if (settled && !ambient && !bursting) {
      _motion.position = _motion.target;
      _motion.velocity = 0;
      _motion.notify();
      _ticker.stop();
    }
  }

  void _dragTo(double localX, double width, {required bool first}) {
    final pos = _positionOnTrack(localX, width);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (first && !reduceMotion) {
      _motion.target = pos;
      _motion.grabGlide = true;
    } else {
      _motion.grabGlide = false;
      _motion.position = pos;
      _motion.velocity = 0;
    }

    final nearest = pos.round().clamp(0, _last);
    if (nearest != _motion.lastInput) {
      _rollDirection = nearest >= _prevShownIndex ? 1 : -1;
      _prevShownIndex = nearest;
      _motion.lastInput = nearest;
      _motion.index = nearest;
      setState(() => _liveIndex = nearest);
      widget.onInput?.call(nearest);
    }
    _kick();
  }

  void _handleDown(double localX, double width) {
    if (widget.disabled) return;
    _motion.dragging = true;
    _motion.lastInput = _motion.index;
    setState(() => _liveIndex = _motion.index);
    _dragTo(localX, width, first: true);
  }

  void _handleMove(double localX, double width) {
    if (!_motion.dragging) return;
    _dragTo(localX, width, first: false);
  }

  void _handleUp() {
    if (!_motion.dragging) return;
    final glide = _motion.grabGlide;
    _motion.dragging = false;
    _motion.grabGlide = false;

    final idx = (glide ? _motion.target : _motion.position).round().clamp(0, _last);
    _rollDirection = idx >= _prevShownIndex ? 1 : -1;
    _prevShownIndex = idx;
    _motion.index = idx;
    _motion.target = idx.toDouble();
    setState(() => _liveIndex = null);
    widget.onChanged?.call(idx);
    _kick();
  }

  @override
  Widget build(BuildContext context) {
    final shownIdx = _shownIndex;
    final tier = kPriceTiers[shownIdx];
    final isUltra = shownIdx == _last;
    final recIdx = widget.recommendedIndex.clamp(0, _last);

    return Opacity(
      opacity: widget.disabled ? 0.5 : 1.0,
      child: IgnorePointer(
        ignoring: widget.disabled,
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final nowMs = _motion.timeSec * 1000.0;
            final sinceBurst = _motion.burstStartMs > 0
                ? nowMs - _motion.burstStartMs
                : 99999.0;
            final panelPulse = sinceBurst >= 0 && sinceBurst < 900
                ? (1.0 - (sinceBurst / 900.0)).clamp(0.0, 1.0)
                : 0.0;

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Color.lerp(
                    const Color(0xFFE2E8F0),
                    _lumesec,
                    panelPulse * 0.75,
                  )!,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF14121E).withValues(alpha: 0.08),
                    blurRadius: 18,
                    spreadRadius: -6,
                    offset: const Offset(0, 8),
                  ),
                  if (panelPulse > 0.01)
                    BoxShadow(
                      color: _lumesec.withValues(alpha: 0.28 * panelPulse),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header: "Budget" + Rolling 3D Label + Help Button
                  Row(
                    children: [
                      const Text(
                        'Budget',
                        style: TextStyle(
                          fontSize: 13,
                          color: _mutedFg,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 7),
                      _RollingLevelLabel(
                        text: tier.label,
                        isUltra: isUltra,
                        direction: _rollDirection,
                        shimmerPhase: (_motion.timeSec * 0.38) % 1.0,
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => setState(() => _noteOpen = !_noteOpen),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _noteOpen
                                ? const Color(0xFFF1F5F9)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(
                            Icons.help_outline_rounded,
                            size: 15,
                            color: _noteOpen
                                ? const Color(0xFF0F172A)
                                : _mutedFg,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Collapsible info note
                  AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Geser untuk membatasi harga maksimum blueprint. Pilih Enterprise untuk menampilkan semua paket termasuk lisensi korporat.',
                        style: TextStyle(
                          fontSize: 11.8,
                          height: 1.4,
                          color: _mutedFg,
                        ),
                      ),
                    ),
                    crossFadeState: _noteOpen
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 180),
                  ),
                  const SizedBox(height: 10),

                  // End labels
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Hemat',
                        style: TextStyle(fontSize: 11.5, color: _mutedFg),
                      ),
                      Text(
                        'Enterprise',
                        style: TextStyle(fontSize: 11.5, color: _mutedFg),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Interactive Track + Pixel Lattice + Sparks + Rings + Thumb
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final trackW = constraints.maxWidth;
                      _ensureLattice(trackW, _trackH);

                      final clampedPos =
                          _motion.position.clamp(0.0, _last.toDouble());
                      final thumbX = _xFor(clampedPos, trackW);
                      final lit = _motion.ultraLive && _motion.ultra > 0.05;
                      final breathe =
                          0.5 + 0.5 * math.sin(_motion.timeSec * 2.4);

                      // Pop scale saat mendarat di Ultra
                      double popScale = 1.0;
                      if (sinceBurst >= 0 && sinceBurst < 520) {
                        final p = sinceBurst / 520.0;
                        if (p < 0.4) {
                          popScale = _lerp(0.84, 1.22, p / 0.4);
                        } else {
                          popScale = _lerp(1.22, 1.0, (p - 0.4) / 0.6);
                        }
                      }
                      final thumbScale =
                          (_motion.dragging ? 0.92 : 1.0) * popScale;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onHorizontalDragStart: (d) =>
                                _handleDown(d.localPosition.dx, trackW),
                            onHorizontalDragUpdate: (d) =>
                                _handleMove(d.localPosition.dx, trackW),
                            onHorizontalDragEnd: (_) => _handleUp(),
                            onHorizontalDragCancel: _handleUp,
                            onTapDown: (d) =>
                                _handleDown(d.localPosition.dx, trackW),
                            onTapUp: (_) => _handleUp(),
                            onTapCancel: _handleUp,
                            child: SizedBox(
                              height: _trackH,
                              width: trackW,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // Track background + clipped dot lattice
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        color: const Color(0xFFF1F5F9),
                                        child: CustomPaint(
                                          painter: _DotTrailPainter(
                                            motion: _motion,
                                            thumbX: thumbX,
                                            accent: _lumesec,
                                            glint: _lumesecGlint,
                                            muted: _mutedFg,
                                            card: Colors.white,
                                            thumbWidth: _thumbW,
                                            trailLength: _trailLength,
                                            dotSize: _dotSize,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // 6 Tick marks
                                  for (int i = 0; i <= _last; i++)
                                    Positioned(
                                      left: _xFor(i.toDouble(), trackW) - 1,
                                      top: i == recIdx ? 6 : 8,
                                      child: IgnorePointer(
                                        child: AnimatedOpacity(
                                          duration:
                                              const Duration(milliseconds: 250),
                                          opacity: lit ? 0.42 : 1.0,
                                          child: Container(
                                            width: 2,
                                            height: i == recIdx ? 12 : 8,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0F172A)
                                                  .withValues(
                                                alpha: i == recIdx
                                                    ? 0.45
                                                    : 0.22,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(1),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                  // Effects Canvas (sparks + shock beam + ripple rings + flash)
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _ArrivalEffectsPainter(
                                          motion: _motion,
                                          thumbX: thumbX,
                                          trackWidth: trackW,
                                          trackHeight: _trackH,
                                          accent: _lumesec,
                                          glint: _lumesecGlint,
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Thumb Knob
                                  Positioned(
                                    left: thumbX - _thumbW / 2,
                                    top: 0,
                                    width: _thumbW,
                                    height: _trackH,
                                    child: IgnorePointer(
                                      child: Transform.scale(
                                        scale: thumbScale,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: lit
                                                  ? _lumesec.withValues(
                                                      alpha: 0.55 +
                                                          0.2 * breathe,
                                                    )
                                                  : Colors.black
                                                      .withValues(alpha: 0.16),
                                              width: lit ? 1.1 : 0.6,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withValues(alpha: 0.24),
                                                blurRadius: 3,
                                                offset: const Offset(0, 1),
                                              ),
                                              if (lit)
                                                BoxShadow(
                                                  color: _lumesec.withValues(
                                                    alpha:
                                                        0.38 + 0.22 * breathe,
                                                  ),
                                                  blurRadius:
                                                      12 + 6 * breathe,
                                                  spreadRadius:
                                                      1 + 2.5 * breathe,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // "Recommended" caption aligned under recommended tick
                          SizedBox(
                            height: 16,
                            width: trackW,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: (_xFor(recIdx.toDouble(), trackW) - 38)
                                      .clamp(0.0, math.max(0.0, trackW - 82)),
                                  top: 0,
                                  child: const Text(
                                    'Recommended',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: _mutedFg,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static double _hash(double n) {
    final s = math.sin(n * 127.1 + 311.7) * 43758.5453;
    return s - s.floorToDouble();
  }
}

class _RollingLevelLabel extends StatelessWidget {
  final String text;
  final bool isUltra;
  final int direction;
  final double shimmerPhase;

  const _RollingLevelLabel({
    required this.text,
    required this.isUltra,
    required this.direction,
    required this.shimmerPhase,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == ValueKey<String>(text);
          return AnimatedBuilder(
            animation: animation,
            child: child,
            builder: (context, childWidget) {
              final v = animation.value;
              if (isUltra && isIncoming) {
                return Opacity(
                  opacity: v,
                  child: Transform.scale(
                    scale: 0.85 + 0.15 * v,
                    child: childWidget,
                  ),
                );
              }
              final angle = isIncoming
                  ? -direction * (1.0 - v) * 1.15
                  : direction * (1.0 - v) * 1.15;
              final dy = isIncoming
                  ? direction * (1.0 - v) * 10
                  : -direction * (1.0 - v) * 10;
              return Opacity(
                opacity: v.clamp(0.0, 1.0),
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.005)
                    ..translateByDouble(0.0, dy, 0.0, 1.0)
                    ..rotateX(angle),
                  child: childWidget,
                ),
              );
            },
          );
        },
        child: isUltra
            ? ShaderMask(
                key: ValueKey<String>(text),
                shaderCallback: (bounds) {
                  final shift = (1.0 - shimmerPhase) * 2.2 - 0.6;
                  return LinearGradient(
                    begin: Alignment(shift - 0.6, 0),
                    end: Alignment(shift + 0.6, 0),
                    colors: const [
                      Color(0xFF6219F3),
                      Color(0xFFC9BDFF),
                      Color(0xFF6219F3),
                    ],
                  ).createShader(bounds);
                },
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.1,
                  ),
                ),
              )
            : Text(
                text,
                key: ValueKey<String>(text),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.1,
                ),
              ),
      ),
    );
  }
}

class _LatticeDot {
  final double x;
  final double y;
  final double density;
  final double jitter;
  final double phase;
  final double speed;

  const _LatticeDot({
    required this.x,
    required this.y,
    required this.density,
    required this.jitter,
    required this.phase,
    required this.speed,
  });
}

class _TrailSpark {
  double x;
  double y;
  double vx;
  double vy;
  double age;
  final double life;
  final double size;
  final double mix;

  _TrailSpark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.age,
    required this.life,
    required this.size,
    required this.mix,
  });
}

class _SliderMotion extends ChangeNotifier {
  double position = 5;
  double velocity = 0;
  double target = 5;
  int index = 5;
  double ultra = 1;
  bool ultraLive = true;
  bool growing = true;
  double burstStartMs = -1;
  bool dragging = false;
  bool grabGlide = false;
  int lastInput = 5;
  double timeSec = 0;

  double trackWidth = 0;
  double trackHeight = 0;
  List<_LatticeDot> dots = const [];
  List<_TrailSpark> sparks = [];

  void init(int idx, int last) {
    final atUltra = idx == last;
    position = idx.toDouble();
    target = idx.toDouble();
    index = idx;
    lastInput = idx;
    ultra = atUltra ? 1.0 : 0.0;
    ultraLive = atUltra;
    growing = atUltra;
  }

  void notify() => notifyListeners();
}

class _DotTrailPainter extends CustomPainter {
  final _SliderMotion motion;
  final double thumbX;
  final Color accent;
  final Color glint;
  final Color muted;
  final Color card;
  final double thumbWidth;
  final double trailLength;
  final double dotSize;

  const _DotTrailPainter({
    required this.motion,
    required this.thumbX,
    required this.accent,
    required this.glint,
    required this.muted,
    required this.card,
    required this.thumbWidth,
    required this.trailLength,
    required this.dotSize,
  });

  static double _smoothstep(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static double _easeOutCubic(double t) {
    final inv = 1.0 - t.clamp(0.0, 1.0);
    return 1.0 - inv * inv * inv;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || motion.ultra <= 0) return;

    final growth = motion.growing ? _easeOutCubic(motion.ultra) : motion.ultra;
    final t = motion.timeSec;
    final start = thumbX - thumbWidth / 2;
    final length = size.width * trailLength;

    // Soft violet bloom behind trail
    final bloomLeft = math.max(0.0, start - length);
    final bloomW = math.min(length, start);
    if (bloomW > 0) {
      final bloomRect = Rect.fromLTWH(bloomLeft, 0, bloomW, size.height);
      final bloomPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [
            accent.withValues(alpha: 0.26 * _smoothstep(0, 0.35, growth)),
            accent.withValues(alpha: 0),
          ],
        ).createShader(bloomRect);
      canvas.drawRect(bloomRect, bloomPaint);
    }

    final dotBase = Color.lerp(muted, card, 1 / 3)!;
    final pulses = [(t * 0.48) % 1.3, (t * 0.48 + 0.62) % 1.3];
    final pulseStrength = _smoothstep(0.55, 1, growth);
    final flashWindow =
        motion.growing ? 1.0 - _smoothstep(0.9, 1, growth) : 0.0;
    final since = motion.timeSec * 1000.0 - motion.burstStartMs;
    final burstGlow = motion.burstStartMs > 0 && since >= 0 && since < 1500
        ? math.exp(-since / 280)
        : 0.0;

    final paint = Paint()..style = PaintingStyle.fill;

    for (final d in motion.dots) {
      final n = (start - d.x) / length;
      if (n < 0 || n > 1) continue;

      final threshold = n * 0.82 + d.jitter * 0.18;
      final appear = ((growth - threshold) / 0.07).clamp(0.0, 1.0);
      if (appear <= 0) continue;

      double pulse = 0;
      for (final p in pulses) {
        final dist = n - p;
        pulse += math.exp(-(dist * dist) / (2 * 0.045 * 0.045));
      }
      pulse = math.min(1.0, pulse) * pulseStrength * (1 - n * 0.35);

      final density =
          0.9 - 0.8 * math.pow(n, 0.85) + pulse * 0.25 + burstGlow * 0.75;
      if (d.density > density) continue;

      double alpha = 0.95 - 0.68 * n;
      final tint = (1.0 - _smoothstep(0.2, 1, n) * 0.85).clamp(0.0, 1.0);
      double white = 0;

      if (flashWindow > 0) {
        final flash = math.exp(-(growth - threshold) / 0.05) * flashWindow;
        alpha += flash * 0.5;
        white += flash * 0.7;
      }
      alpha *= 0.66 + 0.34 * math.sin(t * d.speed + d.phase);
      alpha += pulse * 0.6 + burstGlow * 0.7;
      white += pulse * 0.55 + burstGlow * 0.55;
      alpha *= appear * (1 - _smoothstep(0.82, 1, n) * 0.6);

      alpha = alpha.clamp(0.0, 1.0);
      if (alpha < 0.02) continue;

      final c1 = Color.lerp(dotBase, accent, tint)!;
      final c2 = Color.lerp(c1, glint, white.clamp(0.0, 1.0))!;
      paint.color = c2.withValues(alpha: alpha);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(d.x, d.y),
          width: dotSize,
          height: dotSize,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DotTrailPainter oldDelegate) => true;
}

class _ArrivalEffectsPainter extends CustomPainter {
  final _SliderMotion motion;
  final double thumbX;
  final double trackWidth;
  final double trackHeight;
  final Color accent;
  final Color glint;

  const _ArrivalEffectsPainter({
    required this.motion,
    required this.thumbX,
    required this.trackWidth,
    required this.trackHeight,
    required this.accent,
    required this.glint,
  });

  static double _easeOutCubic(double t) {
    final inv = 1.0 - t.clamp(0.0, 1.0);
    return 1.0 - inv * inv * inv;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final nowMs = motion.timeSec * 1000.0;
    final since = motion.burstStartMs > 0 ? nowMs - motion.burstStartMs : -1.0;
    final cy = trackHeight / 2;

    // 1. Shock streak beam
    if (since >= 0 && since < 420) {
      final k = since / 420.0;
      final reach = _easeOutCubic((k * 1.6).clamp(0.0, 1.0)) * trackWidth * 0.9;
      final alpha = 0.55 * (1 - k);
      final thickness = 3.0 + 8.0 * (1 - k);
      final beamRect =
          Rect.fromLTWH(thumbX - reach, cy - thickness / 2, reach, thickness);
      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          stops: const [0.0, 0.25, 1.0],
          colors: [
            glint.withValues(alpha: alpha),
            accent.withValues(alpha: alpha * 0.8),
            accent.withValues(alpha: 0),
          ],
        ).createShader(beamRect);
      canvas.drawRect(beamRect, beamPaint);
    }

    // 2. Radial flash
    if (since >= 0 && since < 550) {
      final k = _easeOutCubic(since / 550.0);
      final radius = (10.0 + 46.0 * k);
      final flashRect =
          Rect.fromCircle(center: Offset(thumbX, cy), radius: radius);
      final flashPaint = Paint()
        ..shader = RadialGradient(
          stops: const [0.0, 0.35, 1.0],
          colors: [
            glint.withValues(alpha: (1 - k) * 0.85),
            accent.withValues(alpha: (1 - k) * 0.55),
            accent.withValues(alpha: 0),
          ],
        ).createShader(flashRect);
      canvas.drawCircle(Offset(thumbX, cy), radius, flashPaint);
    }

    // 3. Three rippling rings
    const ringConfigs = [
      (delay: 0.0, duration: 750.0),
      (delay: 80.0, duration: 900.0),
      (delay: 180.0, duration: 1050.0),
    ];
    for (final rc in ringConfigs) {
      if (since >= rc.delay && since < rc.delay + rc.duration) {
        final k = _easeOutCubic((since - rc.delay) / rc.duration);
        final rw = 16.0 * (1.0 + 3.0 * k);
        final rh = trackHeight * (1.0 + 1.6 * k);
        final rrect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(thumbX, cy), width: rw, height: rh),
          Radius.circular(7 + 8 * k),
        );
        final ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 * (1 - k * 0.5)
          ..color = accent.withValues(alpha: (1 - k).clamp(0.0, 1.0));
        canvas.drawRRect(rrect, ringPaint);
      }
    }

    // 4. Square pixel sparks
    if (motion.sparks.isNotEmpty) {
      final sparkPaint = Paint()..style = PaintingStyle.fill;
      for (final s in motion.sparks) {
        final life = (1.0 - s.age / s.life).clamp(0.0, 1.0);
        final hot = (1.0 - s.age / 0.12).clamp(0.0, 1.0);
        final c = Color.lerp(accent, glint, (s.mix * 0.6 + hot).clamp(0.0, 1.0))!;
        sparkPaint.color = c.withValues(alpha: math.pow(life, 1.3).toDouble());
        canvas.drawRect(
          Rect.fromLTWH(
            (s.x * 2).round() / 2,
            (s.y * 2).round() / 2,
            s.size,
            s.size,
          ),
          sparkPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ArrivalEffectsPainter oldDelegate) => true;
}
