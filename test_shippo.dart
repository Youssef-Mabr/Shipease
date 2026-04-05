import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('=== Testing Shippo API ===\n');

  const apiKey = String.fromEnvironment('SHIPPO_API_KEY');
  const baseUrl = 'https://api.goshippo.com';

  if (apiKey.isEmpty) {
    print('SHIPPO_API_KEY is not configured');
    return;
  }

  print('Step 1: Creating shipment to get rates...');

  // Test shipment: Kuala Lumpur (Malaysia) to New York (USA)
  final shipmentData = {
    'address_from': {'city': 'Kuala Lumpur', 'country': 'MY', 'zip': '50000'},
    'address_to': {'city': 'New York', 'country': 'US', 'zip': '10001'},
    'parcels': [
      {
        'length': '30',
        'width': '20',
        'height': '15',
        'distance_unit': 'cm',
        'weight': '5',
        'mass_unit': 'kg',
      },
    ],
    'async': false, // Get rates immediately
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

      print('✅ Success! Shipment created\n');
      print('Shipment ID: ${data['object_id']}\n');

      if (data['rates'] != null && data['rates'] is List) {
        final rates = data['rates'] as List;

        print('📦 Found ${rates.length} shipping rates:\n');
        print('=' * 80);

        for (int i = 0; i < rates.length && i < 10; i++) {
          final rate = rates[i];
          final carrier = rate['provider'] ?? 'Unknown';
          final service =
              rate['servicelevel']?['name'] ??
              rate['servicelevel']?['token'] ??
              'Standard';
          final amount = rate['amount'] ?? '0';
          final currency = rate['currency'] ?? 'USD';
          final days = rate['estimated_days'] ?? 'N/A';

          print('${i + 1}. $carrier - $service');
          print('   Price: $currency $amount');
          print('   Delivery: $days days');
          print('   Rate ID: ${rate['object_id']}');
          print('-' * 80);
        }

        if (rates.length > 10) {
          print('... and ${rates.length - 10} more rates available\n');
        }

        // Find cheapest
        if (rates.isNotEmpty) {
          final cheapest = rates.reduce((a, b) {
            final priceA =
                double.tryParse(a['amount']?.toString() ?? '999999') ?? 999999;
            final priceB =
                double.tryParse(b['amount']?.toString() ?? '999999') ?? 999999;
            return priceA < priceB ? a : b;
          });

          print('\n💰 CHEAPEST OPTION:');
          print(
            '${cheapest['provider']} - ${cheapest['servicelevel']?['name']}',
          );
          print('Price: ${cheapest['currency']} ${cheapest['amount']}');
          print('Delivery: ${cheapest['estimated_days']} days\n');
        }
      } else {
        print('⚠️ No rates found in response');
        print('Full response: ${response.body}\n');
      }
    } else {
      print('❌ Error: ${response.statusCode}');
      print('Response: ${response.body}\n');

      // Try to parse error details
      try {
        final error = jsonDecode(response.body);
        print('\nError Details:');
        print(JsonEncoder.withIndent('  ').convert(error));
      } catch (e) {
        // Response not JSON
      }
    }
  } catch (e) {
    print('❌ Exception: $e');
  }

  print('\n=== Test Complete ===');
}
