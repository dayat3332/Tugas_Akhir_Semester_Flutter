import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Data statistik yang ditampilkan pada kartu morph.
class ReadingStat {
  final String value;
  final String label;

  /// Jika true, hanya tampil di tampilan awal (dark face).
  final bool restOnly;

  const ReadingStat({
    required this.value,
    required this.label,
    this.restOnly = false,
  });
}

/// Data scene/gambar untuk carousel di dalam kartu morph.
class ReadingScene {
  final String imageUrl;
  final String caption;
  final List<Color> fallbackGradient;
  final IconData fallbackIcon;

  const ReadingScene({
    required this.imageUrl,
    required this.caption,
    this.fallbackGradient = const [Color(0xFF0F172A), Color(0xFF1E3A8A)],
    this.fallbackIcon = Icons.code_rounded,
  });
}

/// Reading Morph Card — versi Native Flutter dari komponen React ReadingMorphCard.
///
/// - Mode Tertutup (Dark Face): gambar full-bleed dengan scrim gelap, judul & author
///   di kiri atas, tombol frosted glass di kanan atas, 4 statistik di bagian bawah.
/// - Mode Terbuka (Light Face): tap kartu (atau hover di desktop) akan memicu animasi
///   critically damped spring. Gambar mengecil ke frame melengkung di atas dan menjadi
///   carousel interaktif, judul & author bergeser ke bawah sambil membesar, deskripsi
///   muncul, 3 statistik merapat ke kiri bawah, dan tombol berpindah ke kanan bawah
///   dengan tampilan solid terang.
/// - Menggunakan teknik dual-ink clipping di batas bawah frame agar teks & tombol
///   tetap kontras tajam saat melintasi batas gambar dan permukaan kartu putih.
class ReadingMorphCard extends StatefulWidget {
  final String title;
  final String author;
  final String synopsis;
  final List<ReadingStat> stats;
  final List<ReadingScene> scenes;
  final String actionLabel;
  final VoidCallback? onActionPressed;
  final bool? open;
  final double height;

  const ReadingMorphCard({
    super.key,
    required this.title,
    required this.author,
    required this.synopsis,
    required this.stats,
    required this.scenes,
    this.actionLabel = 'Inspect IP',
    this.onActionPressed,
    this.open,
    this.height = 460,
  });

  @override
  State<ReadingMorphCard> createState() => _ReadingMorphCardState();
}

class _ReadingMorphCardState extends State<ReadingMorphCard>
    with TickerProviderStateMixin {
  static const double _rOut = 22;
  static const double _inset = 7;
  static const double _rIn = _rOut - _inset;
  static const double _omega = 6.0;

  late final AnimationController _morphController;
  late final PageController _pageController;

  bool _isHovered = false;
  bool _isTapped = false;
  int _currentScene = 0;

  bool get _isOpen => widget.open ?? (_isHovered || _isTapped);

  @override
  void initState() {
    super.initState();
    _morphController = AnimationController.unbounded(
      vsync: this,
      value: _isOpen ? 1.0 : 0.0,
    );
    _pageController = PageController(initialPage: 0);
  }

  @override
  void didUpdateWidget(covariant ReadingMorphCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      _animateMorph(_isOpen ? 1.0 : 0.0);
    }
  }

  @override
  void dispose() {
    _morphController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _animateMorph(double target) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _morphController.value = target;
      return;
    }

    // Critically damped spring: stiffness = omega^2 (36), damping = 2 * omega (12)
    const spring = SpringDescription(
      mass: 1.0,
      stiffness: _omega * _omega,
      damping: 2.0 * _omega,
    );
    final simulation = SpringSimulation(
      spring,
      _morphController.value,
      target,
      _morphController.velocity,
    );
    _morphController.animateWith(simulation);
  }

  void _setHovered(bool value) {
    if (_isHovered == value) return;
    setState(() => _isHovered = value);
    _animateMorph(_isOpen ? 1.0 : 0.0);
  }

  void _toggleTap() {
    setState(() => _isTapped = !_isTapped);
    _animateMorph(_isOpen ? 1.0 : 0.0);
  }

  void _goScene(int delta) {
    final total = widget.scenes.length;
    if (total <= 1) return;
    final next = (_currentScene + delta) % total;
    final target = next < 0 ? next + total : next;
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  void _goToScene(int index) {
    if (index < 0 || index >= widget.scenes.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  // ---- Motion helpers (port dari React ReadingMorphCard) --------------------
  static double _clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static double _seg(double x, double a, double b) {
    final t = _clamp01((x - a) / (b - a));
    return t * t * (3 - 2 * t);
  }

  static double _lead(double p, double k) =>
      1.0 - math.pow(1.0 - _clamp01(p), k).toDouble();

  static Rect _lerpRect(Rect a, Rect b, double t) {
    return Rect.fromLTWH(
      _lerp(a.left, b.left, t),
      _lerp(a.top, b.top, t),
      _lerp(a.width, b.width, t),
      _lerp(a.height, b.height, t),
    );
  }

  /// Menghitung batas pemotongan dual-ink berdasarkan tepi bawah frame `fb`.
  /// Mengembalikan (lightBottomCut, darkTopCut).
  static (double, double) _inkCut(double y, double h, double fb) {
    final cut = (fb - y).clamp(0.0, h);
    return (h - cut, cut);
  }

  @override
  Widget build(BuildContext context) {
    final scenes = widget.scenes;
    final stats = widget.stats;
    final shownStats = stats.where((s) => !s.restOnly).toList();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: GestureDetector(
        onTap: _toggleTap,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(_rOut),
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.06),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 34,
                spreadRadius: -14,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_rOut),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cardW = constraints.maxWidth;
                final cardH = constraints.maxHeight;
                final isNarrow = cardW < 350;

                // ---- Precompute geometry untuk Face A (Dark) & Face B (Light) ----
                // 1. Frame gambar
                final frameA = Rect.fromLTWH(-1, -1, cardW + 2, cardH + 2);
                final frameBH = (cardH * 0.45).clamp(135.0, cardH - 220.0);
                final frameB = Rect.fromLTWH(
                  _inset,
                  _inset,
                  cardW - _inset * 2,
                  frameBH,
                );

                // 2. Tombol Aksi (Pill Button)
                final btnWidth = isNarrow ? 104.0 : 118.0;
                const btnHeightA = 36.0;
                const btnHeightB = 40.0;
                final btnA = Rect.fromLTWH(
                  cardW - 20 - btnWidth,
                  20,
                  btnWidth,
                  btnHeightA,
                );
                final btnB = isNarrow
                    ? Rect.fromLTWH(
                        18,
                        cardH - 16 - btnHeightB,
                        cardW - 36,
                        btnHeightB,
                      )
                    : Rect.fromLTWH(
                        cardW - 18 - btnWidth,
                        cardH - 18 - btnHeightB,
                        btnWidth,
                        btnHeightB,
                      );

                // 3. Judul & Author
                const padAX = 20.0;
                final titleAW = (btnA.left - padAX - 12).clamp(110.0, cardW);
                final titleA = Rect.fromLTWH(padAX, 20, titleAW, 30);
                final authorA = Rect.fromLTWH(padAX, 51, titleAW, 19);

                const padBX = 18.0;
                final titleBW = cardW - padBX * 2;
                final titleBY = frameB.bottom + 14;
                final titleB = Rect.fromLTWH(padBX, titleBY, titleBW, 34);
                final authorB = Rect.fromLTWH(padBX, titleBY + 34, titleBW, 20);

                // 4. Synopsis (hanya tampil di Face B)
                final synTop = authorB.bottom + 10;
                final synRect = Rect.fromLTWH(padBX, synTop, titleBW, 60);

                // 5. Statistik (4 di Face A, 3 di Face B)
                const statH = 38.0;
                final statAY = cardH - 20 - statH;
                final statCountA = stats.length;
                final statAreaAW = cardW - padAX * 2;
                final statSlotAW =
                    statCountA > 0 ? statAreaAW / statCountA : statAreaAW;

                final statBY = isNarrow
                    ? btnB.top - 12 - statH
                    : cardH - 18 - statH;
                final statAreaBW = isNarrow
                    ? cardW - padBX * 2
                    : (btnB.left - padBX - 12).clamp(120.0, cardW);
                final statCountB = math.max(shownStats.length, 1);
                final statSlotBW = statAreaBW / statCountB;

                final statPairs = <(Rect, Rect)>[];
                int bi = 0;
                for (int i = 0; i < stats.length; i++) {
                  final rectA = Rect.fromLTWH(
                    padAX + i * statSlotAW + (i == 0 ? 0 : 8),
                    statAY,
                    (statSlotAW - (i == 0 ? 4 : 10)).clamp(48.0, 200.0),
                    statH,
                  );
                  if (stats[i].restOnly) {
                    final prevIdx = math.max(bi - 1, 0);
                    final rectB = Rect.fromLTWH(
                      padBX + (prevIdx + 1) * statSlotBW,
                      statBY,
                      statSlotBW.clamp(56.0, 140.0),
                      statH,
                    );
                    statPairs.add((rectA, rectB));
                  } else {
                    final rectB = Rect.fromLTWH(
                      padBX + bi * statSlotBW,
                      statBY,
                      (statSlotBW - 6).clamp(52.0, 140.0),
                      statH,
                    );
                    bi++;
                    statPairs.add((rectA, rectB));
                  }
                }

                return AnimatedBuilder(
                  animation: _morphController,
                  builder: (context, _) {
                    final rawM = _clamp01(_morphController.value);
                    final m = _seg(rawM, 0, 1);
                    final mf = _lead(m, 1.5);
                    final mt = _lead(m, 2.4);
                    final mb = _lead(m, 3.0);

                    final f = _lerpRect(frameA, frameB, mf);
                    final fb = f.bottom;
                    final frameRadius = _lerp(_rOut + 1, _rIn, mf);
                    final scrimOpacity = 1.0 - _seg(m, 0, 0.5);
                    final ctlOpacity = _seg(m, 0.85, 1.0);
                    final synOpacity = _seg(m, 0.80, 1.0);
                    final divOpacity = 1.0 - _seg(m, 0, 0.2);

                    final tRect = _lerpRect(titleA, titleB, mt);
                    final aRect = _lerpRect(authorA, authorB, mt);
                    final bRect = _lerpRect(btnA, btnB, mb);
                    final titleSize = _lerp(21.0, 24.5, mt);

                    return Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        // 1. Frame Gambar + Carousel + Scrim + Controls
                        Positioned(
                          left: f.left,
                          top: f.top,
                          width: f.width,
                          height: f.height,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(frameRadius),
                            child: ColoredBox(
                              color: const Color(0xFF14161A),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  // Carousel Pages
                                  PageView.builder(
                                    controller: _pageController,
                                    physics: ctlOpacity > 0.5
                                        ? const BouncingScrollPhysics()
                                        : const NeverScrollableScrollPhysics(),
                                    itemCount: scenes.length,
                                    onPageChanged: (idx) {
                                      setState(() => _currentScene = idx);
                                    },
                                    itemBuilder: (context, idx) {
                                      return _SceneSlide(scene: scenes[idx]);
                                    },
                                  ),

                                  // Gradient Scrim (hilang saat terbuka)
                                  IgnorePointer(
                                    child: Opacity(
                                      opacity: scrimOpacity,
                                      child: const DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            stops: [0.0, 0.34, 0.60, 1.0],
                                            colors: [
                                              Color(0xA60A0C0E),
                                              Color(0x000A0C0E),
                                              Color(0x000A0C0E),
                                              Color(0xCC080A0C),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Hint kecil "Tap untuk detail" di dark face
                                  if (scrimOpacity > 0.25)
                                    Positioned(
                                      right: 16,
                                      bottom: statH + 28,
                                      child: IgnorePointer(
                                        child: Opacity(
                                          opacity: scrimOpacity * 0.8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.35),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.22),
                                              ),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.touch_app_rounded,
                                                  size: 12,
                                                  color: Colors.white70,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Tap preview',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: Colors.white70,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                  // Carousel Controls (panah & dots saat terbuka)
                                  if (scenes.length > 1)
                                    IgnorePointer(
                                      ignoring: ctlOpacity < 0.6,
                                      child: Opacity(
                                        opacity: ctlOpacity,
                                        child: Stack(
                                          children: [
                                            Align(
                                              alignment: Alignment.centerLeft,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                    left: 10),
                                                child: _CarouselArrowButton(
                                                  icon: Icons
                                                      .chevron_left_rounded,
                                                  onTap: () => _goScene(-1),
                                                ),
                                              ),
                                            ),
                                            Align(
                                              alignment: Alignment.centerRight,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 10),
                                                child: _CarouselArrowButton(
                                                  icon: Icons
                                                      .chevron_right_rounded,
                                                  onTap: () => _goScene(1),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              bottom: 10,
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: List.generate(
                                                  scenes.length,
                                                  (j) => GestureDetector(
                                                    onTap: () => _goToScene(j),
                                                    behavior: HitTestBehavior
                                                        .opaque,
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              4),
                                                      child: AnimatedContainer(
                                                        duration:
                                                            const Duration(
                                                                milliseconds:
                                                                    220),
                                                        width: j ==
                                                                _currentScene
                                                            ? 16
                                                            : 6,
                                                        height: 6,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: j ==
                                                                  _currentScene
                                                              ? Colors.white
                                                              : Colors.white
                                                                  .withValues(
                                                                      alpha:
                                                                          0.45),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      999),
                                                        ),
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
                                ],
                              ),
                            ),
                          ),
                        ),

                        // 2. Synopsis (fade in + slide up di Face B)
                        Positioned(
                          left: synRect.left,
                          top: synRect.top + (1.0 - synOpacity) * 8.0,
                          width: synRect.width,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: synOpacity,
                              child: Text(
                                widget.synopsis,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.8,
                                  height: 1.45,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 3. Title (Dual-Ink Clipped)
                        Positioned(
                          left: tRect.left,
                          top: tRect.top,
                          width: tRect.width,
                          height: tRect.height,
                          child: _DualInkBox(
                            boxTop: tRect.top,
                            boxHeight: tRect.height,
                            frameBottom: fb,
                            lightChild: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: titleSize,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                height: 1.18,
                                color: const Color(0xFFF6F4F0),
                              ),
                            ),
                            darkChild: Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: titleSize,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.4,
                                height: 1.18,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ),

                        // 4. Author (Dual-Ink Clipped)
                        Positioned(
                          left: aRect.left,
                          top: aRect.top,
                          width: aRect.width,
                          height: aRect.height,
                          child: _DualInkBox(
                            boxTop: aRect.top,
                            boxHeight: aRect.height,
                            frameBottom: fb,
                            lightChild: Text(
                              widget.author,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFFF6F4F0)
                                    .withValues(alpha: 0.78),
                              ),
                            ),
                            darkChild: const Text(
                              '',
                              style: TextStyle(fontSize: 13),
                            ),
                            darkChildOverride: Text(
                              widget.author,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),

                        // 5. Vertical Dividers (hanya di Face A)
                        for (int i = 1; i < stats.length; i++)
                          Positioned(
                            left: padAX + i * statSlotAW,
                            top: statAY + 3,
                            width: 1,
                            height: statH - 6,
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: divOpacity,
                                child: ColoredBox(
                                  color: Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                            ),
                          ),

                        // 6. Stats (Dual-Ink Clipped)
                        for (int i = 0; i < stats.length; i++)
                          Builder(
                            builder: (_) {
                              final r = _lerpRect(
                                statPairs[i].$1,
                                statPairs[i].$2,
                                m,
                              );
                              final statOpacity = stats[i].restOnly
                                  ? 1.0 - _seg(m, 0, 0.25)
                                  : 1.0;
                              return Positioned(
                                left: r.left,
                                top: r.top,
                                width: r.width,
                                height: r.height,
                                child: IgnorePointer(
                                  child: Opacity(
                                    opacity: statOpacity,
                                    child: _DualInkBox(
                                      boxTop: r.top,
                                      boxHeight: r.height,
                                      frameBottom: fb,
                                      lightChild: _StatColumn(
                                        value: stats[i].value,
                                        label: stats[i].label,
                                        valueColor: const Color(0xFFF6F4F0),
                                        labelColor: const Color(0xFFF6F4F0)
                                            .withValues(alpha: 0.65),
                                      ),
                                      darkChild: _StatColumn(
                                        value: stats[i].value,
                                        label: stats[i].label,
                                        valueColor: const Color(0xFF0F172A),
                                        labelColor: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),

                        // 7. Action Pill Button (Frosted Glass -> Solid Raised)
                        Builder(
                          builder: (_) {
                            final (_, darkTopCut) =
                                _inkCut(bRect.top, bRect.height, fb);
                            final solidProgress =
                                (darkTopCut / math.max(bRect.height, 1.0))
                                    .clamp(0.0, 1.0);
                            return Positioned(
                              left: bRect.left,
                              top: bRect.top,
                              width: bRect.width,
                              height: bRect.height,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.22 * solidProgress,
                                      ),
                                      blurRadius: 18,
                                      spreadRadius: -6,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: GestureDetector(
                                  onTap: widget.onActionPressed,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: _DualInkBox(
                                      boxTop: bRect.top,
                                      boxHeight: bRect.height,
                                      frameBottom: fb,
                                      // Glass pill di atas gambar (Dark Face)
                                      lightChild: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 12,
                                          sigmaY: 12,
                                        ),
                                        child: Container(
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.36),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            widget.actionLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFFFBFAF8),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Raised solid pill di atas kartu putih (Light Face)
                                      darkChild: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFF2563EB),
                                              Color(0xFF1D4ED8),
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          widget.actionLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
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

class _DualInkBox extends StatelessWidget {
  final double boxTop;
  final double boxHeight;
  final double frameBottom;
  final Widget lightChild;
  final Widget darkChild;
  final Widget? darkChildOverride;

  const _DualInkBox({
    required this.boxTop,
    required this.boxHeight,
    required this.frameBottom,
    required this.lightChild,
    required this.darkChild,
    this.darkChildOverride,
  });

  @override
  Widget build(BuildContext context) {
    final cut = (frameBottom - boxTop).clamp(0.0, boxHeight);
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          clipper: _TopRegionClipper(cutY: cut),
          child: lightChild,
        ),
        ClipRect(
          clipper: _BottomRegionClipper(cutY: cut),
          child: darkChildOverride ?? darkChild,
        ),
      ],
    );
  }
}

class _TopRegionClipper extends CustomClipper<Rect> {
  final double cutY;
  const _TopRegionClipper({required this.cutY});

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-20, 0, size.width + 20, cutY);

  @override
  bool shouldReclip(covariant _TopRegionClipper oldClipper) =>
      oldClipper.cutY != cutY;
}

class _BottomRegionClipper extends CustomClipper<Rect> {
  final double cutY;
  const _BottomRegionClipper({required this.cutY});

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-20, cutY, size.width + 20, size.height);

  @override
  bool shouldReclip(covariant _BottomRegionClipper oldClipper) =>
      oldClipper.cutY != cutY;
}

class _StatColumn extends StatelessWidget {
  final String value;
  final String label;
  final Color valueColor;
  final Color labelColor;

  const _StatColumn({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            height: 1.15,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w500,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}

class _CarouselArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CarouselArrowButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFF141418).withValues(alpha: 0.36),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.36),
                width: 1,
              ),
            ),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _SceneSlide extends StatelessWidget {
  final ReadingScene scene;
  const _SceneSlide({required this.scene});

  Widget _buildFallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: scene.fallbackGradient,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -24,
            child: Icon(
              scene.fallbackIcon,
              size: 160,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  scene.fallbackIcon,
                  size: 40,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    scene.caption,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (scene.imageUrl.isEmpty) {
      return _buildFallback();
    }
    return Image.network(
      scene.imageUrl,
      fit: BoxFit.cover,
      alignment: const Alignment(0, 0.1),
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return _buildFallback();
      },
      errorBuilder: (context, error, stackTrace) => _buildFallback(),
    );
  }
}
