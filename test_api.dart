import 'dart:convert';
import 'package:http/http.dart' as http;

// Simple test to verify Track123 API is working
void main() async {
  const apiKey = String.fromEnvironment('TRACK123_API_KEY');
  const baseUrl = 'https://api.track123.com/gateway/open-api';

  if (apiKey.isEmpty) {
    print('TRACK123_API_KEY is not configured');
    return;
  }

  // Test 1: Get list of supported carriers
  print('=== TEST 1: Get Carriers List ===');

  try {
    final couriersUrl = Uri.parse('$baseUrl/tk/v2.1/courier/list');
    final couriersResponse = await http.get(
      couriersUrl,
      headers: {
        'Track123-Api-Secret': apiKey,
        'Content-Type': 'application/json',
      },
    );

    print('Carriers Status: ${couriersResponse.statusCode}');
    if (couriersResponse.statusCode == 200) {
      final data = json.decode(couriersResponse.body);
      final couriers = data['data'] as List;

      // Find Shopee couriers
      print('\n=== Shopee Couriers ===');
      for (var courier in couriers) {
        if (courier['name'].toString().toLowerCase().contains('shopee') ||
            courier['courierCode'].toString().toLowerCase().contains(
              'shopee',
            ) ||
            courier['courierCode'].toString().toLowerCase().contains('spx')) {
          print('Name: ${courier['name']}');
          print('Code: ${courier['courierCode']}');
          print('---');
        }
      }
    }
  } catch (e) {
    print('Couriers Error: $e');
  }

  // Test 2: Register/Import tracking
  print('\n=== TEST 2: Register/Import tracking ===');
  const testTrackingNumber =
      'SPXMY068874279171'; // Real tracking from screenshot

  try {
    final importUrl = Uri.parse('$baseUrl/tk/v2/track/import');
    final importResponse = await http.post(
      importUrl,
      headers: {
        'Track123-Api-Secret': apiKey,
        'Content-Type': 'application/json',
      },
      body: json.encode([
        {'trackNo': testTrackingNumber, 'courierCode': 'spx'},
      ]),
    );

    print('Import Status: ${importResponse.statusCode}');
    print('Import Response: ${importResponse.body}');

    if (importResponse.statusCode == 200) {
      final data = json.decode(importResponse.body);
      print('Import Result:');
      print('Code: ${data['code']}');
      print('Accepted: ${data['data']['accepted']}');
      print('Rejected: ${data['data']['rejected']}');

      // Step 2: Retrack to force fresh data fetch from courier
      print('\n=== TEST 2: Retrack to fetch latest data ===');
      await Future.delayed(Duration(seconds: 1));

      final retrackUrl = Uri.parse('$baseUrl/tk/v2/track/retrack');
      final retrackResponse = await http.post(
        retrackUrl,
        headers: {
          'Track123-Api-Secret': apiKey,
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'trackNoInfos': [
            {'trackNo': testTrackingNumber},
          ],
        }),
      );

      print('Retrack Status: ${retrackResponse.statusCode}');
      print('Retrack Response: ${retrackResponse.body}');

      // Step 3: Query the tracking info
      print('\n=== TEST 3: Query tracking info ===');
      await Future.delayed(
        Duration(seconds: 3),
      ); // Wait for retrack to complete

      final queryUrl = Uri.parse('$baseUrl/tk/v2.1/track/query');
      final queryResponse = await http.post(
        queryUrl,
        headers: {
          'Track123-Api-Secret': apiKey,
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'trackNoInfos': [
            {'trackNo': testTrackingNumber},
          ],
          'getCheckpoint': true, // Request checkpoint/tracking events
        }),
      );

      print('Query Status: ${queryResponse.statusCode}');
      print('Query Response: ${queryResponse.body}');

      // Try getting detailed tracking info using the ID
      if (queryResponse.statusCode == 200) {
        final queryData = json.decode(queryResponse.body);
        if (queryData['code'] == '00000') {
          final content = queryData['data']['accepted']['content'];
          if (content != null && (content as List).isNotEmpty) {
            final trackingId = content[0]['id'];
            print('\n=== TEST 3: Get detailed tracking by ID ===');
            print('Tracking ID: $trackingId');

            // Try different endpoint for detailed tracking
            final detailUrl = Uri.parse('$baseUrl/tk/v2.1/track/detail');
            final detailResponse = await http.post(
              detailUrl,
              headers: {
                'Track123-Api-Secret': apiKey,
                'Content-Type': 'application/json',
              },
              body: json.encode({'trackingId': trackingId}),
            );

            print('Detail Status: ${detailResponse.statusCode}');
            print('Detail Response: ${detailResponse.body}');
          }
        }
      }
    }
  } catch (e) {
    print('Error: $e');
  }
}
