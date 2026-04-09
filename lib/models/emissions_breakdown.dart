class EmissionsBreakdown {
  const EmissionsBreakdown({
    required this.baseGrams,
    required this.trafficPenaltyGrams,
    required this.stopAndGoPenaltyGrams,
    required this.elevationPenaltyGrams,
    required this.sharedRideSavingsGrams,
  });

  final int baseGrams;
  final int trafficPenaltyGrams;
  final int stopAndGoPenaltyGrams;
  final int elevationPenaltyGrams;
  final int sharedRideSavingsGrams;

  int get totalGrams {
    final total = baseGrams +
        trafficPenaltyGrams +
        stopAndGoPenaltyGrams +
        elevationPenaltyGrams -
        sharedRideSavingsGrams;
    return total < 0 ? 0 : total;
  }
}
