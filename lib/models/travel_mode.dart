enum TravelMode {
  car,
  twoWheeler,
  transit,
  walk,
}

extension TravelModeX on TravelMode {
  String get label {
    switch (this) {
      case TravelMode.car:
        return 'Car';
      case TravelMode.twoWheeler:
        return '2-Wheeler';
      case TravelMode.transit:
        return 'Transit';
      case TravelMode.walk:
        return 'Walk';
    }
  }

  String get detail {
    switch (this) {
      case TravelMode.car:
        return 'Best for door-to-door trips';
      case TravelMode.twoWheeler:
        return 'Less fuel, more agility';
      case TravelMode.transit:
        return 'Shared mobility footprint';
      case TravelMode.walk:
        return 'Zero tailpipe emissions';
    }
  }

  double get cruiseSpeedKph {
    switch (this) {
      case TravelMode.car:
        return 31;
      case TravelMode.twoWheeler:
        return 35;
      case TravelMode.transit:
        return 23;
      case TravelMode.walk:
        return 5;
    }
  }
}
