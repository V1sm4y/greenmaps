import 'dart:math';

import 'package:ecoroute/models/app_settings.dart';
import 'package:ecoroute/models/demo_user.dart';
import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/models/route_request.dart';
import 'package:ecoroute/models/user_trip_entry.dart';
import 'package:ecoroute/presentation/screens/history_screen.dart';
import 'package:ecoroute/presentation/screens/insights_screen.dart';
import 'package:ecoroute/presentation/screens/methodology_screen.dart';
import 'package:ecoroute/presentation/screens/planner_screen.dart';
import 'package:ecoroute/presentation/screens/navigation_screen.dart';
import 'package:ecoroute/presentation/screens/profile_screen.dart';
import 'package:ecoroute/presentation/screens/settings_screen.dart';
import 'package:ecoroute/presentation/screens/sign_in_screen.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:ecoroute/services/route_planner.dart';
import 'package:ecoroute/services/settings_repository.dart';
import 'package:ecoroute/services/storage_service.dart';
import 'package:ecoroute/services/supabase_service.dart';
import 'package:ecoroute/services/trip_repository.dart';
import 'package:ecoroute/services/user_repository.dart';
import 'package:flutter/material.dart';

class EcoRouteShell extends StatefulWidget {
  const EcoRouteShell({super.key});

  @override
  State<EcoRouteShell> createState() => _EcoRouteShellState();
}

class _EcoRouteShellState extends State<EcoRouteShell> {
  final RoutePlanner _planner = RoutePlanner();
  late RoutePlan _currentPlan;
  late AppSettings _settings;
  DemoUser? _currentUser;
  int _selectedIndex = 0;
  RouteOption? _navigatingOption;

  // Repositories – initialized asynchronously in initState.
  UserRepository? _userRepository;
  TripRepository? _tripRepository;
  SettingsRepository? _settingsRepository;
  bool _repositoriesReady = false;

  @override
  void initState() {
    super.initState();
    _currentPlan = _planner.defaultPlan();
    _settings = AppSettings.initial();
    _initializeRepositories();
  }

  Future<void> _initializeRepositories() async {
    final storage = await StorageService.initialize();
    final supabase = SupabaseService.client;
    final userRepo = UserRepository(storage: storage, supabase: supabase);
    await userRepo.initialize();

    final tripRepo = TripRepository(storage: storage, supabase: supabase);
    final settingsRepo =
        SettingsRepository(storage: storage, supabase: supabase);

    if (!mounted) return;

    setState(() {
      _userRepository = userRepo;
      _tripRepository = tripRepo;
      _settingsRepository = settingsRepo;
      _repositoriesReady = true;
    });

    // Try restoring last signed-in user.
    final lastUser = userRepo.lastActiveUser;
    if (lastUser != null) {
      _handleUserSelected(lastUser);
    }
  }

  void _handlePlanChanged(RoutePlan plan) {
    setState(() {
      _currentPlan = plan;
    });
  }

  void _handleUserSelected(DemoUser user) {
    final settingsRepo = _settingsRepository;
    final loadedSettings = settingsRepo != null
        ? settingsRepo.loadSettings(user.id)
        : AppSettings.initial();

    setState(() {
      _currentUser = user;
      _settings = loadedSettings.copyWith(
        preferredMode: user.preferredMode,
        settingsMode: user.preferredMode,
      );
      _selectedIndex = 0;
    });

    _userRepository?.setActiveUser(user.id);
    _loadDefaultRealPlan(user);
    _syncUserState(user.id);
  }

  Future<void> _syncUserState(String userId) async {
    final userRepo = _userRepository;
    final settingsRepo = _settingsRepository;
    final tripRepo = _tripRepository;
    if (userRepo == null || settingsRepo == null || tripRepo == null) {
      return;
    }

    final refreshedUser = await userRepo.refreshUser(userId);
    final refreshedSettings = await settingsRepo.refreshSettings(userId);
    await tripRepo.refreshTrips(userId);

    if (!mounted || _currentUser?.id != userId) {
      return;
    }

    setState(() {
      if (refreshedUser != null) {
        _currentUser = refreshedUser;
      }
      _settings = refreshedSettings.copyWith(
        preferredMode: refreshedUser?.preferredMode ?? _settings.preferredMode,
      );
    });
  }

  Future<void> _loadDefaultRealPlan(DemoUser user) async {
    try {
      final request = _currentPlan.request;
      final mode = request.mode;
      final plan = await _planner.buildRealPlan(
        RouteRequest(
          origin: request.origin,
          destination: request.destination,
          mode: mode,
          passengers: request.passengers,
          vehicleProfile: _settings.modeSettings[mode]?.vehicleProfile,
        ),
      );
      if (!mounted || _currentUser?.id != user.id) {
        return;
      }
      setState(() {
        _currentPlan = plan;
      });
    } catch (_) {
      // Keep the offline fallback plan if the public route service is unavailable.
    }
  }

  DemoUser? _authenticateUser(String username, String password) {
    final userRepo = _userRepository;
    if (userRepo == null) {
      return null;
    }

    final normalizedUsername = username.trim().toLowerCase();
    final normalizedPassword = password.trim();

    final allUsers = userRepo.allUsers;
    final match = allUsers.where((user) {
      return user.username.toLowerCase() == normalizedUsername &&
          user.password == normalizedPassword;
    });

    if (match.isEmpty) {
      return null;
    }

    final user = match.first;
    _handleUserSelected(user);
    return user;
  }

  Future<String?> _registerUser({
    required String fullName,
    required String email,
    required String username,
    required String password,
  }) async {
    final userRepo = _userRepository;
    if (userRepo == null) {
      return 'Accounts are still loading. Try again in a moment.';
    }

    try {
      final user = await userRepo.registerUser(
        fullName: fullName,
        email: email,
        username: username,
        password: password,
      );
      if (!mounted) {
        return null;
      }
      _handleUserSelected(user);
      return null;
    } on ArgumentError catch (error) {
      return error.message?.toString() ?? 'Could not create that account.';
    } catch (_) {
      return 'Could not create that account. Please try again.';
    }
  }

  void _signOut() {
    _userRepository?.clearActiveUser();
    setState(() {
      _currentUser = null;
      _selectedIndex = 0;
    });
  }

  void _handleSettingsChanged(AppSettings settings) {
    final userId = _currentUser?.id;
    setState(() {
      _settings = settings;
    });
    if (userId != null) {
      _settingsRepository?.saveSettings(userId: userId, settings: settings);
    }
  }

  Future<void> _handleTrackJourney(RouteOption option) async {
    final user = _currentUser;
    final tripRepo = _tripRepository;
    final userRepo = _userRepository;
    if (user == null || tripRepo == null || userRepo == null) return;

    final fastest = _currentPlan.fastest;
    final savedGrams = max(0, fastest.emissionGrams - option.emissionGrams);

    final trip = UserTripEntry(
      id: 'trip-${DateTime.now().microsecondsSinceEpoch}',
      title:
          '${_currentPlan.request.origin.label} to ${_currentPlan.request.destination.label}',
      subtitle: '${option.label} - ${option.distanceLabel}',
      mode: _currentPlan.request.mode,
      savedGrams: savedGrams,
      lastUsedLabel: 'Just now',
      weeklyRepeats: user.weeklyEcoTrips,
      favorite: false,
      kindLabel: option.isRecommended ? 'EcoRoute' : option.label,
      timestamp: DateTime.now(),
      distanceLabel: option.distanceLabel,
      durationLabel: option.durationLabel,
    );

    await tripRepo.addTrip(userId: user.id, trip: trip);

    // Update user stats.
    final updatedUser = await userRepo.recordTripSavings(
        userId: user.id, savedGrams: savedGrams);

    if (!mounted) return;

    setState(() {
      _currentUser = updatedUser;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          savedGrams > 0
              ? 'Journey tracked! You saved $savedGrams g CO2.'
              : 'Journey tracked! Keep choosing greener routes.',
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settings: _settings,
          onSettingsChanged: _handleSettingsChanged,
        ),
      ),
    );
  }

  Future<void> _showAccountSwitcher() async {
    await _showAccountSelector(
      title: 'Accounts',
      subtitle: 'Switch accounts or sign out.',
      includeSignOut: true,
    );
  }

  Future<void> _showGoogleLogin() async {
    await _showAccountSelector(
      title: 'Choose an account',
      subtitle: 'Select an account to continue with Google.',
      includeSignOut: false,
    );
  }

  Future<void> _showAccountSelector({
    required String title,
    required String subtitle,
    required bool includeSignOut,
  }) async {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selectedUser = _currentUser;
    if (includeSignOut && selectedUser == null) {
      return;
    }

    final allUsers = _userRepository?.allUsers ?? const <DemoUser>[];

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: scheme.surface,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(subtitle, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                ...allUsers.map(
                  (user) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AccountSwitcherTile(
                      user: user,
                      selected:
                          selectedUser != null && user.id == selectedUser.id,
                      onTap: () {
                        Navigator.of(context).pop();
                        _handleUserSelected(user);
                      },
                    ),
                  ),
                ),
                if (includeSignOut) ...<Widget>[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _signOut();
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Show a loading indicator while repositories initialize.
    if (!_repositoriesReady) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final currentUser = _currentUser;
    if (currentUser == null) {
      return Scaffold(
        body: SafeArea(
          child: LoginScreen(
            onCredentialLogin: _authenticateUser,
            onRegisterAccount: _registerUser,
            onGooglePressed: _showGoogleLogin,
          ),
        ),
      );
    }

    final navigatingOption = _navigatingOption;
    if (navigatingOption != null) {
      return LiveNavigationScreen(
        plan: _currentPlan,
        option: navigatingOption,
        onJourneyCompleted: (option) {
          setState(() {
            _navigatingOption = null;
          });
          _handleTrackJourney(option);
        },
        onCancel: () {
          setState(() {
            _navigatingOption = null;
          });
        },
      );
    }

    final screens = <Widget>[
      PlannerScreen(
        initialPlan: _currentPlan,
        planner: _planner,
        onPlanChanged: _handlePlanChanged,
        user: currentUser,
        settings: _settings,
        onTrackJourney: (option) {
          setState(() {
            _navigatingOption = option;
          });
        },
      ),
      HistoryScreen(
        user: currentUser,
        tripRepository: _tripRepository!,
      ),
      InsightsScreen(
        plan: _currentPlan,
        user: currentUser,
        tripRepository: _tripRepository!,
      ),
      MethodologyScreen(
        plan: _currentPlan,
        user: currentUser,
      ),
      ProfileScreen(
        user: currentUser,
        settings: _settings,
        onOpenSettings: _openSettings,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: _ShellHeader(
                user: currentUser,
                onAccountPressed: _showAccountSwitcher,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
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
          ],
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
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'History',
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
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.user,
    required this.onAccountPressed,
  });

  final DemoUser user;
  final VoidCallback onAccountPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      borderRadius: 24,
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.eco_outlined, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('EcoRoute', style: theme.textTheme.titleMedium),
                Text(
                  'Signed in as ${user.email}',
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton.icon(
            onPressed: onAccountPressed,
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: scheme.secondary.withValues(alpha: 0.18),
              foregroundColor: scheme.secondary,
              child: Text(user.initials),
            ),
            label: Text(user.firstName),
          ),
        ],
      ),
    );
  }
}

class _AccountSwitcherTile extends StatelessWidget {
  const _AccountSwitcherTile({
    required this.user,
    required this.selected,
    required this.onTap,
  });

  final DemoUser user;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return GlassPanel(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          selected
              ? scheme.primary.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.82),
          Colors.white.withValues(alpha: 0.74),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 22,
              backgroundColor: scheme.primary.withValues(alpha: 0.14),
              foregroundColor: scheme.primary,
              child: Text(user.initials),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(user.fullName, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(user.email, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: scheme.primary)
            else
              Icon(Icons.chevron_right, color: scheme.primary),
          ],
        ),
      ),
    );
  }
}
