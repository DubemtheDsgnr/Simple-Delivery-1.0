import 'package:flutter/material.dart';

import '../tokens.dart';
import '../typography.dart';

/// Standard screen body: safe area, 20px sides, scrollable content with
/// actions pinned to the bottom (they rise above the keyboard).
class SdFormScaffold extends StatelessWidget {
  const SdFormScaffold({
    super.key,
    this.header,
    required this.children,
    this.actions = const [],
    this.background = SdColors.background,
    this.centerContent = false,
  });

  /// Back button and step progress, outside the scroll area.
  final Widget? header;
  final List<Widget> children;
  final List<Widget> actions;
  final Color background;
  final bool centerContent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) header!,
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 18, bottom: 12),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: (box.maxHeight - 30).clamp(0.0, double.infinity)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: centerContent ? MainAxisAlignment.center : MainAxisAlignment.start,
                        children: children,
                      ),
                    ),
                  ),
                ),
              ),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

/// Screen title plus an optional muted line under it.
class SdTitleBlock extends StatelessWidget {
  const SdTitleBlock({super.key, required this.title, this.subtitle, this.subtitleRich});

  final String title;
  final String? subtitle;
  final InlineSpan? subtitleRich;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: SdText.title)),
        if (subtitle != null || subtitleRich != null) ...[
          const SizedBox(height: 8),
          Text.rich(subtitleRich ?? TextSpan(text: subtitle), style: SdText.bodySmall),
        ],
      ],
    );
  }
}
