import 'lib/services/shippo_api_service.dart';

void main() async {
  print('=== Testing Fixed Shippo Service ===\n');

  final service = ShippoApiService();

  print('Test: New York → Los Angeles');
  print('Package: 5kg, 30x20x15 cm (realistic box)\n');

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
    );

    if (rates.isNotEmpty) {
      print('\n✅ SUCCESS! Got ${rates.length} rates:\n');
      print('=' * 80);

      for (int i = 0; i < rates.length && i < 10; i++) {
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
      print('❌ Still got 0 rates\n');
    }
  } catch (e, stackTrace) {
    print('❌ Error: $e');
    print('Stack: $stackTrace');
  }

  print('=== Test Complete ===');
}
