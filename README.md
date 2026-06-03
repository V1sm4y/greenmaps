# EcoRoute

EcoRoute is a Flutter mobile application for low-carbon navigation. Instead of recommending only the fastest route, it searches real locations, fetches road route alternatives, and highlights the option with the lowest estimated carbon emission based on distance, traffic drag, stop-and-go behavior, elevation, and passenger count.

## Why this is a strong project topic

This idea feels familiar because users already understand map routing, but it adds a clear sustainability layer that makes the project stand out. It is practical, easy to present, and expandable into a full production app with authenticated map APIs.

## Current app features

- route planning UI built for mobile
- real location search powered by OpenStreetMap Nominatim
- real road route geometry powered by the public OSRM routing engine
- real map preview using OpenStreetMap with no API key required
- multiple route alternatives: fastest, balanced, and EcoRoute
- Google-style account sign-in with two seeded local accounts
- personalized savings cards showing carbon and fuel impact per user
- carbon estimation engine with traffic, stop, slope, and occupancy adjustments
- weekly impact and emissions insights dashboard
- project methodology screen that explains the algorithm and future roadmap
- polished visual design suitable for a college project presentation

## Tech stack

- Flutter
- Material 3
- `flutter_map`
- `google_fonts` for typography
- `latlong2`
- `http`
- `supabase_flutter`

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

1. Open this folder in PowerShell.
2. Run `flutter pub get`
3. Run `flutter run`

For a browser build, run:

```powershell
flutter build web
python -m http.server 8080 --directory build\web
```

Then open `http://127.0.0.1:8080`.

## Supabase setup

1. Create a Supabase project.
2. Open the SQL editor and run [schema.sql](/C:/Users/visma/OneDrive/Desktop/mad/supabase/schema.sql).
3. Start the app with your project values:

```powershell
flutter run --dart-define=SUPABASE_URL=your-project-url --dart-define=SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```

Without these `--dart-define` values, EcoRoute falls back to local device storage.

## Free map stack used here

- `flutter_map` for the Flutter map widget
- OpenStreetMap tiles for a no-key local setup
- `latlong2` for route coordinates and polyline points
- Nominatim for live place search
- OSRM for real road route geometry and alternative routes

## How the carbon score works

EcoRoute estimates emissions using:

- travel mode base emissions per kilometer
- congestion penalty from traffic index
- stop-and-go penalty from intersections and signals
- elevation penalty for climb-heavy roads
- shared ride savings when more passengers split the footprint

Live route geometry makes the planner useful immediately, while the emissions model stays transparent enough for a student project.

## Production upgrade path

The next upgrade path is straightforward:

1. Move from public no-key endpoints to an authenticated routing provider or hosted OSRM instance.
2. Add production-grade autocomplete with saved places and stronger address disambiguation.
3. Pull live traffic or road-speed signals into the emissions model.
4. Add vehicle profile support such as petrol, diesel, hybrid, and EV.
5. Store trip history and personal carbon savings in Firebase or Supabase.

## Seeded accounts in this build

The current Flutter build includes two seeded Google-style local accounts:

- `asha.raman@gmail.com` with username `asha.raman` and password `asha123`
- `rohan.iyer@gmail.com` with username `rohan.iyer` and password `rohan123`

These profiles use local seeded savings data so you can present account sign-in and personalized impact tracking without configuring a backend.

When Supabase is configured, the app syncs profile stats, settings, and tracked trip history to the database. The seeded username and password check remains local in this build.

## Demo pitch

EcoRoute helps users choose routes that are not only fast, but cleaner. By estimating carbon impact for each available path, the app can recommend a greener journey and show how much CO2 the user saves compared with the default route.
