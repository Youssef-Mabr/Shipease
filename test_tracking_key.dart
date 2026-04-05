import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('=== Testing TrackingMore API Key ===\n');

  const apiKey = '0kwak7b5-l147-9qez-uwj1-g1beyl15t8gl';
  const baseUrl = 'https://api.trackingmore.com/v4';

  // Test 1: Simple GET request
  print('Test 1: Getting tracking info...');

  try {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/trackings/get?tracking_numbers=SPXMY061210705652&courier_code=spx-my',
      ),
      headers: {'Tracking-Api-Key': apiKey, 'Content-Type': 'application/json'},
    );

    print('Status: ${response.statusCode}');
    print('Response: ${response.body}\n');

    if (response.statusCode == 401) {
      print('❌ API KEY IS INVALID OR EXPIRED!\n');
      print('Solutions:');
      print('1. Go to https://www.trackingmore.com/');
      print('2. Sign up or login');
      print('3. Go to API Settings');
      print('4. Get new API key');
      print('5. Paste it to update the app\n');
    } else if (response.statusCode == 200) {
      print('✅ API key works!\n');
      final data = jsonDecode(response.body);
      print('Data: $data');
    } else {
      print('⚠️ Unexpected status: ${response.statusCode}');
    }
  } catch (e) {
    print('❌ Error: $e');
  }
}
