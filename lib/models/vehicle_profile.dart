enum VehicleProfile {
  petrol,
  diesel,
  hybrid,
  electric;

  String get label {
    switch (this) {
      case VehicleProfile.petrol:
        return 'Petrol (Gasoline)';
      case VehicleProfile.diesel:
        return 'Diesel';
      case VehicleProfile.hybrid:
        return 'Hybrid';
      case VehicleProfile.electric:
        return 'Electric (EV)';
    }
  }
}
