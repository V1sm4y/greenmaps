import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/presentation/screens/insights_screen.dart';
import 'package:ecoroute/presentation/screens/methodology_screen.dart';
import 'package:ecoroute/presentation/screens/planner_screen.dart';
import 'package:ecoroute/services/route_planner.dart';
import 'package:flutter/material.dart';

class EcoRouteShell extends StatefulWidget {
  const EcoRouteShell({super.key});

  @override
  State<EcoRouteShell> createState() => _EcoRouteShellState();
}

class _EcoRouteShellState extends State<EcoRouteShell> {
  final RoutePlanner _planner = RoutePlanner();
  late RoutePlan _currentPlan;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentPlan = _planner.defaultPlan();
  }

  void _handlePlanChanged(RoutePlan plan) {
    setState(() {
      _currentPlan = plan;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      PlannerScreen(
        initialPlan: _currentPlan,
        planner: _planner,
        onPlanChanged: _handlePlanChanged,
      ),
      InsightsScreen(plan: _currentPlan),
      MethodologyScreen(plan: _currentPlan),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey<int>(_selectedIndex),
            child: screens[_selectedIndex],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'Planner',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_graph_outlined),
            selectedIcon: Icon(Icons.auto_graph),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            selectedIcon: Icon(Icons.lightbulb),
            label: 'Method',
          ),
        ],
      ),
    );
  }
}
