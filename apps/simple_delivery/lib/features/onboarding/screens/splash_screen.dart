import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/providers.dart';
import '../../../core/router.dart';

/// Green gradient with drifting chevrons and the white logo. Moves on by
/// itself: to Home when signed in, otherwise to the six onboarding slides.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2400), _go);
  }

  void _go() {
    if (!mounted) return;
    _timer?.cancel();
    final s = ref.read(sessionProvider);
    if (!s.signedIn) {
      context.go(Routes.intro);
    } else {
      context.go(s.isRiderMode ? Routes.riderHome : Routes.home);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: GestureDetector(
          onTap: _go,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF13917A), SdColors.primary, SdColors.primaryDeep],
              ),
            ),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = still ? 1.0 : _c.value;
                final logoIn = Curves.easeOutBack.transform((t / 0.5).clamp(0.0, 1.0));
                final tagIn = Curves.easeOut.transform(((t - 0.4) / 0.4).clamp(0.0, 1.0));
                return Stack(
                  children: [
                    Positioned(
                      right: -40 + (1 - t) * 30,
                      top: 80,
                      child: Opacity(opacity: 0.9 * t, child: const SdChevrons(opacity: 0.10, size: 220)),
                    ),
                    Positioned(
                      left: -60 - (1 - t) * 30,
                      bottom: 60,
                      child: Opacity(opacity: 0.9 * t, child: const SdChevrons(opacity: 0.07, size: 180)),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.scale(
                            scale: 0.8 + 0.2 * logoIn,
                            child: Opacity(
                              opacity: logoIn.clamp(0.0, 1.0),
                              child: const SdLogo(variant: SdLogoVariant.white, width: 190),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Opacity(
                            opacity: tagIn,
                            child: Text(
                              'Deliveries to a code, not a guess',
                              style: SdText.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 48,
                      child: Center(
                        child: SizedBox(
                          width: 64,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: t,
                              minHeight: 3,
                              color: Colors.white,
                              backgroundColor: Colors.white.withValues(alpha: 0.25),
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
        ),
      ),
    );
  }
}
