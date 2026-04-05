import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('=== Testing Shippo API - Carrier Accounts ===\n');

  const apiKey = String.fromEnvironment('SHIPPO_API_KEY');
  const baseUrl = 'https://api.goshippo.com';

  if (apiKey.isEmpty) {
    print('SHIPPO_API_KEY is not configured');
    return;
  }

  print('Step 1: Checking available carrier accounts...\n');

  try {
    final response = await http.get(
      Uri.parse('$baseUrl/carrier_accounts/'),
      headers: {
        'Authorization': 'ShippoToken $apiKey',
        'Content-Type': 'application/json',
      },
    );

    print('Response Status: ${response.statusCode}\n');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data['results'] != null && data['results'] is List) {
        final accounts = data['results'] as List;

        print('✅ Found ${accounts.length} carrier accounts:\n');
        print('=' * 80);

        for (var account in accounts) {
          print('Carrier: ${account['carrier']}');
          print('Service: ${account['account_id']}');
          print('Active: ${account['active']}');
          print('Test: ${account['test']}');
          print('-' * 80);
        }

        if (accounts.isEmpty) {
          print('⚠️ No carrier accounts configured!');
          print('This is normal for Shippo test accounts.');
          print('\nShippo test accounts can still get rates from:');
          print('- USPS (US Postal Service)');
          print('- FedEx');
          print('- UPS');
          print('- DHL Express');
          print('\nBut only for US domestic shipments in test mode.\n');
        }
      } else {
        print('Response: ${response.body}\n');
      }
    } else {
      print('❌ Error: ${response.statusCode}');
      print('Response: ${response.body}\n');
    }
  } catch (e) {
    print('❌ Exception: $e');
  }

  print('\n' + '=' * 80);
  print('Step 2: Testing US domestic shipment (works in test mode)...\n');

  final shipmentData = {
    'address_from': {
      'name': 'Test Sender',
      'street1': '215 Clayton St',
      'city': 'San Francisco',
      'state': 'CA',
      'zip': '94117',
      'country': 'US',
    },
    'address_to': {
      'name': 'Test Receiver',
      'street1': '1092 Indian Summer Ct',
      'city': 'San Jose',
      'state': 'CA',
      'zip': '95122',
      'country': 'US',
    },
    'parcels': [
      {
        'length': '5',
        'width': '5',
        'height': '5',
        'distance_unit': 'in',
        'weight': '2',
        'mass_unit': 'lb',
      },
    ],
    'async': false,
  };

  try {
    final response = await http.post(
      Uri.parse('$baseUrl/shipments/'),
      headers: {
        'Authorization': 'ShippoToken $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(shipmentData),
    );

    print('Response Status: ${response.statusCode}\n');

    if (response.statusCode == 201 || response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print('✅ Shipment created: ${data['object_id']}\n');

      if (data['rates'] != null && data['rates'] is List) {
        final rates = data['rates'] as List;

        print('📦 Found ${rates.length} shipping rates:\n');
        print('=' * 80);

        for (int i = 0; i < rates.length && i < 15; i++) {
          final rate = rates[i];
          final carrier = rate['provider'] ?? 'Unknown';
          final service = rate['servicelevel']?['name'] ?? 'Standard';
          final amount = rate['amount'] ?? '0';
          final currency = rate['currency'] ?? 'USD';
          final days = rate['estimated_days'] ?? 'N/A';

          print('${i + 1}. $carrier - $service');
          print('   Price: $currency $amount');
          print('   Delivery: $days days');
          print('-' * 80);
        }

        if (rates.isNotEmpty) {
          final cheapest = rates.reduce((a, b) {
            final priceA =
                double.tryParse(a['amount']?.toString() ?? '999999') ?? 999999;
            final priceB =
                double.tryParse(b['amount']?.toString() ?? '999999') ?? 999999;
            return priceA < priceB ? a : b;
          });

          print(
            '\n💰 CHEAPEST: ${cheapest['provider']} - ${cheapest['servicelevel']?['name']}',
          );
          print(
            'Price: ${cheapest['currency']} ${cheapest['amount']} (${cheapest['estimated_days']} days)\n',
          );
        }
      } else {
        print('⚠️ No rates available');
      }
    } else {
      print('❌ Error: ${response.statusCode}');
      print('Response: ${response.body}\n');
    }
  } catch (e) {
    print('❌ Exception: $e');
  }

  print('\n=== Test Complete ===');
  print('\n📌 NOTE: Shippo test accounts only work for:');
  print('   - US domestic shipments (US → US)');
  print('   - For international shipping, you need:');
  print('     1. Production API key OR');
  print('     2. Configure carrier accounts in Shippo dashboard\n');
}
