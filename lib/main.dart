import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hypertrophy_os/ui/shell/app_shell.dart';
import 'package:hypertrophy_os/ui/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: HypertrophyOsApp()));
}

class HypertrophyOsApp extends StatelessWidget {
  const HypertrophyOsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HypertrophyOS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AppShell(),
    );
  }
}
