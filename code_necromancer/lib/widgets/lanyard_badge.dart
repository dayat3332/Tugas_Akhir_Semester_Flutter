import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Native Flutter port dari React `LanyardBadge` dengan tema Navy & Biru CodeNecromancer.
///
/// Fitur:
/// - Simulasi fisika tali Verlet (`Ticker`, 120Hz substep) untuk 2 tali atas + buckle + tali bawah + kartu.
/// - Drag kartu untuk menarik & mengayun tali; jentik ke samping untuk memutar di ring;
///   tap kartu atau klik tombol "Show back / Show front" untuk membalik kartu 3D (`rotateY`).
/// - Efek kilau cahaya dinamis & shading tepi saat kartu berputar.
class LanyardBadge extends StatefulWidget {
  final String title;
  final String subtitle;
  final String name;
  final String role;
  final String? description;
  final String? avatarPath;
  final String email;
  final String memberId;
  final String strapLabel;
  final Color strapColor;
  final Color inkColor;
  final Color cardColor;
  final double cardWidth;
  final double height;
  final bool flipButton;
  final VoidCallback? onEditProfile;
  final String editProfileLabel;
  final Widget? front;
  final Widget? back;

  const LanyardBadge({
    super.key,
    this.title = 'CodeNecromancer',
    this.subtitle = 'VERIFIED MEMBER · 2026',
    this.name = 'Developer',
    this.role = 'Full-Stack Architect',
    this.description,
    this.avatarPath,
    this.email = 'dev@codenecromancer.io',
    this.memberId = 'CN-2026-0842',
    this.strapLabel = 'CODENECROMANCER',
    this.strapColor = const Color(0xFF0F172A),
    this.inkColor = const Color(0xFF3B82F6),
    this.cardColor = const Color(0xFFFFFFFF),
    this.cardWidth = 215,
    this.height = 460,
    this.flipButton = true,
    this.onEditProfile,
    this.editProfileLabel = 'Lengkapi Profil',
    this.front,
    this.back,
  });

  @override
  State<LanyardBadge> createState() => _LanyardBadgeState();
}

class _LanyardBadgeState extends State<LanyardBadge>
    with SingleTickerProviderStateMixin {
  static const double _step = 1 / 120;
  static const double _gravity = 2400.0;
  static const int _iter = 18;
  static const int _segments = 12;

  late final Ticker _ticker;
  final _LanyardPhysics _phys = _LanyardPhysics();

  Duration? _lastElapsed;
  double _acc = 0;
  double _time = 0;
  bool _showBack = false;
  double _spinTarget = 0;

  // Drag state
  bool _dragging = false;
  double _dragOx = 0;
  double _dragOy = 0;
  double _dragTx = 0;
  double _dragTy = 0;
  Offset _dragStartLocal = Offset.zero;
  bool _dragMoved = false;

  double get _cw => widget.cardWidth;
  double get _ch => (widget.cardWidth * 1.44).roundToDouble();
  double get _ringR => math.max(7.0, (_cw * 0.036).roundToDouble());
  double get _clipH => (_cw * 0.1).roundToDouble();
  double get _sw => math.max(14.0, (_cw * 0.1).roundToDouble());

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phys.dispose();
    super.dispose();
  }

  void _ensureBuilt(double width, double height) {
    if (width <= 0 || height <= 0) return;
    if (_phys.initialized &&
        (_phys.width - width).abs() < 1.0 &&
        (_phys.height - height).abs() < 1.0) {
      return;
    }

    _phys.width = width;
    _phys.height = height;

    final sw = _sw;
    final lowLen = sw * 2.1;
    final arm = _ringR * 2 + _clipH + _ch * 0.55;

    final pts = <_Pt>[];
    final links = <_Link>[];

    int add(double x, double y, double w) {
      pts.add(_Pt(x: x, y: y, px: x, py: y, w: w));
      return pts.length - 1;
    }

    (List<int>, double) strand(int from, int to, int n, double slack) {
      final a = pts[from];
      final b = pts[to];
      final dist = math.sqrt((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y));
      final rest = (dist * slack) / n;
      final ids = <int>[from];
      for (int i = 1; i < n; i++) {
        ids.add(add(
          a.x + ((b.x - a.x) * i) / n,
          a.y + ((b.y - a.y) * i) / n,
          1.0,
        ));
      }
      ids.add(to);
      for (int i = 0; i < n; i++) {
        links.add(_Link(ids[i], ids[i + 1], rest));
      }
      return (ids, rest);
    }

    final cx = width / 2;
    final spread = math.min(width * 0.22, _cw * 0.52);
    final topY = -sw * 1.4;
    final bY = math.max(
      height * 0.12,
      math.min(height * 0.26, height - (lowLen + _ringR * 2 + _clipH + _ch) - 20),
    );

    final aL = add(cx - spread, topY, 0);
    final iB = add(cx, bY, 1.4);
    final (leftIds, leftRest) = strand(aL, iB, _segments, 1.03);

    final aR = add(cx + spread, topY, 0);
    final (rightIds, _) = strand(aR, iB, _segments, 1.03);

    final iT = add(cx, bY + lowLen, 0.8);
    final (lowIds, _) = strand(iB, iT, 3, 1.0);

    final iC = add(cx, bY + lowLen + arm, 0.25);
    links.add(_Link(iT, iC, arm));

    _phys.pts = pts;
    _phys.links = links;
    _phys.left = leftIds;
    _phys.right = rightIds;
    _phys.low = lowIds;
    _phys.iB = iB;
    _phys.iT = iT;
    _phys.iC = iC;
    _phys.strandRest = leftRest;
    _phys.lowLen = lowLen;
    _phys.spinA = _spinTarget;
    _phys.spinV = 0;
    _phys.initialized = true;

    // Masuk dengan sedikit ayunan alami
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      for (int i = 0; i < 400; i++) {
        _integrate(pts, _step, _gravity, 0.98);
        _solve(pts, links, _iter);
      }
    } else {
      pts[iC].x += _cw * 0.42;
      pts[iC].px = pts[iC].x - 1.8;
      _phys.spinV = 4.2;
    }
  }

  static void _integrate(
    List<_Pt> pts,
    double dt,
    double gravity,
    double damping,
  ) {
    final gdt2 = gravity * dt * dt;
    for (final p in pts) {
      if (p.w == 0) continue;
      final vx = (p.x - p.px) * damping;
      final vy = (p.y - p.py) * damping;
      p.px = p.x;
      p.py = p.y;
      p.x += vx;
      p.y += vy + gdt2;
    }
  }

  static void _solve(List<_Pt> pts, List<_Link> links, int iterations) {
    for (int k = 0; k < iterations; k++) {
      for (final link in links) {
        final a = pts[link.i];
        final b = pts[link.j];
        final ws = a.w + b.w;
        if (ws == 0) continue;
        final dx = b.x - a.x;
        final dy = b.y - a.y;
        final d = math.sqrt(dx * dx + dy * dy);
        final safeD = d < 1e-6 ? 1e-6 : d;
        final f = (safeD - link.rest) / (safeD * ws);
        a.x += dx * f * a.w;
        a.y += dy * f * a.w;
        b.x -= dx * f * b.w;
        b.y -= dy * f * b.w;
      }
    }
  }

  void _onTick(Duration elapsed) {
    if (!_phys.initialized) return;
    final dtRaw = _lastElapsed == null
        ? 1 / 60
        : (elapsed - _lastElapsed!).inMicroseconds / 1e6;
    _lastElapsed = elapsed;

    _acc += math.min(0.05, math.max(0.0, dtRaw));
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    int steps = 0;
    while (_acc >= _step && steps < 8) {
      _acc -= _step;
      steps++;
      _time += _step;

      if (_dragging) {
        final tPt = _phys.pts[_phys.iT];
        tPt.px = tPt.x;
        tPt.py = tPt.y;
        tPt.x += (_dragTx - tPt.x) * 0.35;
        tPt.y += (_dragTy - tPt.y) * 0.35;
      }

      final cPt = _phys.pts[_phys.iC];
      if (!reduceMotion && !_dragging) {
        // Hembusan udara halus agar badge selalu terasa hidup
        cPt.x += (22 * math.sin(_time * 0.7) + 12 * math.sin(_time * 1.9)) *
            _step *
            _step;
      }

      _integrate(_phys.pts, _step, _gravity, 0.992);
      _solve(_phys.pts, _phys.links, _iter);

      final vx = (cPt.x - cPt.px) / _step;
      final drive =
          vx * 0.028 + (reduceMotion ? 0.0 : 0.55 * math.sin(_time * 0.5));
      _phys.spinV +=
          (-(_phys.spinA - _spinTarget) * 18.0 - _phys.spinV * 3.2 + drive) *
              _step;
      _phys.spinA += _phys.spinV * _step;
    }

    _phys.notify();
  }

  void _flip() {
    setState(() {
      _showBack = !_showBack;
      _spinTarget = _showBack ? math.pi : 0.0;
    });
  }

  void _startDrag(Offset localInSection) {
    if (!_phys.initialized) return;
    final tPt = _phys.pts[_phys.iT];
    _dragging = true;
    _dragMoved = false;
    _dragStartLocal = localInSection;
    _dragOx = tPt.x - localInSection.dx;
    _dragOy = tPt.y - localInSection.dy;
    _dragTx = tPt.x;
    _dragTy = tPt.y;
    tPt.w = 0;
  }

  void _updateDrag(Offset localInSection) {
    if (!_dragging) return;
    _dragTx = localInSection.dx + _dragOx;
    _dragTy = localInSection.dy + _dragOy;
    if ((localInSection - _dragStartLocal).distance > 6.0) {
      _dragMoved = true;
    }
  }

  void _endDrag() {
    if (!_dragging) return;
    if (!_dragMoved) {
      _flip();
    }
    _dragging = false;
    if (_phys.initialized) {
      _phys.pts[_phys.iT].w = 0.8;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _cw / 240.0;

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final W = constraints.maxWidth;
            final H = constraints.maxHeight;
            _ensureBuilt(W, H);

            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                // Subtle radial studio backdrop
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0, -0.35),
                        radius: 1.0,
                        colors: [
                          Colors.white,
                          const Color(0xFFEFF6FF).withValues(alpha: 0.7),
                          const Color(0xFFE2E8F0).withValues(alpha: 0.5),
                        ],
                      ),
                    ),
                  ),
                ),

                // Lanyard Straps + Buckle + Split Ring Canvas
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _phys,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _LanyardRopePainter(
                          phys: _phys,
                          strapWidth: _sw,
                          ringR: _ringR,
                          strapColor: widget.strapColor,
                          inkColor: widget.inkColor,
                          strapLabel: widget.strapLabel,
                        ),
                      );
                    },
                  ),
                ),

                // Interactive 3D Hanging Badge Card
                AnimatedBuilder(
                  animation: _phys,
                  builder: (context, _) {
                    if (!_phys.initialized) return const SizedBox.shrink();
                    final tPt = _phys.pts[_phys.iT];
                    final cPt = _phys.pts[_phys.iC];
                    final swing = math.atan2(cPt.x - tPt.x, cPt.y - tPt.y);
                    final spinA = _phys.spinA;
                    final cosA = math.cos(spinA);
                    final isFrontVisible = cosA >= 0;
                    final edgeDim = ((1.0 - cosA.abs()) * 0.42).clamp(0.0, 0.45);
                    final shinePos =
                        (math.sin(spinA) * 0.8 + swing * 0.9).clamp(-1.4, 1.4);

                    final left = tPt.x - _cw / 2;
                    final top = tPt.y + _ringR;

                    return Positioned(
                      left: left,
                      top: top,
                      width: _cw,
                      height: _ch + _ringR + _clipH,
                      child: Transform.rotate(
                        angle: -swing,
                        alignment: Alignment.topCenter,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _flip,
                          onPanStart: (details) {
                            final box =
                                context.findRenderObject() as RenderBox?;
                            if (box == null) return;
                            _startDrag(
                              box.globalToLocal(details.globalPosition),
                            );
                          },
                          onPanUpdate: (details) {
                            final box =
                                context.findRenderObject() as RenderBox?;
                            if (box == null) return;
                            _updateDrag(
                              box.globalToLocal(details.globalPosition),
                            );
                          },
                          onPanEnd: (_) => _endDrag(),
                          onPanCancel: _endDrag,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Metallic Badge Clip
                              Positioned(
                                top: 0,
                                left: (_cw - _cw * 0.085) / 2,
                                width: _cw * 0.085,
                                height: _clipH + _cw * 0.055,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(_cw * 0.025),
                                    gradient: const LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        Color(0xFFF8FAFC),
                                        Color(0xFF94A3B8),
                                        Color(0xFFCBD5E1),
                                        Color(0xFFF1F5F9),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.28),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1.5),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // 3D Rotated Card Body
                              Positioned(
                                left: 0,
                                right: 0,
                                top: _ringR + _clipH * 0.58,
                                height: _ch,
                                child: Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.00095)
                                    ..rotateY(spinA),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius:
                                          BorderRadius.circular(_cw * 0.065),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF0F172A)
                                              .withValues(alpha: 0.28),
                                          blurRadius: 28,
                                          spreadRadius: -8,
                                          offset: const Offset(0, 16),
                                        ),
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.12),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(_cw * 0.065),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          // Front or Back Face (mirrored back so text is readable)
                                          if (isFrontVisible)
                                            widget.front ??
                                                _buildDefaultFront(s)
                                          else
                                            Transform(
                                              alignment: Alignment.center,
                                              transform: Matrix4.identity()
                                                ..rotateY(math.pi),
                                              child: widget.back ??
                                                  _buildDefaultBack(s),
                                            ),

                                          // Punch Slot at top center
                                          Positioned(
                                            top: _cw * 0.048,
                                            left: (_cw - _cw * 0.20) / 2,
                                            width: _cw * 0.20,
                                            height: _cw * 0.036,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withValues(alpha: 0.26),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                            ),
                                          ),

                                          // Dynamic specular sheen + edge dimming
                                          IgnorePointer(
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment(
                                                      shinePos - 0.8, -0.5),
                                                  end: Alignment(
                                                      shinePos + 0.8, 0.5),
                                                  stops: const [0.35, 0.5, 0.65],
                                                  colors: [
                                                    Colors.transparent,
                                                    Colors.white.withValues(
                                                        alpha: 0.26),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (edgeDim > 0.01)
                                            IgnorePointer(
                                              child: ColoredBox(
                                                color: Colors.black.withValues(
                                                    alpha: edgeDim),
                                              ),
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
                    );
                  },
                ),

                // Bottom bar inside Lanyard Card Area: Hint (left) + Lengkapi Profil (right)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.84),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.pan_tool_alt_rounded,
                                size: 13,
                                color: Color(0xFF475569),
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Geser / tap',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (widget.onEditProfile != null)
                        Material(
                          color: const Color(0xFF0052CC),
                          borderRadius: BorderRadius.circular(999),
                          elevation: 0,
                          child: InkWell(
                            onTap: widget.onEditProfile,
                            borderRadius: BorderRadius.circular(999),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 7,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 13.5,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    widget.editProfileLabel,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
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

                // Flip Button top-right ("Show back" / "Show front")
                if (widget.flipButton)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.84),
                          child: InkWell(
                            onTap: _flip,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border:
                                    Border.all(color: const Color(0xFFCBD5E1)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.flip_camera_android_rounded,
                                    size: 14,
                                    color: widget.strapColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _showBack ? 'Show front' : 'Show back',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: widget.strapColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Sisi Depan Kartu Lanyard — Navy & Biru CodeNecromancer
  Widget _buildDefaultFront(double s) {
    final initial =
        widget.name.trim().isNotEmpty ? widget.name.trim()[0].toUpperCase() : 'D';
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)],
        ),
      ),
      child: Stack(
        children: [
          // Mandala geometric watermark
          Positioned(
            right: -65 * s,
            top: 70 * s,
            child: CustomPaint(
              size: Size(210 * s, 210 * s),
              painter: _MandalaPainter(
                color: const Color(0xFF60A5FA).withValues(alpha: 0.22),
              ),
            ),
          ),
          Positioned(
            left: -50 * s,
            bottom: -55 * s,
            child: CustomPaint(
              size: Size(155 * s, 155 * s),
              painter: _MandalaPainter(
                color: const Color(0xFF93C5FD).withValues(alpha: 0.16),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18 * s, 28 * s, 18 * s, 18 * s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 13.5 * s,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.1,
                  ),
                ),
                SizedBox(height: 3 * s),
                Text(
                  widget.subtitle,
                  style: TextStyle(
                    fontSize: 7.5 * s,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF93C5FD),
                    letterSpacing: 1.3,
                  ),
                ),
                const Spacer(),

                // Avatar Circle (menampilkan foto upload jika tersedia, fallback inisial)
                Container(
                  width: 58 * s,
                  height: 58 * s,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.65),
                      width: 2.2 * s,
                    ),
                  ),
                  child: (widget.avatarPath != null &&
                          widget.avatarPath!.trim().isNotEmpty)
                      ? ClipOval(
                          child: Image.file(
                            File(widget.avatarPath!),
                            width: 58 * s,
                            height: 58 * s,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Text(
                              initial,
                              style: TextStyle(
                                fontSize: 24 * s,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                      : Text(
                          initial,
                          style: TextStyle(
                            fontSize: 24 * s,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                ),
                SizedBox(height: 10 * s),
                Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18 * s,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 3 * s),
                Text(
                  widget.role.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8.5 * s,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFBFDBFE),
                    letterSpacing: 1.1,
                  ),
                ),
                if (widget.description != null &&
                    widget.description!.trim().isNotEmpty) ...[
                  SizedBox(height: 6 * s),
                  Text(
                    widget.description!.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8.5 * s,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.82),
                      height: 1.3,
                    ),
                  ),
                ],
                SizedBox(height: 10 * s),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10 * s,
                    vertical: 5 * s,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF60A5FA).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 12 * s,
                        color: const Color(0xFF34D399),
                      ),
                      SizedBox(width: 5 * s),
                      Text(
                        widget.memberId,
                        style: TextStyle(
                          fontSize: 9 * s,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Sisi Belakang Kartu Lanyard — Putih Bersih + Footer Navy Melengkung
  Widget _buildDefaultBack(double s) {
    return Container(
      color: widget.cardColor,
      child: Stack(
        children: [
          Positioned(
            right: -35 * s,
            top: 24 * s,
            child: CustomPaint(
              size: Size(130 * s, 130 * s),
              painter: _MandalaPainter(
                color: widget.inkColor.withValues(alpha: 0.22),
              ),
            ),
          ),
          // Navy bottom curved section (terinspirasi defaultBack)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _ch * 0.40,
            child: ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(36 * s),
              ),
              child: Container(
                color: widget.strapColor,
                child: Stack(
                  children: [
                    Positioned(
                      left: -25 * s,
                      top: -35 * s,
                      child: CustomPaint(
                        size: Size(180 * s, 180 * s),
                        painter: _MandalaPainter(
                          color: const Color(0xFF60A5FA).withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(16 * s),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'AST SECURITY CLEARANCE',
                            style: TextStyle(
                              fontSize: 7.5 * s,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF93C5FD),
                              letterSpacing: 1.2,
                            ),
                          ),
                          SizedBox(height: 4 * s),
                          Text(
                            'CodeNecromancer IP Vault',
                            style: TextStyle(
                              fontSize: 12 * s,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18 * s, 32 * s, 18 * s, 18 * s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_rounded,
                  size: 22 * s,
                  color: widget.inkColor,
                ),
                SizedBox(height: 8 * s),
                Container(
                  width: 18 * s,
                  height: 2.2 * s,
                  color: widget.strapColor,
                ),
                SizedBox(height: 8 * s),
                Text(
                  widget.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15 * s,
                    fontWeight: FontWeight.w900,
                    color: widget.strapColor,
                  ),
                ),
                SizedBox(height: 3 * s),
                Text(
                  widget.role.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8 * s,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF64748B),
                    letterSpacing: 1.1,
                  ),
                ),
                SizedBox(height: 12 * s),
                Text(
                  widget.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10 * s,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                  ),
                ),
                SizedBox(height: 4 * s),
                Text(
                  'ID: ${widget.memberId}',
                  style: TextStyle(
                    fontSize: 9.5 * s,
                    fontWeight: FontWeight.w700,
                    color: widget.inkColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pt {
  double x;
  double y;
  double px;
  double py;
  double w;

  _Pt({
    required this.x,
    required this.y,
    required this.px,
    required this.py,
    required this.w,
  });
}

class _Link {
  final int i;
  final int j;
  final double rest;

  const _Link(this.i, this.j, this.rest);
}

class _LanyardPhysics extends ChangeNotifier {
  bool initialized = false;
  double width = 0;
  double height = 0;

  List<_Pt> pts = const [];
  List<_Link> links = const [];
  List<int> left = const [];
  List<int> right = const [];
  List<int> low = const [];

  int iB = 0;
  int iT = 0;
  int iC = 0;
  double strandRest = 1;
  double lowLen = 1;

  double spinA = 0;
  double spinV = 0;

  void notify() => notifyListeners();
}

class _LanyardRopePainter extends CustomPainter {
  final _LanyardPhysics phys;
  final double strapWidth;
  final double ringR;
  final Color strapColor;
  final Color inkColor;
  final String strapLabel;

  const _LanyardRopePainter({
    required this.phys,
    required this.strapWidth,
    required this.ringR,
    required this.strapColor,
    required this.inkColor,
    required this.strapLabel,
  });

  void _drawRibbon(
    Canvas canvas,
    List<int> ids,
    double width,
    double lightDir, {
    required bool patterned,
  }) {
    final pts = phys.pts;
    final basePaint = Paint()..color = strapColor;
    final edgePaint = Paint()
      ..color = inkColor.withValues(alpha: 0.42)
      ..strokeWidth = 1.0;

    for (int i = 0; i < ids.length - 1; i++) {
      final a = pts[ids[i]];
      final b = pts[ids[i + 1]];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-4) continue;
      final angle = math.atan2(dy, dx);
      final nx = dy / len;

      canvas.save();
      canvas.translate(a.x, a.y);
      canvas.rotate(angle);

      final rect = Rect.fromLTWH(-0.6, -width / 2, len + 1.2, width);
      canvas.drawRect(rect, basePaint);

      // Woven edges
      canvas.drawLine(
        Offset(0, -width / 2 + 1.6),
        Offset(len, -width / 2 + 1.6),
        edgePaint,
      );
      canvas.drawLine(
        Offset(0, width / 2 - 1.6),
        Offset(len, width / 2 - 1.6),
        edgePaint,
      );

      // Subtle patterned dashes along the strap
      if (patterned && i % 2 == 0) {
        final dotPaint = Paint()
          ..color = inkColor.withValues(alpha: 0.65)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(Offset(len * 0.5, 0), 1.6, dotPaint);
      }

      // Directional 3D shading
      final shade = 0.22 * (1.0 - math.max(0.0, nx * lightDir));
      if (shade > 0.01) {
        canvas.drawRect(
          rect,
          Paint()..color = Colors.black.withValues(alpha: shade),
        );
      }

      canvas.restore();
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (!phys.initialized) return;

    // 1. Two upper straps + lower short strap
    _drawRibbon(canvas, phys.left, strapWidth, -1, patterned: true);
    _drawRibbon(canvas, phys.right, strapWidth, 1, patterned: true);
    _drawRibbon(canvas, phys.low, strapWidth * 0.78, 0, patterned: false);

    // 2. Side-release metallic buckle
    final bPt = phys.pts[phys.iB];
    final tPt = phys.pts[phys.iT];
    final ang = math.atan2(tPt.x - bPt.x, tPt.y - bPt.y);
    final u = strapWidth / 20.0;

    canvas.save();
    canvas.translate(bPt.x, bPt.y);
    canvas.rotate(-ang);

    final metalShader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: const [
        Color(0xFFF8FAFC),
        Color(0xFF94A3B8),
        Color(0xFF64748B),
        Color(0xFFE2E8F0),
      ],
    ).createShader(Rect.fromLTWH(-16 * u, -14 * u, 32 * u, 30 * u));

    final metalPaint = Paint()..shader = metalShader;

    // Top buckle housing
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-15 * u, -14 * u, 30 * u, 17 * u),
        Radius.circular(3 * u),
      ),
      metalPaint,
    );
    // Lower clip housing
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(-11 * u, 1 * u, 22 * u, 15 * u),
        topLeft: Radius.circular(2 * u),
        topRight: Radius.circular(2 * u),
        bottomLeft: Radius.circular(6 * u),
        bottomRight: Radius.circular(6 * u),
      ),
      metalPaint,
    );
    // Dark recessed slots
    final slotPaint = Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.65);
    canvas.drawRect(Rect.fromLTWH(-10 * u, -9 * u, 20 * u, 2.2 * u), slotPaint);
    canvas.drawRect(Rect.fromLTWH(-5 * u, 6 * u, 10 * u, 3 * u), slotPaint);
    // Specular edge
    canvas.drawLine(
      Offset(-13 * u, -12.5 * u),
      Offset(13 * u, -12.5 * u),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 0.8 * u,
    );
    canvas.restore();

    // 3. Split ring at T
    final ringCenter = Offset(tPt.x, tPt.y + ringR * 0.8);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, ringR * 0.36)
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF8FAFC),
          Color(0xFF94A3B8),
          Color(0xFF64748B),
          Color(0xFFE2E8F0),
        ],
      ).createShader(Rect.fromCircle(center: ringCenter, radius: ringR));
    canvas.drawCircle(ringCenter, ringR, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _LanyardRopePainter oldDelegate) => true;
}

class _MandalaPainter extends CustomPainter {
  final Color color;
  const _MandalaPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy) * 0.92;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r * 0.018);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(cx, cy);

    for (final k in const [1.0, 0.9, 0.62, 0.26]) {
      canvas.drawCircle(Offset.zero, r * k, stroke);
    }

    for (int i = 0; i < 16; i++) {
      canvas.save();
      canvas.rotate((i / 16) * math.pi * 2);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -r * 0.76),
          width: r * 0.14,
          height: r * 0.26,
        ),
        stroke,
      );
      canvas.rotate(math.pi / 16);
      canvas.drawCircle(Offset(0, -r * 0.95), r * 0.02, fill);
      canvas.restore();
    }

    for (int i = 0; i < 8; i++) {
      canvas.save();
      canvas.rotate((i / 8) * math.pi * 2);
      final petal = Path()
        ..moveTo(0, -r * 0.26)
        ..cubicTo(r * 0.12, -r * 0.4, r * 0.1, -r * 0.52, 0, -r * 0.6)
        ..cubicTo(-r * 0.1, -r * 0.52, -r * 0.12, -r * 0.4, 0, -r * 0.26);
      canvas.drawPath(petal, stroke);
      canvas.restore();
    }

    canvas.drawCircle(Offset.zero, r * 0.07, fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MandalaPainter oldDelegate) =>
      oldDelegate.color != color;
}
