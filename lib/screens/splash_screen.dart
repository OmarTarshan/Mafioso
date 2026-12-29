import 'package:flutter/material.dart';
import '../theme/mafioso_theme.dart';
import 'home_screen.dart';

/// Lightweight 60fps Animated Intro Splash (1.65s total, single AnimationController).
/// Runs smoothly in parallel with background Anonymous Auth without blocking startup.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _iconScale;
  late final Animation<double> _arabicReveal;
  late final Animation<double> _lineExpand;
  late final Animation<double> _signatureOpacity;

  bool _navigated = false;
  static const List<String> _latinLetters = ['M', 'A', 'F', 'I', 'O', 'S', 'O'];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    );

    // 0.0s - 0.4s: App icon Scale (0.88 -> 1.0) + Fade
    _iconOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.24, curve: Curves.easeOut),
    );
    _iconScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOutBack),
      ),
    );

    // 0.3s - 1.0s: Connected Arabic "مافيوسو" smooth ClipRect mask reveal
    _arabicReveal = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.18, 0.60, curve: Curves.easeOutCubic),
    );

    // 0.9s - 1.3s: Center-expanding gradient line + Developer signature fade
    _lineExpand = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.54, 0.78, curve: Curves.easeOutCubic),
    );
    _signatureOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.58, 0.82, curve: Curves.easeOut),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goHome();
      }
    });

    _controller.forward();
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _goHome,
      child: Scaffold(
        backgroundColor: MafiosoColors.darkBg,
        body: Stack(
          children: [
            // Soft Ambient Radial Glow Orbs (#2563EB & #E11D48)
            Positioned(
              top: -80,
              right: -70,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      MafiosoColors.cobalt.withValues(alpha: 0.16),
                      MafiosoColors.cobalt.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -90,
              left: -80,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      MafiosoColors.crimson.withValues(alpha: 0.14),
                      MafiosoColors.crimson.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),

            // Center Brand Sequence
            SafeArea(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Column(
                    children: [
                      const Spacer(flex: 3),
                      // 1. Icon Scale + Fade
                      FadeTransition(
                        opacity: _iconOpacity,
                        child: ScaleTransition(
                          scale: _iconScale,
                          child: Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: MafiosoColors.cobalt
                                      .withValues(alpha: 0.25),
                                  blurRadius: 28,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: Image.asset(
                                'assets/icon/app_icon.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 2. Arabic "مافيوسو" connected mask reveal (zero broken ligatures!)
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerRight,
                          widthFactor: _arabicReveal.value.clamp(0.001, 1.0),
                          child: const Text(
                            'مافيوسو',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // 3. Staggered "M A F I O S O" letter-by-letter fade + subtle slide
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_latinLetters.length, (i) {
                            final start = 0.24 + (i * 0.045);
                            final end = (start + 0.16).clamp(0.0, 1.0);
                            final progress = Interval(
                              start,
                              end,
                              curve: Curves.easeOutCubic,
                            ).transform(_controller.value);

                            return Opacity(
                              opacity: progress,
                              child: Transform.translate(
                                offset: Offset(0, (1.0 - progress) * 10),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 5),
                                  child: Text(
                                    _latinLetters[i],
                                    style: const TextStyle(
                                      color: MafiosoColors.cobaltTonalText,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // 4. Thin Gradient Line expanding from center (Blue -> Crimson)
                      Center(
                        child: Container(
                          height: 2.5,
                          width: 140 * _lineExpand.value,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            gradient: const LinearGradient(
                              colors: [
                                MafiosoColors.cobaltBright,
                                MafiosoColors.crimsonStart,
                              ],
                            ),
                          ),
                        ),
                      ),

                      const Spacer(flex: 3),

                      // 5. Developer Signature at bottom
                      Opacity(
                        opacity: _signatureOpacity.value,
                        child: const Padding(
                          padding: EdgeInsets.only(bottom: 24),
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              'Developed by Eng/ Omar Tarshan',
                              style: TextStyle(
                                color: MafiosoColors.darkTextSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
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
          ],
        ),
      ),
    );
  }
}
