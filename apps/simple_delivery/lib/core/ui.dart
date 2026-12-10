import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sd_api/sd_api.dart';
import 'package:sd_design/sd_design.dart';

/// Shows an API error the way the designs do: a toast.
void showApiError(BuildContext context, Object error) {
  final message = error is ApiException ? error.message : 'Something went wrong. Try again.';
  SdToast.show(context, message);
}

/// "10:42 AM" or "Yesterday" style stamps for lists.
String shortWhen(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  if (day == today) return SdDateTimeBar.formatTime(t);
  if (today.difference(day).inDays == 1) return 'Yesterday';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${m[t.month - 1]}';
}

/// Pops when there's somewhere to go back to, otherwise goes to [fallback].
/// Screens reached with `go` (or after a reload) have no stack under them.
void backOr(BuildContext context, String fallback) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}
