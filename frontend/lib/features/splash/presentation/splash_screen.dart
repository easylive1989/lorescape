import 'dart:async';

import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 開 App 時露一下標誌就進首頁。
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Duration _duration = Duration(milliseconds: 900);

  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_duration, () => context.go('/'));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: BrandMark(width: 150)),
          SizedBox(height: 22),
          PageTitle('Lorescape'),
        ],
      ),
    ),
  );
}
