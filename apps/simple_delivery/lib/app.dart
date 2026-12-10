import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_design/sd_design.dart';

import 'core/router.dart';

class SimpleDeliveryApp extends ConsumerWidget {
  const SimpleDeliveryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Simple Delivery',
      debugShowCheckedModeBanner: false,
      theme: SdTheme.light(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
