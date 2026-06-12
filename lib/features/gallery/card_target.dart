// card_target.dart – pure position calculation helpers

import 'dart:math';
import 'package:flutter/material.dart';

/// Holds the animated state of a single card.
class CardTarget {
  final double x;
  final double y;
  final double rotation; // degrees
  final double scale;
  final double opacity;

  const CardTarget({
    required this.x,
    required this.y,
    required this.rotation,
    required this.scale,
    required this.opacity,
  });

  /// Linear interpolation between two [CardTarget]s.
  CardTarget lerpTo(CardTarget other, double t) {
    return CardTarget(
      x: _lerp(x, other.x, t),
      y: _lerp(y, other.y, t),
      rotation: _lerp(rotation, other.rotation, t),
      scale: _lerp(scale, other.scale, t),
      opacity: _lerp(opacity, other.opacity, t),
    );
  }

  static double _lerp(double a, double b, double t) => a * (1 - t) + b * t;

  // ─── Phase positions ───────────────────────────────────────────────────────

  /// Random scattered position (pre-compute with a fixed Random seed).
  static CardTarget scatter(Random rng) {
    return CardTarget(
      x: (rng.nextDouble() - 0.5) * 1500,
      y: (rng.nextDouble() - 0.5) * 1000,
      rotation: (rng.nextDouble() - 0.5) * 180,
      scale: 0.6,
      opacity: 0.0,
    );
  }

  /// Evenly spaced horizontal line, centred at (0, 0).
  static CardTarget line(int index, int total) {
    const lineSpacing = 70.0;
    final lineTotalWidth = total * lineSpacing;
    final lineX = index * lineSpacing - lineTotalWidth / 2;
    return CardTarget(
      x: lineX,
      y: 0,
      rotation: 0,
      scale: 1.0,
      opacity: 1.0,
    );
  }

  /// Circular arrangement. Origin (0, 0) = container centre.
  static CardTarget circle(int index, int total, double radius) {
    final angleDeg = (index / total) * 360.0;
    final angleRad = angleDeg * pi / 180.0;
    return CardTarget(
      x: cos(angleRad) * radius,
      y: sin(angleRad) * radius,
      rotation: angleDeg + 90,
      scale: 1.0,
      opacity: 1.0,
    );
  }

  /// Rainbow-arc arrangement at the bottom. Origin (0, 0) = container centre.
  ///
  /// [scrollProgress] is 0–1 (maps to scroll 600–3000 for shuffle).
  /// [parallaxX] is ±100 px, driven by mouse/tilt.
  /// [containerSize] is the full widget size.
  static CardTarget arc(
    int index,
    int total,
    Size containerSize,
    double scrollProgress, // 0-1
    double parallaxX,
  ) {
    final w = containerSize.width;
    final h = containerSize.height;
    final isMobile = w < 768;

    final baseRadius = min(w, h * 1.5);
    final arcRadius = baseRadius * (isMobile ? 1.4 : 1.1);

    // The topmost point of the arc (apex) relative to container top
    final arcApexY = h * (isMobile ? 0.35 : 0.25);
    // Centre of the arc circle (below the apex by arcRadius)
    final arcCenterY = arcApexY + arcRadius;
    // Convert to coordinate origin = container centre
    final arcCenterYFromOrigin = arcCenterY - h / 2;

    final spreadAngle = isMobile ? 100.0 : 130.0;
    final startAngle = -90.0 - (spreadAngle / 2);
    final step = spreadAngle / (total - 1);

    final maxRotation = spreadAngle * 0.8;
    final boundedRotation = -scrollProgress * maxRotation;

    final currentArcAngle = startAngle + (index * step) + boundedRotation;
    final arcRad = currentArcAngle * pi / 180.0;

    final scale = isMobile ? 1.4 : 1.8;

    return CardTarget(
      x: cos(arcRad) * arcRadius + parallaxX,
      y: sin(arcRad) * arcRadius + arcCenterYFromOrigin,
      rotation: currentArcAngle + 90,
      scale: scale,
      opacity: 1.0,
    );
  }
}
