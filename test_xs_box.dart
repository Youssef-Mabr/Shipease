import 'lib/services/shippo_api_service.dart';

void main() async {
  print('=== Testing XS Box Dimensions (Fixed) ===\n');

  final service = ShippoApiService();

  print('Test: New York → Los Angeles');
  print('XS Box: 120mm x 120mm x 50mm = 12cm x 12cm x 5cm');
  print('Weight: 1kg\n');

  try {
    final rates = await service.getShippingRates(
      fromCity: 'New York',
      fromCountryCode: 'US',
      toCity: 'Los Angeles',
      toCountryCode: 'US',
      weightKg: 1.0,
      lengthCm: 12.0, // 120mm converted to cm
      widthCm: 12.0, // 120mm converted to cm
      heightCm: 5.0, // 50mm converted to cm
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
      print('❌ Got 0 rates\n');
    }
  } catch (e, stackTrace) {
    print('❌ Error: $e');
    print('Stack: $stackTrace');
  }

  print('=== Test Complete ===');
}
