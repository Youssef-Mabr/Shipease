import 'lib/services/shippo_api_service.dart';
import 'lib/services/fedex_api_service.dart';

void main() async {
  print('🚀 Testing Shippo and FedEx APIs...\n');

  // Test parameters: US -> US (Domestic - better for FedEx sandbox testing)
  final testData = {
    'fromCity': 'New York',
    'fromCountryCode': 'US',
    'toCity': 'Los Angeles',
    'toCountryCode': 'US',
    'weightKg': 2.0,
    'lengthCm': 30.0,
    'widthCm': 20.0,
    'heightCm': 15.0,
    'shipDate': DateTime.now().add(Duration(days: 1)),
  };

  print('📦 Test Package Details:');
  print('   From: ${testData['fromCity']}, ${testData['fromCountryCode']}');
  print('   To: ${testData['toCity']}, ${testData['toCountryCode']}');
  print('   Weight: ${testData['weightKg']} kg');
  print(
    '   Dimensions: ${testData['lengthCm']}x${testData['widthCm']}x${testData['heightCm']} cm',
  );
  print('   Ship Date: ${testData['shipDate']}\n');

  // Test Shippo API
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  print('📮 TESTING SHIPPO API (Test Key)');
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

  try {
    final shippoService = ShippoApiService();
    final shippoRates = await shippoService.getShippingRates(
      fromCity: testData['fromCity'] as String,
      fromCountryCode: testData['fromCountryCode'] as String,
      toCity: testData['toCity'] as String,
      toCountryCode: testData['toCountryCode'] as String,
      weightKg: testData['weightKg'] as double,
      lengthCm: testData['lengthCm'] as double,
      widthCm: testData['widthCm'] as double,
      heightCm: testData['heightCm'] as double,
      shipDate: testData['shipDate'] as DateTime,
    );

    if (shippoRates.isNotEmpty) {
      print('✅ SUCCESS! Got ${shippoRates.length} rates from Shippo:\n');
      for (var i = 0; i < shippoRates.length; i++) {
        final rate = shippoRates[i];
        print('   ${i + 1}. ${rate.carrier} - ${rate.serviceName}');
        print('      💰 Price: ${rate.amount} ${rate.currency}');
        print('      📅 Delivery: ${rate.estimatedDays} days');
        print('      🔑 Provider: Shippo API');
        print('');
      }
    } else {
      print('⚠️  No rates returned from Shippo');
    }
  } catch (e) {
    print('❌ ERROR calling Shippo API:');
    print('   $e\n');
  }

  // Test FedEx API
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  print('📦 TESTING FEDEX API (Production Key)');
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

  try {
    final fedexService = FedExApiService();

    // Helper function to get postal codes
    String getPostalCode(String city, String countryCode) {
      final usCities = {
        'New York': '10001',
        'Los Angeles': '90001',
        'Chicago': '60601',
        'Houston': '77001',
        'Miami': '33101',
      };

      final myCities = {
        'Kuala Lumpur': '50000',
        'George Town': '10000',
        'Ipoh': '30000',
        'Shah Alam': '40000',
        'Petaling Jaya': '46000',
      };

      if (countryCode.toUpperCase() == 'US') {
        return usCities[city] ?? '10001';
      } else if (countryCode.toUpperCase() == 'MY') {
        return myCities[city] ?? '50000';
      }
      return '00000';
    }

    final fedexResult = await fedexService.getRate(
      senderCountryCode: testData['fromCountryCode'] as String,
      senderPostalCode: getPostalCode(
        testData['fromCity'] as String,
        testData['fromCountryCode'] as String,
      ),
      senderCity: testData['fromCity'] as String,
      receiverCountryCode: testData['toCountryCode'] as String,
      receiverPostalCode: getPostalCode(
        testData['toCity'] as String,
        testData['toCountryCode'] as String,
      ),
      receiverCity: testData['toCity'] as String,
      weightKg: testData['weightKg'] as double,
      lengthCm: testData['lengthCm'] as double,
      widthCm: testData['widthCm'] as double,
      heightCm: testData['heightCm'] as double,
      shipDate: testData['shipDate'] as DateTime,
    );

    if (fedexResult != null && fedexResult['price'] != null) {
      print('✅ SUCCESS! Got rate from FedEx:\n');
      print('   1. FedEx ${fedexResult['serviceType'] ?? 'Express'}');
      print(
        '      💰 Price: ${fedexResult['price']} ${fedexResult['currency'] ?? 'USD'}',
      );
      print('      📅 Delivery: ${fedexResult['transitTime'] ?? '2-3'} days');
      print('      🔑 Provider: FedEx Production API');
      print('');
    } else {
      print('⚠️  No rate returned from FedEx (result was null or incomplete)');
      print('   Raw result: $fedexResult\n');
    }
  } catch (e, stackTrace) {
    print('❌ ERROR calling FedEx API:');
    print('   $e');
    print('   Stack trace: $stackTrace\n');
  }

  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  print('✨ Test Complete!');
  print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
}
