import 'package:ecoroute/presentation/screens/eco_route_shell.dart';
import 'package:ecoroute/theme/app_theme.dart';
import 'package:flutter/material.dart';

class EcoRouteApp extends StatelessWidget {
  const EcoRouteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EcoRoute',
      theme: AppTheme.light(),
      home: const EcoRouteShell(),
    );
  }
}
