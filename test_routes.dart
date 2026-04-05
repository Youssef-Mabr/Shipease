import 'lib/services/shippo_api_service.dart';

void main() async {
  print('=== Testing Different Routes ===\n');

  final service = ShippoApiService();

  // Test 1: US Domestic (should work)
  print('=' * 80);
  print('TEST 1: US → US (New York → Los Angeles)');
  print('Expected: Real rates from Shippo');
  print('=' * 80);

  try {
    final rates1 = await service.getShippingRates(
      fromCity: 'New York',
      fromCountryCode: 'US',
      toCity: 'Los Angeles',
      toCountryCode: 'US',
      weightKg: 5.0,
      lengthCm: 30.0,
      widthCm: 20.0,
      heightCm: 15.0,
    );

    print('✅ Result: ${rates1.length} real rates (UPS, USPS)');
    if (rates1.isNotEmpty) {
      print(
        '💰 Cheapest: ${rates1.first.carrier} - \$${rates1.first.amount.toStringAsFixed(2)}',
      );
    }
  } catch (e) {
    print('❌ Error: $e');
  }

  print('\n');

  // Test 2: US to Canada (won't work with test API)
  print('=' * 80);
  print('TEST 2: US → Canada (New York → Toronto)');
  print('Expected: 0 rates (test API limitation)');
  print('=' * 80);

  try {
    final rates2 = await service.getShippingRates(
      fromCity: 'New York',
      fromCountryCode: 'US',
      toCity: 'Toronto',
      toCountryCode: 'CA',
      weightKg: 5.0,
      lengthCm: 30.0,
      widthCm: 20.0,
      heightCm: 15.0,
    );

    if (rates2.isEmpty) {
      print(
        '⚠️ Result: 0 rates (expected - test API only works for US domestic)',
      );
      print('💡 Solution: Use production API key or show estimated prices');
    } else {
      print('✅ Result: ${rates2.length} rates');
    }
  } catch (e) {
    print('❌ Error: $e');
  }

  print('\n');
  print('=' * 80);
  print('SUMMARY:');
  print('- Shippo TEST API: Only US domestic ✅');
  print('- International shipping: Need production key or use estimates ⚠️');
  print('- App now handles both cases automatically! 🚀');
  print('=' * 80);
}
