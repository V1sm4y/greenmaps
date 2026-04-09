# EcoRoute

EcoRoute is a Flutter mobile application prototype for low-carbon navigation. Instead of recommending only the fastest route, it compares alternative paths and highlights the one with the lowest estimated carbon emission based on distance, congestion, stop-and-go traffic, elevation, and passenger count.

## Why this is a strong project topic

This idea feels familiar because users already understand map routing, but it adds a clear sustainability layer that makes the project stand out. It is practical, easy to explain in a demo, and expandable into a full production app with live map APIs.

## Current prototype features

- route planning UI built for mobile
- multiple route alternatives: fastest, balanced, and EcoRoute
- carbon estimation engine with traffic, stop, slope, and occupancy adjustments
- weekly impact and emissions insights dashboard
- project methodology screen that explains the algorithm and future roadmap
- polished visual design suitable for a college project demo

## Tech stack

- Flutter
- Material 3
- `google_fonts` for typography

## Project structure

```text
lib/
  app.dart
  data/
  models/
  presentation/
    screens/
    widgets/
  services/
  theme/
```

## How to run

Flutter was not installed in this workspace, so the native Android and iOS runner folders could not be generated here. Once Flutter is installed on your machine:

1. Open this folder in PowerShell.
2. Run `.\setup_flutter.ps1`
3. Run `flutter run`

The setup script safely generates the missing platform folders, restores the custom app code, and runs `flutter pub get`.

## How the carbon score works

The prototype estimates emissions using:

- travel mode base emissions per kilometer
- congestion penalty from traffic index
- stop-and-go penalty from intersections and signals
- elevation penalty for climb-heavy roads
- shared ride savings when more passengers split the footprint

This keeps the demo realistic enough to discuss, while still being simple enough for a student project.

## Turning this into a real maps product

The next upgrade path is straightforward:

1. Integrate Google Routes or Directions API for real alternative paths and ETA.
2. Use Google Places API for origin and destination search.
3. Pull live traffic or road-speed signals into the emissions model.
4. Add vehicle profile support such as petrol, diesel, hybrid, and EV.
5. Store trip history and personal carbon savings in Firebase or Supabase.

## Demo pitch

EcoRoute helps users choose routes that are not only fast, but cleaner. By estimating carbon impact for each available path, the app can recommend a greener journey and show how much CO2 the user saves compared with the default route.
