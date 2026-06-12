// gallery_page.dart
// Root widget: phase machine, scroll handling, smooth physics, card layout

import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'card_target.dart';
import 'constants.dart';
import 'flip_card.dart';

enum _Phase { scatter, line, circle, arc }

class IntroAnimation extends StatefulWidget {
  const IntroAnimation({super.key});

  @override
  State<IntroAnimation> createState() => _IntroAnimationState();
}

class _IntroAnimationState extends State<IntroAnimation>
    with TickerProviderStateMixin {
  // ─── Phase state ──────────────────────────────────────────────────────────
  _Phase _phase = _Phase.scatter;
  _Phase _prevPhase = _Phase.scatter;

  // Phase transition controller (scatter→line, line→circle)
  late AnimationController _transCtrl;
  late Animation<double> _transAnim;

  // ─── Scroll state ─────────────────────────────────────────────────────────
  double _virtualScroll = 0.0; // raw, 0–kMaxScroll

  // Smoothed values updated each ticker tick
  double _morphSmooth = 0.0; // 0→1 (circle→arc morph, scroll 0–600)
  double _shuffleSmooth = 0.0; // 0→1 (arc rotation, scroll 600–3000)
  double _parallaxSmooth = 0.0; // −100 → +100 px (mouse/tilt)
  double _parallaxTarget = 0.0;

  // ─── Container ───────────────────────────────────────────────────────────
  Size _size = Size.zero;
  final GlobalKey _containerKey = GlobalKey();

  // ─── Pre-computed scatter positions ──────────────────────────────────────
  late final List<CardTarget> _scatterPositions;

  // ─── Per-frame ticker ────────────────────────────────────────────────────
  late Ticker _ticker;
  Duration _lastTickTime = Duration.zero;

  @override
  void initState() {
    super.initState();

    // Fixed-seed scatter positions (deterministic)
    final rng = Random(42);
    _scatterPositions = List.generate(
      kTotalImages,
      (_) => CardTarget.scatter(rng),
    );

    // Phase transition animation (1.5 s ease-in-out)
    _transCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _transAnim = CurvedAnimation(parent: _transCtrl, curve: Curves.easeInOut);

    // Ticker for smooth physics each frame
    _ticker = createTicker(_onTick)..start();

    // Intro sequence
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _transitionTo(_Phase.line);
    });
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) _transitionTo(_Phase.circle);
    });
  }

  void _transitionTo(_Phase next) {
    setState(() {
      _prevPhase = _phase;
      _phase = next;
    });
    _transCtrl.forward(from: 0.0);
  }

  @override
  void dispose() {
    _transCtrl.dispose();
    _ticker.dispose();
    super.dispose();
  }

  // ─── Per-frame smooth update ──────────────────────────────────────────────
  void _onTick(Duration elapsed) {
    if (_lastTickTime == Duration.zero) {
      _lastTickTime = elapsed;
      return;
    }
    final dtMs = (elapsed - _lastTickTime).inMilliseconds.clamp(1, 100);
    _lastTickTime = elapsed;

    // Frame-rate-independent exponential smoothing (≈ spring stiffness 40, damping 20)
    final factor = 1.0 - pow(0.92, dtMs / 16.67).toDouble();

    final morphTarget = (_virtualScroll / 600.0).clamp(0.0, 1.0);
    final shuffleTarget = ((_virtualScroll - 600.0) / 2400.0).clamp(0.0, 1.0);

    _morphSmooth += (morphTarget - _morphSmooth) * factor;
    _shuffleSmooth += (shuffleTarget - _shuffleSmooth) * factor;
    _parallaxSmooth += (_parallaxTarget - _parallaxSmooth) * factor;

    setState(() {});
  }

  // ─── Scroll input ─────────────────────────────────────────────────────────
  void _updateScroll(double delta) {
    setState(() {
      _virtualScroll = (_virtualScroll + delta).clamp(0.0, kMaxScroll);
    });
  }

  // ─── Mouse parallax ───────────────────────────────────────────────────────
  void _updateParallax(Offset globalPos) {
    final box = _containerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(globalPos);
    final normalised = (local.dx / box.size.width) * 2.0 - 1.0;
    _parallaxTarget = normalised * 100.0;
  }

  // ─── Card target for given index ──────────────────────────────────────────
  CardTarget _computeTarget(int index) {
    if (_size == Size.zero) {
      return const CardTarget(x: 0, y: 0, rotation: 0, scale: 1, opacity: 0);
    }

    final transT = _transAnim.value;
    final minDim = min(_size.width, _size.height);
    final circleRadius = min(minDim * 0.35, 350.0);

    CardTarget current;

    switch (_phase) {
      case _Phase.scatter:
        current = _scatterPositions[index];
      case _Phase.line:
        final prev = _prevPhase == _Phase.scatter
            ? _scatterPositions[index]
            : CardTarget.line(index, kTotalImages);
        current = prev.lerpTo(CardTarget.line(index, kTotalImages), transT);
      case _Phase.circle:
        final prev = _prevPhase == _Phase.line
            ? CardTarget.line(index, kTotalImages)
            : CardTarget.circle(index, kTotalImages, circleRadius);
        current = prev.lerpTo(
          CardTarget.circle(index, kTotalImages, circleRadius),
          transT,
        );
      case _Phase.arc:
        current = CardTarget.circle(index, kTotalImages, circleRadius);
    }

    // Once in circle phase, blend toward arc using scroll morph
    if (_phase == _Phase.circle || _phase == _Phase.arc) {
      if (_morphSmooth > 0.001) {
        final arcTarget = CardTarget.arc(
          index,
          kTotalImages,
          _size,
          _shuffleSmooth,
          _parallaxSmooth,
        );
        final circleTarget = CardTarget.circle(
          index,
          kTotalImages,
          circleRadius,
        );
        current = circleTarget.lerpTo(arcTarget, _morphSmooth);
      }
    }

    return current;
  }

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final newSize = Size(constraints.maxWidth, constraints.maxHeight);
          if (_size != newSize) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _size = newSize);
            });
          }

          return Listener(
            // Web / desktop mouse-wheel scroll
            onPointerSignal: (event) {
              if (event is PointerScrollEvent) {
                _updateScroll(event.scrollDelta.dy);
              }
            },
            child: MouseRegion(
              // Desktop mouse parallax
              onHover: (event) => _updateParallax(event.position),
              child: GestureDetector(
                // Mobile drag-to-scroll
                onVerticalDragUpdate: (details) {
                  _updateScroll(-details.delta.dy * 2.0);
                },
                child: SizedBox.expand(
                  child: Stack(
                    key: _containerKey,
                    alignment: Alignment.center,
                    children: [
                      // ── Background ─────────────────────────────
                      Container(color: const Color(0xFFFAFAFA)),

                      // ── Cards ──────────────────────────────────
                      if (_size != Size.zero)
                        ...List.generate(kTotalImages, (i) {
                          return FlipCard(
                            key: ValueKey(i),
                            src: kImages[i],
                            index: i,
                            target: _computeTarget(i),
                          );
                        }),

                      // ── Intro text (fades out as morph progresses) ─
                      _buildIntroText(),

                      // ── Arc content (fades in when morph > 0.8) ───
                      _buildArcContent(),

                      // ── Scroll hint ────────────────────────────────
                      _buildScrollHint(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildIntroText() {
    final show = _phase == _Phase.circle && _morphSmooth < 0.5;
    final opacity = show ? (1.0 - _morphSmooth * 2.0).clamp(0.0, 1.0) : 0.0;

    return AnimatedOpacity(
      opacity: opacity,
      duration: const Duration(milliseconds: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'The future is built on AI.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: _size.width < 600 ? 22 : 36,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.5,
              color: const Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedOpacity(
            opacity: _phase == _Phase.circle ? 0.6 : 0.0,
            duration: const Duration(milliseconds: 800),
            child: const Text(
              'SCROLL TO EXPLORE',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 3.0,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArcContent() {
    final opacity = ((_morphSmooth - 0.8) / 0.2).clamp(0.0, 1.0);
    final yOffset = (1.0 - opacity) * 20.0;

    return Positioned(
      top: _size.height * 0.08,
      left: 16,
      right: 16,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, yOffset),
            child: Column(
              children: [
                Text(
                  'Explore Our Vision',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _size.width < 600 ? 28 : 44,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.0,
                    color: const Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Discover a world where technology meets creativity.\nScroll through our curated collection of innovations.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B7280),
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScrollHint() {
    // Show only when in arc phase and hasn't scrolled far yet
    if (_morphSmooth < 0.95 || _shuffleSmooth > 0.05) return const SizedBox();
    return Positioned(
      bottom: 24,
      child: AnimatedOpacity(
        opacity: 1.0,
        duration: const Duration(milliseconds: 500),
        child: const Text(
          '↑  Drag up to browse  ↑',
          style: TextStyle(
            fontSize: 11,
            color: Color(0xFF9CA3AF),
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }
}
