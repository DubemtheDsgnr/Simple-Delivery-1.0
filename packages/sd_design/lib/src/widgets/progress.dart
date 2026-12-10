import 'package:flutter/material.dart';

import '../tokens.dart';
import '../typography.dart';

/// A row of equal bars, filled up to [filled]. Used for onboarding slides
/// (5px), signup steps (4px) and the password strength meter.
class SdSegmentBar extends StatelessWidget {
  const SdSegmentBar({
    super.key,
    required this.count,
    required this.filled,
    this.height = 4,
    this.gap = 6,
    this.color = SdColors.primary,
    this.trackColor = SdColors.track,
  });

  final int count;
  final int filled;
  final double height;
  final double gap;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: height,
              decoration: BoxDecoration(
                color: i < filled ? color : trackColor,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "Step 2 of 5 · Verify email" with bars above.
class SdStepProgress extends StatelessWidget {
  const SdStepProgress({super.key, required this.step, required this.total, required this.label});

  final int step;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $step of $total, $label',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SdSegmentBar(count: total, filled: step),
          const SizedBox(height: 8),
          Text('Step $step of $total · $label', style: SdText.caption.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Four bars plus a label, coloured by score (0 to 4).
class SdStrengthMeter extends StatelessWidget {
  const SdStrengthMeter({super.key, required this.score, required this.label, required this.isEmpty});

  final int score;
  final String label;
  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    final color = score < 3
        ? (isEmpty ? SdColors.disabledText : SdColors.error)
        : score < 4
            ? SdColors.warnText
            : SdColors.primary;
    final barColor = score < 3 ? SdColors.errorBorder : score < 4 ? SdColors.warnBar : SdColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SdSegmentBar(count: 4, filled: score, height: 5, color: barColor, trackColor: const Color(0xFFDCE5E1)),
        const SizedBox(height: 10),
        Text(label, style: SdText.label.copyWith(color: color)),
      ],
    );
  }
}
