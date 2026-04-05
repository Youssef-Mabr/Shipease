import 'lib/services/shippo_api_service.dart';

void main() async {
  print('=== Testing Ship Date Parameter ===\n');

  final service = ShippoApiService();

  // Test with future ship date (Feb 10, 2026)
  final shipDate = DateTime(2026, 2, 10);

  print('Test: New York → Los Angeles');
  print('Ship Date: ${shipDate.year}-${shipDate.month}-${shipDate.day}');
  print('Package: 5kg, 30x20x15 cm\n');

  try {
    final rates = await service.getShippingRates(
      fromCity: 'New York',
      fromCountryCode: 'US',
      toCity: 'Los Angeles',
      toCountryCode: 'US',
      weightKg: 5.0,
      lengthCm: 30.0,
      widthCm: 20.0,
      heightCm: 15.0,
      shipDate: shipDate,
    );

    if (rates.isNotEmpty) {
      print('\n✅ SUCCESS! Got ${rates.length} rates with ship date:\n');
      print('=' * 80);

      for (int i = 0; i < rates.length && i < 5; i++) {
        final rate = rates[i];
        print('${i + 1}. ${rate.carrier} - ${rate.serviceName}');
        print('   Price: ${rate.currency} ${rate.amount.toStringAsFixed(2)}');
        print('   Delivery: ${rate.estimatedDays} days');
        print('-' * 80);
      }

      print('\n💰 Cheapest: ${rates.first.carrier} ${rates.first.serviceName}');
      print(
        'Price: ${rates.first.currency} ${rates.first.amount.toStringAsFixed(2)}',
      );
      print('Delivery: ${rates.first.estimatedDays} days\n');
    } else {
      print('❌ Got 0 rates\n');
    }
  } catch (e) {
    print('❌ Error: $e');
  }

  print('=== Test Complete ===');
}
