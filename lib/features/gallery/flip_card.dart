// flip_card.dart – tappable card that flips on tap to reveal a back face

import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'card_target.dart';
import 'constants.dart';

class FlipCard extends StatefulWidget {
  final String src;
  final int index;
  final CardTarget target;

  const FlipCard({
    super.key,
    required this.src,
    required this.index,
    required this.target,
  });

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  bool _isFront = true;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_isFront) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }
    setState(() => _isFront = !_isFront);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.target;

    return AnimatedBuilder(
      animation: _flipAnimation,
      builder: (context, _) {
        final flipAngle = _flipAnimation.value * pi;
        final isShowingFront = flipAngle < pi / 2;

        // Perspective matrix for 3-D effect
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.001) // perspective
          ..rotateY(flipAngle);

        // When showing back face, flip it 180° so text reads correctly
        final backMatrix = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(flipAngle - pi);

        return Transform(
          // Position card relative to the Stack's centre
          transform: Matrix4.identity()
            ..translateByDouble(t.x, t.y, 0, 1)
            ..rotateZ(t.rotation * pi / 180)
            ..scaleByDouble(t.scale, t.scale, 1, 1),
          alignment: Alignment.center,
          child: Opacity(
            opacity: t.opacity.clamp(0.0, 1.0),
            child: GestureDetector(
              onTap: _handleTap,
              child: SizedBox(
                width: kImgWidth,
                height: kImgHeight,
                child: Transform(
                  transform: isShowingFront ? matrix : backMatrix,
                  alignment: Alignment.center,
                  child: isShowingFront ? _buildFront() : _buildBack(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFront() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: widget.src,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(color: Colors.grey[300]),
            errorWidget: (context, url, err) => Container(color: Colors.grey[400]),
          ),
          Container(color: Colors.black.withValues(alpha: 0.1)),
        ],
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF374151)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'VIEW',
            style: TextStyle(
              fontSize: 7,
              fontWeight: FontWeight.bold,
              color: Colors.blue[300],
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Details',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
