import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme.dart';

class AnimatedSplashScreen extends StatefulWidget {
  final Widget child;

  const AnimatedSplashScreen({super.key, required this.child});

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _orbitController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<Offset> _captionOffset;
  bool _showApp = false;
  bool _minimumSplashTimeFinished = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _logoOpacity = CurvedAnimation(
      parent: _introController,
      curve: const Interval(0, .42, curve: Curves.easeOut),
    );
    _logoScale =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: .58, end: 1.08), weight: 72),
          TweenSequenceItem(tween: Tween(begin: 1.08, end: 1), weight: 28),
        ]).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(0, .66, curve: Curves.easeOutCubic),
          ),
        );
    _captionOffset =
        Tween<Offset>(begin: const Offset(0, .55), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _introController,
            curve: const Interval(.34, .82, curve: Curves.easeOutCubic),
          ),
        );

    _introController.forward();
    Future<void>.delayed(const Duration(milliseconds: 2900), () {
      if (mounted) {
        setState(() => _minimumSplashTimeFinished = true);
      }
    });
  }

  @override
  void dispose() {
    _introController.dispose();
    _orbitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appReady = !context.watch<AppState>().loading;
    if (!_showApp && _minimumSplashTimeFinished && appReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _showApp) return;
        _orbitController.stop();
        setState(() => _showApp = true);
      });
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 750),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .985, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: _showApp
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : _buildSplash(),
    );
  }

  Widget _buildSplash() => Scaffold(
    key: const ValueKey('splash'),
    body: Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF082934), AppColors.deepNavy, Color(0xFF020C11)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _LuxuryBackdrop(),
          SafeArea(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _orbitController,
                            builder: (_, __) => Transform.rotate(
                              angle: _orbitController.value * math.pi * 2,
                              child: CustomPaint(
                                size: const Size.square(205),
                                painter: _GoldOrbitPainter(),
                              ),
                            ),
                          ),
                          FadeTransition(
                            opacity: _logoOpacity,
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: Container(
                                width: 142,
                                height: 142,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(38),
                                  border: Border.all(
                                    color: AppColors.gold.withValues(
                                      alpha: .65,
                                    ),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.gold.withValues(
                                        alpha: .34,
                                      ),
                                      blurRadius: 42,
                                      spreadRadius: 3,
                                    ),
                                    const BoxShadow(
                                      color: Colors.black38,
                                      blurRadius: 24,
                                      offset: Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _introController,
                        curve: const Interval(.34, .86, curve: Curves.easeOut),
                      ),
                      child: SlideTransition(
                        position: _captionOffset,
                        child: const Column(
                          children: [
                            Text(
                              'EGY EXCURSIONS',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 3.2,
                              ),
                            ),
                            SizedBox(height: 9),
                            Text(
                              'EGYPT, PERSONALLY REVEALED',
                              style: TextStyle(
                                color: AppColors.gold,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 42),
                    SizedBox(
                      width: 116,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: AnimatedBuilder(
                          animation: _introController,
                          builder: (_, __) => LinearProgressIndicator(
                            value: _introController.value,
                            minHeight: 3,
                            backgroundColor: Colors.white12,
                            valueColor: const AlwaysStoppedAnimation(
                              AppColors.gold,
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
        ],
      ),
    ),
  );
}

class _GoldOrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.gold.withValues(alpha: .18);
    canvas.drawCircle(center, radius, base);

    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5
      ..shader = const SweepGradient(
        colors: [Colors.transparent, AppColors.gold, Colors.transparent],
        stops: [0, .22, .48],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      0,
      math.pi * 1.15,
      false,
      highlight,
    );
    canvas.drawCircle(
      Offset(center.dx + radius, center.dy),
      4,
      Paint()..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LuxuryBackdrop extends StatelessWidget {
  const _LuxuryBackdrop();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        Positioned(
          left: -125,
          top: -85,
          child: _glow(300, AppColors.gold.withValues(alpha: .08)),
        ),
        Positioned(
          right: -130,
          bottom: -100,
          child: _glow(340, const Color(0xFF1A8190).withValues(alpha: .12)),
        ),
      ],
    ),
  );

  Widget _glow(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [color, Colors.transparent]),
    ),
  );
}
