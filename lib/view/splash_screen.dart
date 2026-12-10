import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/theme/app_colors.dart';
import 'feed_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // Splash kitni der dikhe (milliseconds mein badal sakti ho)
  static const Duration _splashDuration = Duration(milliseconds: 5000);

  static const Color _bg = AppColors.background;
  static const Color _green = AppColors.primary;
  static const Color _lightGreen = AppColors.primaryLight;

  late final AnimationController _main; // poori splash ki timeline
  late final AnimationController _glow; // peeche halka glow

  late final Animation<double> _gaugeSweep;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;

  @override
  void initState() {
    super.initState();

    _main = AnimationController(vsync: this, duration: _splashDuration)..forward();

    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _gaugeSweep = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.0, 0.7, curve: Curves.easeInOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _main,
        curve: const Interval(0.0, 0.2, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.0, 0.1, curve: Curves.easeIn),
    );
    _titleFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.2, 0.4, curve: Curves.easeIn),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _main,
        curve: const Interval(0.2, 0.4, curve: Curves.easeOutCubic),
      ),
    );
    _taglineFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.35, 0.55, curve: Curves.easeIn),
    );

    _decideNextScreen();
  }

  // User login hai to Feed par, warna Login par
  Future<void> _decideNextScreen() async {
    final minWait = Future.delayed(_splashDuration);

    User? user;
    try {
      user = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      user = FirebaseAuth.instance.currentUser;
    }

    await minWait;
    if (!mounted) return;

    final Widget next = user != null ? FeedScreen() : LoginScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (context, animation, secondaryAnimation) => next,
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _main.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          // Peeche halka green glow
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _glow,
              builder: (context, _) {
                final double g = 0.30 + 0.25 * _glow.value;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.2),
                      radius: 0.9,
                      colors: [
                        AppColors.primaryDark.withValues(alpha: g),
                        _bg,
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Positioned.fill(
            child: SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 3),

                  // Gauge ring + logo
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _main,
                          builder: (context, _) {
                            return CustomPaint(
                              size: const Size(220, 220),
                              painter: _GaugePainter(_gaugeSweep.value),
                            );
                          },
                        ),
                        FadeTransition(
                          opacity: _logoFade,
                          child: ScaleTransition(
                            scale: _logoScale,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surface,
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.5),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.35),
                                    blurRadius: 30,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.two_wheeler_rounded,
                                size: 54,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Naam
                  SlideTransition(
                    position: _titleSlide,
                    child: FadeTransition(
                      opacity: _titleFade,
                      child: Column(
                        children: const [
                          Text(
                            'BIKERS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 9,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'COMMUNITY',
                            style: TextStyle(
                              color: _lightGreen,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Divider + tagline
                  FadeTransition(
                    opacity: _taglineFade,
                    child: Column(
                      children: [
                        Container(width: 48, height: 2, color: _green),
                        const SizedBox(height: 14),
                        const Text(
                          'Ride together. Connect forever.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(flex: 3),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 56),
                    child: AnimatedBuilder(
                      animation: _main,
                      builder: (context, _) {
                        return Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: _main.value,
                                minHeight: 3,
                                backgroundColor: Colors.white12,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'LOADING',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                letterSpacing: 4,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Speedometer jaisa gauge: 270 degree ka arc aur tick marks
class _GaugePainter extends CustomPainter {
  final double progress;
  _GaugePainter(this.progress);

  static const double _start = 3 * math.pi / 4; // 135 degree
  static const double _sweep = 3 * math.pi / 2; // 270 degree

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.width / 2 - 10;
    final Rect rect = Rect.fromCircle(center: c, radius: r);

    // Peeche ka halka track
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.08);
    canvas.drawArc(rect, _start, _sweep, false, track);

    if (progress > 0) {
      // Glow
      final Paint glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(rect, _start, _sweep * progress, false, glow);

      // Asli bharta hua arc
      final Paint active = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primary;
      canvas.drawArc(rect, _start, _sweep * progress, false, active);
    }

    // Tick marks
    const int ticks = 36;
    for (int i = 0; i <= ticks; i++) {
      final double f = i / ticks;
      final double a = _start + _sweep * f;
      final bool lit = f <= progress;
      final bool major = i % 6 == 0;

      final double outer = r - 14;
      final double inner = outer - (major ? 14 : 7);

      final Offset p1 = Offset(c.dx + inner * math.cos(a), c.dy + inner * math.sin(a));
      final Offset p2 = Offset(c.dx + outer * math.cos(a), c.dy + outer * math.sin(a));

      final Paint tick = Paint()
        ..strokeWidth = major ? 2.5 : 1.5
        ..strokeCap = StrokeCap.round
        ..color = lit ? AppColors.primaryLight : Colors.white.withValues(alpha: 0.15);
      canvas.drawLine(p1, p2, tick);
    }

    // Arc ke sire par chamakta hua dot
    if (progress > 0) {
      final double a = _start + _sweep * progress;
      final Offset tip = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      canvas.drawCircle(
        tip,
        8,
        Paint()
          ..color = AppColors.primary.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(tip, 4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.progress != progress;
}