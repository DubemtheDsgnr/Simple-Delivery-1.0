import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_design/sd_design.dart';

import '../../../core/router.dart';
import '../widgets/illustrations.dart';

class _Slide {
  const _Slide(this.scene, this.title, this.body);
  final SlideScene scene;
  final String title;
  final String body;
}

const _slides = [
  _Slide(
    SlideScene.gridcode,
    'Your address, as a simple code',
    'Every place gets an 8 character GridCode like NSKQ-4B7D. Share it once and riders find you without the endless calls.',
  ),
  _Slide(
    SlideScene.send,
    'Send a package in minutes',
    'Snap a photo of the item, add the receiver’s GridCode or street address, and set what you’re willing to pay.',
  ),
  _Slide(
    SlideScene.quotes,
    'Riders bid, you choose',
    'Nearby riders send their prices. Compare ratings and arrival times, then accept the one that suits you.',
  ),
  _Slide(
    SlideScene.track,
    'Follow it live to the door',
    'Watch your rider from pickup to drop off, and get a heads up the moment they’re close.',
  ),
  _Slide(
    SlideScene.pin,
    'Handover with a PIN',
    'The receiver shares a 4 digit PIN with the rider. Your money stays safe until the PIN matches.',
  ),
  _Slide(
    SlideScene.earn,
    'Ride with us and earn',
    'Prefer to deliver? Go online, accept jobs on your route, and get paid the moment each handover is confirmed.',
  ),
];

/// Six animated slides after the splash. Swipe or tap Next; Skip and the
/// last slide both go to "Choose your role".
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pager = PageController();
  int _index = 0;

  bool get _last => _index == _slides.length - 1;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  void _next() {
    if (_last) {
      context.go(Routes.role);
    } else {
      _pager.nextPage(duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SdColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    const SdLogo(width: 112),
                    const Spacer(),
                    if (!_last)
                      TextButton(
                        onPressed: () => context.go(Routes.role),
                        child: Text('Skip', style: SdText.label.copyWith(color: SdColors.textMuted, fontSize: 14)),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pager,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final s = _slides[i];
                    return LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.55),
                                child: Center(child: SlideArt(scene: s.scene)),
                              ),
                              const SizedBox(height: 28),
                              Text('${i + 1} of ${_slides.length}'.toUpperCase(), style: SdText.overline.copyWith(color: SdColors.primary)),
                              const SizedBox(height: 8),
                              Semantics(header: true, child: Text(s.title, style: SdText.display)),
                              const SizedBox(height: 10),
                              Text(s.body, style: SdText.body),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? SdColors.primary : SdColors.track,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const Spacer(),
                ],
              ),
              const SizedBox(height: 16),
              SdButton(label: _last ? 'Get started' : 'Next', onPressed: _next),
              const SizedBox(height: 4),
              SdLinkPrompt(prompt: 'Already have an account?', action: 'Login', onPressed: () => context.go(Routes.login)),
            ],
          ),
        ),
      ),
    );
  }
}
