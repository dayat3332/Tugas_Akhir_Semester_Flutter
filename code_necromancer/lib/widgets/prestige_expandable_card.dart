import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Satu bagian konten di dalam [PrestigeExpandableCard] saat kartu dibuka.
class ExpandableCardSection {
  final String title;
  final String? body;
  final List<String> items;

  const ExpandableCardSection({
    required this.title,
    this.body,
    this.items = const <String>[],
  });
}

/// Konfigurasi tombol aksi utama pada footer kartu yang terbuka.
class ExpandableCardAction {
  final String label;
  final VoidCallback onPressed;
  final Color? backgroundColor;

  const ExpandableCardAction({
    required this.label,
    required this.onPressed,
    this.backgroundColor,
  });
}

/// Extracted Widget bergaya Prestige UI Expandable Card (konversi ke Flutter/Dart).
/// Menggunakan animasi Hero morphing dari posisi kartu ke dialog/bottom-sheet,
/// dukungan gestur tarik ke bawah (drag-to-dismiss) di layar ponsel,
/// serta animasi masuk bertahap (staggered fade + slide) pada isi & footer.
class PrestigeExpandableCard extends StatefulWidget {
  final String heroTag;
  final String? eyebrow;
  final String title;
  final List<String> meta;
  final String? summary;
  final List<ExpandableCardSection> sections;
  final Widget? leading;
  final Widget? trailingBadge;
  final Widget? extraChild;
  final String? footnote;
  final ExpandableCardAction? action;
  final ExpandableCardAction? secondaryAction;
  final String cue;

  const PrestigeExpandableCard({
    super.key,
    required this.heroTag,
    this.eyebrow,
    required this.title,
    this.meta = const <String>[],
    this.summary,
    this.sections = const <ExpandableCardSection>[],
    this.leading,
    this.trailingBadge,
    this.extraChild,
    this.footnote,
    this.action,
    this.secondaryAction,
    this.cue = 'Lihat detail',
  });

  @override
  State<PrestigeExpandableCard> createState() => _PrestigeExpandableCardState();
}

class _PrestigeExpandableCardState extends State<PrestigeExpandableCard> {
  static const Curve _easeOut = Cubic(0.16, 1.0, 0.3, 1.0);
  bool _isPressed = false;

  void _openExpandedCard() {
    final bool reduceMotion = MediaQuery.of(context).disableAnimations;
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.38),
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 380),
        reverseTransitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 280),
        pageBuilder: (
          BuildContext routeContext,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
        ) {
          return _PrestigeExpandedOverlay(
            card: widget,
            animation: animation,
            reduceMotion: reduceMotion,
          );
        },
        transitionsBuilder: (
          BuildContext routeContext,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: _easeOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: _openExpandedCard,
      child: AnimatedScale(
        scale: _isPressed ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: _easeOut,
        child: Hero(
          tag: widget.heroTag,
          flightShuttleBuilder: (
            BuildContext flightContext,
            Animation<double> animation,
            HeroFlightDirection flightDirection,
            BuildContext fromHeroContext,
            BuildContext toHeroContext,
          ) {
            return Material(
              color: Colors.transparent,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                ),
              ),
            );
          },
          child: Material(
            color: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isPressed
                      ? const Color(0xFFBFDBFE)
                      : const Color(0xFFE2E8F0),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: _isPressed ? 0.08 : 0.04,
                    ),
                    blurRadius: _isPressed ? 16 : 8,
                    offset: Offset(0, _isPressed ? 6 : 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (widget.leading != null) ...<Widget>[
                        widget.leading!,
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (widget.eyebrow != null &&
                                widget.eyebrow!.isNotEmpty)
                              Text(
                                widget.eyebrow!,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            if (widget.eyebrow != null &&
                                widget.eyebrow!.isNotEmpty)
                              const SizedBox(height: 3),
                            Text(
                              widget.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.2,
                                height: 1.25,
                              ),
                            ),
                            if (widget.meta.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 4),
                              _MetaRow(items: widget.meta),
                            ],
                          ],
                        ),
                      ),
                      if (widget.trailingBadge != null) ...<Widget>[
                        const SizedBox(width: 8),
                        widget.trailingBadge!,
                      ],
                    ],
                  ),
                  if (widget.summary != null &&
                      widget.summary!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      widget.summary!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        widget.cue,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      AnimatedSlide(
                        offset: _isPressed
                            ? const Offset(0.15, -0.15)
                            : Offset.zero,
                        duration: const Duration(milliseconds: 180),
                        curve: _easeOut,
                        child: const Icon(
                          Icons.north_east_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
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

class _MetaRow extends StatelessWidget {
  final List<String> items;

  const _MetaRow({required this.items});

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      if (i > 0) {
        children.add(
          Container(
            width: 3,
            height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: const BoxDecoration(
              color: Color(0xFF94A3B8),
              shape: BoxShape.circle,
            ),
          ),
        );
      }
      children.add(
        Text(
          items[i],
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: children,
    );
  }
}

class _PrestigeExpandedOverlay extends StatefulWidget {
  final PrestigeExpandableCard card;
  final Animation<double> animation;
  final bool reduceMotion;

  const _PrestigeExpandedOverlay({
    required this.card,
    required this.animation,
    required this.reduceMotion,
  });

  @override
  State<_PrestigeExpandedOverlay> createState() =>
      _PrestigeExpandedOverlayState();
}

class _PrestigeExpandedOverlayState extends State<_PrestigeExpandedOverlay> {
  static const Curve _easeOut = Cubic(0.16, 1.0, 0.3, 1.0);
  double _dragOffsetY = 0.0;

  void _close() {
    Navigator.of(context).maybePop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (widget.reduceMotion) return;
    final double next = _dragOffsetY + details.delta.dy;
    setState(() {
      _dragOffsetY = next < 0 ? 0.0 : next;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0.0;
    if (_dragOffsetY > 110.0 || velocity > 600.0) {
      _close();
    } else {
      setState(() => _dragOffsetY = 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final bool isPhone = screenSize.width < 640;
    final double maxHeight =
        isPhone ? screenSize.height * 0.86 : (screenSize.height * 0.82).clamp(320.0, 700.0);

    final Animation<double> bodyFade = CurvedAnimation(
      parent: widget.animation,
      curve: widget.reduceMotion
          ? Curves.linear
          : const Interval(0.25, 1.0, curve: _easeOut),
    );
    final Animation<Offset> bodySlide = Tween<Offset>(
      begin: widget.reduceMotion ? Offset.zero : const Offset(0.0, 0.04),
      end: Offset.zero,
    ).animate(bodyFade);

    final Animation<double> footerFade = CurvedAnimation(
      parent: widget.animation,
      curve: widget.reduceMotion
          ? Curves.linear
          : const Interval(0.40, 1.0, curve: _easeOut),
    );

    final BorderRadius panelRadius = isPhone
        ? const BorderRadius.vertical(top: Radius.circular(20))
        : BorderRadius.circular(16);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: Align(
        alignment: isPhone ? Alignment.bottomCenter : Alignment.center,
        child: Padding(
          padding: isPhone ? EdgeInsets.zero : const EdgeInsets.all(24),
          child: GestureDetector(
            onTap: () {}, // cegah tap dalam panel menutup dialog
            child: AnimatedContainer(
              duration: _dragOffsetY == 0.0
                  ? const Duration(milliseconds: 220)
                  : Duration.zero,
              curve: _easeOut,
              transform: Matrix4.translationValues(0.0, _dragOffsetY, 0.0),
              constraints: BoxConstraints(
                maxWidth: isPhone ? double.infinity : 580,
                maxHeight: maxHeight,
              ),
              child: Hero(
                tag: widget.card.heroTag,
                child: Material(
                  color: Colors.white,
                  borderRadius: panelRadius,
                  elevation: 16,
                  shadowColor: Colors.black.withValues(alpha: 0.25),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Header (juga berfungsi sebagai drag handle di layar ponsel)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: isPhone ? _onDragUpdate : null,
                        onVerticalDragEnd: isPhone ? _onDragEnd : null,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              if (isPhone)
                                Center(
                                  child: Container(
                                    width: 38,
                                    height: 4,
                                    margin: const EdgeInsets.only(bottom: 14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFCBD5E1),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  if (widget.card.leading != null) ...<Widget>[
                                    widget.card.leading!,
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        if (widget.card.eyebrow != null &&
                                            widget.card.eyebrow!.isNotEmpty)
                                          Text(
                                            widget.card.eyebrow!,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        if (widget.card.eyebrow != null &&
                                            widget.card.eyebrow!.isNotEmpty)
                                          const SizedBox(height: 4),
                                        Text(
                                          widget.card.title,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                        if (widget.card.meta.isNotEmpty) ...<Widget>[
                                          const SizedBox(height: 6),
                                          _MetaRow(items: widget.card.meta),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Tutup',
                                    onPressed: _close,
                                    style: IconButton.styleFrom(
                                      backgroundColor: const Color(0xFFF1F5F9),
                                      foregroundColor: AppColors.textSecondary,
                                      fixedSize: const Size(34, 34),
                                      padding: EdgeInsets.zero,
                                    ),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFE2E8F0)),

                      // Scrollable Body dengan staggered fade + slide
                      Flexible(
                        child: FadeTransition(
                          opacity: bodyFade,
                          child: SlideTransition(
                            position: bodySlide,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  for (int i = 0;
                                      i < widget.card.sections.length;
                                      i++) ...<Widget>[
                                    if (i > 0) const SizedBox(height: 18),
                                    _SectionBlock(
                                      section: widget.card.sections[i],
                                    ),
                                  ],
                                  if (widget.card.extraChild != null) ...<Widget>[
                                    if (widget.card.sections.isNotEmpty)
                                      const SizedBox(height: 18),
                                    widget.card.extraChild!,
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Footer (footnote + action button)
                      if (widget.card.footnote != null ||
                          widget.card.action != null ||
                          widget.card.secondaryAction != null) ...<Widget>[
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        FadeTransition(
                          opacity: footerFade,
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              child: Row(
                                children: <Widget>[
                                  if (widget.card.footnote != null)
                                    Expanded(
                                      child: Text(
                                        widget.card.footnote!,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textSecondary,
                                          fontFeatures: <FontFeature>[
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    const Spacer(),
                                  if (widget.card.secondaryAction != null) ...<Widget>[
                                    TextButton(
                                      onPressed: () {
                                        _close();
                                        widget.card.secondaryAction!
                                            .onPressed();
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            const Color(0xFFE11D48),
                                      ),
                                      child: Text(
                                        widget.card.secondaryAction!.label,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  if (widget.card.action != null)
                                    ElevatedButton(
                                      onPressed: () {
                                        _close();
                                        widget.card.action!.onPressed();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: widget
                                                .card.action!.backgroundColor ??
                                            AppColors.textPrimary,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      child: Text(
                                        widget.card.action!.label,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _SectionBlock extends StatelessWidget {
  final ExpandableCardSection section;

  const _SectionBlock({required this.section});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          section.title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        if (section.body != null && section.body!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            section.body!,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
        if (section.items.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          for (final String item in section.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    margin: const EdgeInsets.only(top: 9, right: 10),
                    width: 10,
                    height: 1.4,
                    color: const Color(0xFF94A3B8),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
