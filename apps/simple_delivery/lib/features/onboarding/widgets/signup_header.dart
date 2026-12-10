import 'package:flutter/material.dart';
import 'package:sd_design/sd_design.dart';

/// Back button plus "Step n of 5" for the signup sequence.
class SignupHeader extends StatelessWidget {
  const SignupHeader({super.key, required this.step, this.onBack, this.rider = false});

  /// Riders have three steps: details, verify phone, password.
  final bool rider;

  /// 1 to 5.
  final int step;

  /// Hidden when null (after the account exists, going back makes no sense).
  final VoidCallback? onBack;

  static const _labels = ['Your details', 'Verify email', 'Password', 'Home address', 'Notifications'];
  static const _riderLabels = ['Your details', 'Verify phone', 'Password'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: SdSizes.touchTarget,
          child: onBack == null ? null : Align(alignment: Alignment.centerLeft, child: SdBackButton(onPressed: onBack!)),
        ),
        const SizedBox(height: 18),
        SdStepProgress(
          step: step,
          total: (rider ? _riderLabels : _labels).length,
          label: (rider ? _riderLabels : _labels)[step - 1],
        ),
      ],
    );
  }
}
