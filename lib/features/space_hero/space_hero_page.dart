import 'dart:math';
import 'dart:ui' show lerpDouble;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class SpaceHero extends StatefulWidget {
  const SpaceHero({super.key});
  @override
  State<SpaceHero> createState() => _SpaceHeroState();
}

class _SpaceHeroState extends State<SpaceHero> {
  final ScrollController _scroll = ScrollController();
  double _scrollY = 0;
  static const double sectionH = 1500.0;
  final List<bool> _vis = List.filled(8, false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    setState(() {
      _scrollY = _scroll.offset;
      for (int i = 0; i < _vis.length; i++) {
        if (_scrollY > sectionH + 400 + i * 130.0 && !_vis[i]) _vis[i] = true;
      }
    });
  }

  void _goToSchedule(double screenH) {
    _scroll.animateTo(sectionH + screenH,
        duration: const Duration(milliseconds: 800), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sp = (_scrollY / sectionH).clamp(0.0, 1.0);
    final clip1 = lerpDouble(25.0, 0.0, sp)!;
    final clip2 = lerpDouble(75.0, 100.0, sp)!;
    final bgScale = lerpDouble(1.7, 1.0, (_scrollY / (sectionH + 500)).clamp(0.0, 1.0))!;
    final heroOp = lerpDouble(1.0, 0.0, ((_scrollY - sectionH) / 500.0).clamp(0.0, 1.0))!;

    return Scaffold(
      backgroundColor: const Color(0xFF09090B),
      body: Stack(
        children: [
          // Sticky center image with clip
          Positioned(
            top: 0, left: 0, right: 0,
            height: size.height,
            child: Opacity(
              opacity: heroOp,
              child: ClipPath(
                clipper: _BoxClipper(clip1, clip2),
                child: Transform.scale(
                  scale: bgScale,
                  child: CachedNetworkImage(
                    imageUrl: 'https://images.unsplash.com/photo-1460186136353-977e9d6085a1?q=80&w=2670',
                    fit: BoxFit.cover,
                    width: size.width,
                    height: size.height,
                    placeholder: (context, url) => Container(color: const Color(0xFF18181B)),
                    errorWidget: (context, url, err) => Container(color: const Color(0xFF18181B)),
                  ),
                ),
              ),
            ),
          ),

          // Scroll content
          SingleChildScrollView(
            controller: _scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero area
                SizedBox(
                  height: sectionH + size.height,
                  child: Stack(children: [
                    _buildParallaxImages(size, sp),
                    // Bottom gradient
                    Positioned(
                      bottom: 0, left: 0, right: 0, height: 320,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xFF09090B)],
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
                _buildSchedule(size.width),
              ],
            ),
          ),

          // Nav
          Positioned(
            top: 0, left: 0, right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // SpaceX wordmark
                    const Text('SpaceX',
                        style: TextStyle(color: Colors.white, fontSize: 20,
                            fontWeight: FontWeight.w900, letterSpacing: 3)),
                    GestureDetector(
                      onTap: () => _goToSchedule(size.height),
                      child: Row(children: [
                        const Text('LAUNCH SCHEDULE',
                            style: TextStyle(color: Color(0xFF71717A),
                                fontSize: 11, letterSpacing: 1)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward, color: Color(0xFF71717A), size: 14),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Back button
          Positioned(
            top: 0, left: 0,
            child: SafeArea(
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white70),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParallaxImages(Size size, double progress) {
    final imgs = [
      (
        url: 'https://images.unsplash.com/photo-1484600899469-230e8d1d59c0?q=80&w=2670',
        wf: 0.33, lf: 0.0, top: 200.0, sp: -200.0, ep: 200.0,
      ),
      (
        url: 'https://images.unsplash.com/photo-1446776709462-d6b525c57bd3?q=80&w=2670',
        wf: 0.66, lf: 0.17, top: 520.0, sp: 200.0, ep: -250.0,
      ),
      (
        url: 'https://images.unsplash.com/photo-1541185933-ef5d8ed016c2?q=80&w=2370',
        wf: 0.33, lf: 0.67, top: 900.0, sp: -200.0, ep: 200.0,
      ),
      (
        url: 'https://images.unsplash.com/photo-1494022299300-899b96e49893?q=80&w=2670',
        wf: 0.42, lf: 0.1, top: 1200.0, sp: 0.0, ep: -500.0,
      ),
    ];

    return Stack(
      children: imgs.map((img) {
        final py = lerpDouble(img.sp, img.ep, progress)!;
        final w = size.width * img.wf;
        return Positioned(
          top: size.height + img.top + py,
          left: size.width * img.lf,
          width: w,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: CachedNetworkImage(
              imageUrl: img.url,
              fit: BoxFit.cover,
              height: w * 0.65,
              placeholder: (context, url) => Container(
                height: w * 0.65, color: const Color(0xFF27272A)),
              errorWidget: (context, url, err) => Container(
                height: w * 0.65, color: const Color(0xFF27272A)),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSchedule(double screenW) {
    const items = [
      ('NG-21', 'Dec 9th', 'Florida'),
      ('Starlink', 'Dec 20th', 'Texas'),
      ('Starlink', 'Jan 13th', 'Florida'),
      ('Turksat 6A', 'Feb 22nd', 'Florida'),
      ('NROL-186', 'Mar 1st', 'California'),
      ('GOES-U', 'Mar 8th', 'California'),
      ('ASTRA 1P', 'Apr 8th', 'Texas'),
    ];
    final hPad = max(16.0, (screenW - 800) / 2);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AnimItem(
            visible: _vis[0],
            child: const Text('LAUNCH SCHEDULE',
                style: TextStyle(color: Color(0xFFFAFAFA), fontSize: 32,
                    fontWeight: FontWeight.w900, letterSpacing: 1)),
          ),
          const SizedBox(height: 60),
          ...items.asMap().entries.map((e) =>
            _AnimItem(
              visible: _vis[e.key + 1],
              child: Container(
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFF27272A))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.value.$1,
                          style: const TextStyle(color: Color(0xFFFAFAFA), fontSize: 20)),
                      const SizedBox(height: 4),
                      Text(e.value.$2.toUpperCase(),
                          style: const TextStyle(color: Color(0xFF71717A),
                              fontSize: 12, letterSpacing: 1)),
                    ]),
                    Row(children: [
                      Text(e.value.$3.toUpperCase(),
                          style: const TextStyle(color: Color(0xFF71717A),
                              fontSize: 12, letterSpacing: 1)),
                      const SizedBox(width: 6),
                      const Icon(Icons.location_on_outlined,
                          color: Color(0xFF71717A), size: 16),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Custom clipper: rectangle that expands from center outward
class _BoxClipper extends CustomClipper<Path> {
  final double clip1; // 0-25
  final double clip2; // 75-100

  _BoxClipper(this.clip1, this.clip2);

  @override
  Path getClip(Size size) {
    final x1 = size.width * clip1 / 100;
    final y1 = size.height * clip1 / 100;
    final x2 = size.width * clip2 / 100;
    final y2 = size.height * clip2 / 100;
    return Path()
      ..moveTo(x1, y1)
      ..lineTo(x2, y1)
      ..lineTo(x2, y2)
      ..lineTo(x1, y2)
      ..close();
  }

  @override
  bool shouldReclip(_BoxClipper old) =>
      old.clip1 != clip1 || old.clip2 != clip2;
}

// Animated slide+fade wrapper for schedule items
class _AnimItem extends StatelessWidget {
  final bool visible;
  final Widget child;

  const _AnimItem({required this.visible, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 0.25),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeInOut,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 750),
        child: child,
      ),
    );
  }
}
