import 'dart:async';
import 'dart:math';

import 'package:ecoroute/models/route_option.dart';
import 'package:ecoroute/models/route_plan.dart';
import 'package:ecoroute/presentation/widgets/glass_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class NavigationStep {
  final LatLng point;
  final String instruction;
  final IconData icon;
  final double distanceToNextMeters;

  const NavigationStep({
    required this.point,
    required this.instruction,
    required this.icon,
    required this.distanceToNextMeters,
  });
}

class LiveNavigationScreen extends StatefulWidget {
  const LiveNavigationScreen({
    super.key,
    required this.plan,
    required this.option,
    required this.onJourneyCompleted,
    required this.onCancel,
  });

  final RoutePlan plan;
  final RouteOption option;
  final ValueChanged<RouteOption> onJourneyCompleted;
  final VoidCallback onCancel;

  @override
  State<LiveNavigationScreen> createState() => _LiveNavigationScreenState();
}

class _LiveNavigationScreenState extends State<LiveNavigationScreen> {
  late final MapController _mapController;
  LatLng? _currentPosition;
  double _bearing = 0.0;
  double _currentSpeedKph = 0.0;

  StreamSubscription<Position>? _positionSubscription;
  bool _loadingGps = true;
  bool _permissionDenied = false;
  bool _locationServiceDisabled = false;
  bool _journeyFinished = false;
  bool _offRoute = false;

  // Dynamic instruction list
  List<NavigationStep> _steps = [];
  int _currentStepIndex = 0;
  double _distanceToNextStepMeters = 0.0;

  // Telemetry variables
  double _remainingDistanceKm = 0.0;
  int _remainingTimeSeconds = 0;
  double _carbonSavedGrams = 0.0;
  double _fraction = 0.0;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _remainingDistanceKm = widget.option.distanceKm;
    _remainingTimeSeconds = widget.option.durationMinutes * 60;
    
    // Generate dynamic turn instructions from the route polyline points
    _steps = _generateSteps(widget.option.pathPoints);
    
    _initLocation();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  int get _savedGramsTotal {
    return max(0, widget.plan.fastest.emissionGrams - widget.option.emissionGrams);
  }

  List<NavigationStep> _generateSteps(List<LatLng> points) {
    final generated = <NavigationStep>[];
    if (points.isEmpty) return generated;

    // 1. Initial Step
    generated.add(NavigationStep(
      point: points.first,
      instruction: 'Start journey from ${widget.plan.request.origin.label}',
      icon: Icons.navigation_rounded,
      distanceToNextMeters: points.length > 1
          ? Geolocator.distanceBetween(
              points[0].latitude,
              points[0].longitude,
              points[1].latitude,
              points[1].longitude,
            )
          : 0.0,
    ));

    // 2. Compute turns by measuring bearing changes between consecutive polyline vectors
    for (var i = 1; i < points.length - 1; i += 1) {
      final prev = points[i - 1];
      final curr = points[i];
      final next = points[i + 1];

      final bearing1 = _calculateBearingDegrees(prev, curr);
      final bearing2 = _calculateBearingDegrees(curr, next);

      var diff = bearing2 - bearing1;
      while (diff < -180) {
        diff += 360;
      }
      while (diff > 180) {
        diff -= 360;
      }

      String instructionText;
      IconData stepIcon;

      if (diff.abs() < 22.0) {
        instructionText = 'Continue straight';
        stepIcon = Icons.straight_rounded;
      } else if (diff >= 22.0 && diff < 65.0) {
        instructionText = 'Turn slight right';
        stepIcon = Icons.turn_right_rounded;
      } else if (diff >= 65.0) {
        instructionText = 'Turn right';
        stepIcon = Icons.turn_right_rounded;
      } else if (diff <= -22.0 && diff > -65.0) {
        instructionText = 'Turn slight left';
        stepIcon = Icons.turn_left_rounded;
      } else {
        instructionText = 'Turn left';
        stepIcon = Icons.turn_left_rounded;
      }

      final dist = Geolocator.distanceBetween(
        curr.latitude,
        curr.longitude,
        next.latitude,
        next.longitude,
      );

      generated.add(NavigationStep(
        point: curr,
        instruction: instructionText,
        icon: stepIcon,
        distanceToNextMeters: dist,
      ));
    }

    // 3. Final Step
    generated.add(NavigationStep(
      point: points.last,
      instruction: 'Arrive at ${widget.plan.request.destination.label}',
      icon: Icons.flag_rounded,
      distanceToNextMeters: 0.0,
    ));

    return generated;
  }

  double _calculateBearingDegrees(LatLng start, LatLng end) {
    final lat1 = start.latitude * pi / 180;
    final lon1 = start.longitude * pi / 180;
    final lat2 = end.latitude * pi / 180;
    final lon2 = end.longitude * pi / 180;

    final dLon = lon2 - lon1;

    final y = sin(dLon) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);

    return atan2(y, x) * 180 / pi;
  }

  Future<void> _initLocation() async {
    setState(() {
      _loadingGps = true;
      _permissionDenied = false;
      _locationServiceDisabled = false;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationServiceDisabled = true;
          _loadingGps = false;
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _permissionDenied = true;
            _loadingGps = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _permissionDenied = true;
          _loadingGps = false;
        });
        return;
      }

      // Permission granted, get initial coordinates
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      _updateUserPosition(position);

      // Listen to the continuous real-time location changes
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 3, // Update when user moves 3 meters
        ),
      ).listen(
        _updateUserPosition,
        onError: (e) {
          debugPrint('Geolocator stream error: $e');
        },
      );
    } catch (e) {
      debugPrint('Error starting GPS stream: $e');
      setState(() {
        _loadingGps = false;
      });
    }
  }

  void _updateUserPosition(Position position) {
    if (_journeyFinished) return;

    final newPosition = LatLng(position.latitude, position.longitude);

    setState(() {
      _loadingGps = false;
      _locationServiceDisabled = false;
      _permissionDenied = false;
      _currentSpeedKph = position.speed * 3.6; // convert m/s to km/h

      if (position.heading > 0) {
        _bearing = position.heading * pi / 180;
      } else if (_currentPosition != null && _currentPosition != newPosition) {
        _bearing = _calculateBearing(_currentPosition!, newPosition);
      }

      _currentPosition = newPosition;
      _updateRouteMetrics(newPosition);
    });

    _mapController.move(newPosition, 16.0);

    // Auto-complete if user is close (less than 25 meters) to destination coordinates
    if (widget.option.pathPoints.isNotEmpty) {
      final dest = widget.option.pathPoints.last;
      final distanceToDest = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        dest.latitude,
        dest.longitude,
      );
      if (distanceToDest < 25.0) {
        _positionSubscription?.cancel();
        setState(() {
          _journeyFinished = true;
          _remainingDistanceKm = 0.0;
          _remainingTimeSeconds = 0;
          _carbonSavedGrams = _savedGramsTotal.toDouble();
        });
        _showCompletionOverlay();
      }
    }
  }

  void _updateRouteMetrics(LatLng userPos) {
    final points = widget.option.pathPoints;
    if (points.isEmpty) return;

    // 1. Find closest point on the route polyline
    var closestIndex = 0;
    var minDistance = double.infinity;

    for (var i = 0; i < points.length; i += 1) {
      final dist = Geolocator.distanceBetween(
        userPos.latitude,
        userPos.longitude,
        points[i].latitude,
        points[i].longitude,
      );
      if (dist < minDistance) {
        minDistance = dist;
        closestIndex = i;
      }
    }

    // If the closest point is more than 500 meters away, the user is off-route
    final isOffRoute = minDistance > 500.0;

    if (isOffRoute) {
      _offRoute = true;
      _fraction = 0.0;
      _remainingDistanceKm = widget.option.distanceKm;
      _remainingTimeSeconds = widget.option.durationMinutes * 60;
      _carbonSavedGrams = 0.0;
      _currentStepIndex = 0;
      _distanceToNextStepMeters = 0.0;
    } else {
      _offRoute = false;
      _fraction = closestIndex / (points.length - 1);
      _currentStepIndex = closestIndex;

      // Distance to next turn instruction coordinate
      if (closestIndex < points.length - 1) {
        _distanceToNextStepMeters = Geolocator.distanceBetween(
          userPos.latitude,
          userPos.longitude,
          points[closestIndex + 1].latitude,
          points[closestIndex + 1].longitude,
        );
      } else {
        _distanceToNextStepMeters = 0.0;
      }

      // 2. Sum remaining distance starting from current position to closest point, then along polyline to destination
      var remainingDist = 0.0;

      final distFromUserToClosest = Geolocator.distanceBetween(
            userPos.latitude,
            userPos.longitude,
            points[closestIndex].latitude,
            points[closestIndex].longitude,
          ) /
          1000.0;

      remainingDist += distFromUserToClosest;

      for (var j = closestIndex; j < points.length - 1; j += 1) {
        remainingDist += Geolocator.distanceBetween(
              points[j].latitude,
              points[j].longitude,
              points[j + 1].latitude,
              points[j + 1].longitude,
            ) /
            1000.0;
      }

      // Clamp remaining distance to not exceed the initial expected total distance
      _remainingDistanceKm = remainingDist.clamp(0.0, widget.option.distanceKm);

      // 3. Proportional remaining duration in seconds
      _remainingTimeSeconds = ((widget.option.durationMinutes * 60) *
              (_remainingDistanceKm / widget.option.distanceKm))
          .round();

      // 4. Saved CO2 based on user progress along the route
      _carbonSavedGrams =
          _savedGramsTotal * (1.0 - (_remainingDistanceKm / widget.option.distanceKm));
    }
  }

  double _calculateBearing(LatLng start, LatLng end) {
    final lat1 = start.latitude * pi / 180;
    final lon1 = start.longitude * pi / 180;
    final lat2 = end.latitude * pi / 180;
    final lon2 = end.longitude * pi / 180;

    final dLon = lon2 - lon1;

    final y = sin(dLon) * cos(lat2);
    final x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);

    return atan2(y, x);
  }

  String _getGuidanceInstruction() {
    if (_offRoute) {
      return 'Proceed to route start at ${widget.plan.request.origin.label}';
    }
    if (_steps.isEmpty || _currentStepIndex >= _steps.length) {
      return 'Follow route to destination';
    }
    return _steps[_currentStepIndex].instruction;
  }

  IconData _getGuidanceIcon() {
    if (_offRoute) {
      return Icons.map_rounded;
    }
    if (_steps.isEmpty || _currentStepIndex >= _steps.length) {
      return Icons.navigation_rounded;
    }
    return _steps[_currentStepIndex].icon;
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) return '0s';
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes == 0) return '${seconds}s';
    return '${minutes}m ${seconds}s';
  }

  void _manualComplete() {
    _positionSubscription?.cancel();
    setState(() {
      _journeyFinished = true;
      _remainingDistanceKm = 0.0;
      _remainingTimeSeconds = 0;
      _carbonSavedGrams = _savedGramsTotal.toDouble();
    });
    _showCompletionOverlay();
  }

  void _showCompletionOverlay() {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;

        return PopScope(
          canPop: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GlassPanel(
              borderRadius: 30,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              gradient: LinearGradient(
                colors: [
                  scheme.primaryContainer.withValues(alpha: 0.95),
                  scheme.surface.withValues(alpha: 0.95),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.celebration_rounded,
                      color: scheme.primary,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Journey Completed! 🌿',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You chose the green route and saved resources.',
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _SummaryStat(
                        label: 'Total Saved',
                        value: '$_savedGramsTotal g CO₂',
                      ),
                      _SummaryStat(
                        label: 'Distance',
                        value: widget.option.distanceLabel,
                      ),
                      _SummaryStat(
                        label: 'Duration',
                        value: widget.option.durationLabel,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop(); // Dismiss bottom sheet
                        widget.onJourneyCompleted(widget.option);
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text(
                        'Save to History & Exit',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = scheme.primary;

    // Render permission/error banners if location loading fails
    if (_locationServiceDisabled) {
      return _buildErrorScreen(
        title: 'GPS Services Disabled',
        message: 'Please enable location services (GPS) in your system settings to continue.',
        icon: Icons.gps_off_rounded,
      );
    }

    if (_permissionDenied) {
      return _buildErrorScreen(
        title: 'Location Access Required',
        message: 'EcoRoute needs permission to read your GPS coordinate stream to show your location on the map.',
        icon: Icons.location_off_rounded,
      );
    }

    // Default route start coordinates to show map before first GPS lock
    final initialMapCenter = widget.option.pathPoints.isNotEmpty
        ? widget.option.pathPoints.first
        : const LatLng(13.0827, 80.2707);

    final mapCenter = _currentPosition ?? initialMapCenter;

    return Scaffold(
      body: Stack(
        children: [
          // 1. Full screen Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: mapCenter,
              initialZoom: 16.0,
              minZoom: 10,
              maxZoom: 19,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.ecoroute',
                maxZoom: 19,
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: widget.option.pathPoints,
                    strokeWidth: 6.5,
                    color: accent.withValues(alpha: 0.85),
                    borderStrokeWidth: 3.0,
                    borderColor: Colors.white,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  // Destination flag
                  if (widget.option.pathPoints.isNotEmpty)
                    Marker(
                      point: widget.option.pathPoints.last,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            )
                          ],
                          border: Border.all(color: Colors.red, width: 2),
                        ),
                        child: const Icon(
                          Icons.flag_rounded,
                          color: Colors.red,
                          size: 26,
                        ),
                      ),
                    ),
                  // User marker (rendered only if GPS position has resolved)
                  if (_currentPosition != null)
                    Marker(
                      point: _currentPosition!,
                      width: 52,
                      height: 52,
                      child: Transform.rotate(
                        angle: _bearing,
                        child: Container(
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.navigation_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // 2. Searching GPS Signal Overlay (Only overlayed until first coordinates arrive)
          if (_loadingGps)
            Positioned.fill(
              child: Container(
                color: Colors.black45,
                child: Center(
                  child: Card(
                    margin: const EdgeInsets.symmetric(horizontal: 40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    child: const Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 18),
                          Text(
                            'Searching for GPS Signal...',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Please stand outdoors with a clear sky view',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // 3. Top guidance card
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: GlassPanel(
              borderRadius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              gradient: LinearGradient(
                colors: [
                  scheme.surface.withValues(alpha: 0.90),
                  Colors.white.withValues(alpha: 0.82),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      _getGuidanceIcon(),
                      color: scheme.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getGuidanceInstruction(),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (!_loadingGps)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _offRoute
                                  ? 'You are off route (proceed to starting point)'
                                  : _currentStepIndex < _steps.length - 1
                                      ? 'Next instruction in ${_distanceToNextStepMeters.round()}m'
                                      : 'Arriving at destination...',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Bottom panel
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 16,
            right: 16,
            child: GlassPanel(
              borderRadius: 24,
              padding: const EdgeInsets.all(18),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.92),
                  scheme.surface.withValues(alpha: 0.90),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Telemetry Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatDuration(_remainingTimeSeconds),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            '${_remainingDistanceKm.toStringAsFixed(1)} km left • ${_currentSpeedKph.round()} km/h',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.eco_rounded,
                              color: Colors.green,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Saved: ${_carbonSavedGrams.toStringAsFixed(0)}g CO₂',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, thickness: 1),
                  // Control Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Cancel Button
                      IconButton.filledTonal(
                        onPressed: widget.onCancel,
                        icon: const Icon(Icons.close_rounded),
                        tooltip: 'Exit Navigation',
                      ),
                      const SizedBox(width: 12),
                      // Manual Complete Button (Acts as "Arrived" complete)
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _manualComplete,
                          style: FilledButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: const Text(
                            'Complete Journey',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorScreen({
    required String title,
    required String message,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: scheme.error, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: widget.onCancel,
                    child: const Text('Back to Planner'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _initLocation,
                    child: const Text('Retry Settings'),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
