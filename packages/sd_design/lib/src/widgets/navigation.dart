import 'package:flutter/material.dart';

import '../icons.dart';
import '../tokens.dart';
import '../typography.dart';

class SdTabItem {
  const SdTabItem({required this.label, required this.icon});
  final String label;
  final String icon;
}

/// The tab sets from the brief.
abstract final class SdTabs {
  static const sender = [
    SdTabItem(label: 'Home', icon: SdIcons.tabHome),
    SdTabItem(label: 'Delivery', icon: SdIcons.tabDelivery),
    SdTabItem(label: 'Activity', icon: SdIcons.tabActivity),
    SdTabItem(label: 'Settings', icon: SdIcons.tabSettings),
  ];

  static const rider = [
    SdTabItem(label: 'Home', icon: SdIcons.tabHome),
    SdTabItem(label: 'Delivery', icon: SdIcons.tabDelivery),
    SdTabItem(label: 'Earnings', icon: SdIcons.tabEarnings),
    SdTabItem(label: 'Settings', icon: SdIcons.tabSettings),
  ];
}

/// White bar with a hairline top border; active tab in primary green.
class SdBottomTabs extends StatelessWidget {
  const SdBottomTabs({super.key, required this.items, required this.index, required this.onSelect});

  final List<SdTabItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SdColors.card,
        border: Border(top: BorderSide(color: SdColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    label: items[i].label,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => onSelect(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SdIcon(items[i].icon, size: 22, color: i == index ? SdColors.primary : SdColors.textMuted),
                          const SizedBox(height: 4),
                          Text(
                            items[i].label,
                            style: SdText.caption.copyWith(
                              fontSize: 11.5,
                              fontWeight: i == index ? FontWeight.w600 : FontWeight.w500,
                              color: i == index ? SdColors.primary : SdColors.textMuted,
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
      ),
    );
  }
}

/// Logos bundled with the design system.
enum SdLogoVariant { green, white, markWhite }

class SdLogo extends StatelessWidget {
  const SdLogo({super.key, this.variant = SdLogoVariant.green, this.width = 128});

  final SdLogoVariant variant;
  final double width;

  @override
  Widget build(BuildContext context) {
    final file = switch (variant) {
      SdLogoVariant.green => 'logo_green.png',
      SdLogoVariant.white => 'logo_white.png',
      SdLogoVariant.markWhite => 'mark_white.png',
    };
    return Image.asset(
      'assets/brand/$file',
      package: 'sd_design',
      width: width,
      semanticLabel: 'Simple Delivery',
      filterQuality: FilterQuality.medium,
    );
  }
}
