
class FuelPricingService {
  // In production, fetch from API. For now, use constants with sensible defaults.
  static Future<Map<String, double>> getCurrentFuelPrices() async {
    try {
      // TODO: Implement real API call to fetch current SA fuel prices
      // For MVP, return constants from AppConstants
      return {
        'Petrol 95': 22.50,
        'Petrol 98': 23.40,
        'Diesel': 21.50,
        'E10': 22.00,
        'LPG': 12.50,
      };
    } catch (e) {
      throw Exception('Failed to fetch fuel prices: $e');
    }
  }

  static Future<double> getFuelPrice(String fuelType) async {
    try {
      final prices = await getCurrentFuelPrices();
      return prices[fuelType] ?? 22.50;
    } catch (_) {
      return 22.50;
    }
  }

  static double calculateFuelCost(
    double distanceKm,
    double consumptionLper100km,
    double fuelPrice,
  ) {
    final litersCost = (distanceKm * consumptionLper100km / 100);
    return litersCost * fuelPrice;
  }
}
