import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'navigation/app_router.dart';
import 'shared/widgets/offline_status_banner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RohobotMobileApp());
}

class RohobotMobileApp extends StatelessWidget {
  const RohobotMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rohobot Job Creation Initiative',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) => Column(
        children: [
          const OfflineStatusBanner(),
          Expanded(child: child ?? const SizedBox.shrink()),
        ],
      ),
      home: const AppRouter(),
    );
  }
}
