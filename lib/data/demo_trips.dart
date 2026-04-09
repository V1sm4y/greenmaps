import 'package:ecoroute/models/travel_mode.dart';

class DemoTripTemplate {
  const DemoTripTemplate({
    required this.label,
    required this.origin,
    required this.destination,
    required this.mode,
    this.passengers = 1,
  });

  final String label;
  final String origin;
  final String destination;
  final TravelMode mode;
  final int passengers;
}

const demoTripTemplates = <DemoTripTemplate>[
  DemoTripTemplate(
    label: 'Anna Nagar to Guindy',
    origin: 'Anna Nagar',
    destination: 'Guindy',
    mode: TravelMode.car,
  ),
  DemoTripTemplate(
    label: 'T. Nagar to OMR',
    origin: 'T. Nagar',
    destination: 'OMR IT Park',
    mode: TravelMode.twoWheeler,
  ),
  DemoTripTemplate(
    label: 'Adyar to Central',
    origin: 'Adyar',
    destination: 'Chennai Central',
    mode: TravelMode.transit,
  ),
  DemoTripTemplate(
    label: 'Campus to Metro',
    origin: 'College Campus',
    destination: 'Metro Station',
    mode: TravelMode.walk,
  ),
];
