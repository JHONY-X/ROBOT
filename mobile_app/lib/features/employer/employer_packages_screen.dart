import 'package:flutter/material.dart';

import 'employer_portal_screens.dart';

class EmployerPackagesScreen extends StatelessWidget {
  const EmployerPackagesScreen({super.key, required this.onSelectPackage});
  final ValueChanged<int> onSelectPackage;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF7F8F4),
    appBar: AppBar(title: const Text('Employer subscription')),
    body: EmployerSubscribeScreen(onContinue: onSelectPackage),
  );
}
