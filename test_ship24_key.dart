import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('=== Testing Ship24 API Key ===\n');

  const apiKey = 'apik_1GArQqAm2ATdV2MBafrhn9CbjoeLN8';
  const baseUrl = 'https://api.ship24.com/public/v1';

  // Test tracking a Shopee Express package
  const trackingNumber = 'SPXMY061210705652';

  print('Testing tracking number: $trackingNumber\n');

  try {
    // Ship24 uses POST request to track
    final response = await http.post(
      Uri.parse('$baseUrl/trackers/track'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'trackingNumber': trackingNumber}),
    );

    print('Status Code: ${response.statusCode}');
    print('Response Body:\n${response.body}\n');

    if (response.statusCode == 200 || response.statusCode == 201) {
      print('✅ API KEY WORKS!\n');

      final data = jsonDecode(response.body);
      print('Parsed response: ${JsonEncoder.withIndent('  ').convert(data)}');
    } else if (response.statusCode == 401) {
      print('❌ API key is invalid!');
    } else {
      print('⚠️ Unexpected status: ${response.statusCode}');
    }
  } catch (e) {
    print('❌ Error: $e');
  }
}
