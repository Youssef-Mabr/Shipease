import 'dart:convert';
import 'package:http/http.dart' as http;

// Test TrackingMore API
void main() async {
  const apiKey = '0kwak7b5-l147-9qez-uwj1-g1beyl15t8gl';
  const baseUrl = 'https://api.trackingmore.com/v4';
  const testTrackingNumber = 'SPXMY068874279171'; // Real delivered tracking

  // Step 1: Create tracking
  print('=== Creating tracking ===');
  final createUrl = Uri.parse('$baseUrl/trackings/create');

  // Try different Shopee courier codes
  final shopeeCodes = ['shopee-my', 'shopeexpress', 'spx-my', 'spx'];
  String? workingCode;

  for (var code in shopeeCodes) {
    print('\nTrying courier code: $code');
    final createResponse = await http.post(
      createUrl,
      headers: {'Tracking-Api-Key': apiKey, 'Content-Type': 'application/json'},
      body: json.encode({
        'tracking_number': testTrackingNumber,
        'courier_code': code,
      }),
    );

    print('Status: ${createResponse.statusCode}');
    print('Response: ${createResponse.body}');

    if (createResponse.statusCode == 200) {
      print('\n✅ SUCCESS with code: $code');
      workingCode = code;
      break;
    }
  }

  if (workingCode == null) {
    print('\n❌ No working courier code found!');
    return;
  }

  // Step 2: Get tracking details
  print('=== Getting tracking details ===');
  await Future.delayed(Duration(seconds: 2)); // Wait for processing

  final getUrl = Uri.parse(
    '$baseUrl/trackings/get?tracking_numbers=$testTrackingNumber',
  );
  final getResponse = await http.get(
    getUrl,
    headers: {'Tracking-Api-Key': apiKey, 'Content-Type': 'application/json'},
  );

  print('Get Status: ${getResponse.statusCode}');
  print('Get Response: ${getResponse.body}');

  if (getResponse.statusCode == 200) {
    final data = json.decode(getResponse.body);
    if (data['code'] == 200 && data['data'] != null) {
      final tracking = data['data'][0];
      print('\n=== Parsed Data ===');
      print('Courier: ${tracking['provider_name']}');
      print('Status: ${tracking['status']}');
      print('Substatus: ${tracking['substatus']}');

      final trackinfo = tracking['origin_info']?['trackinfo'] as List? ?? [];
      print('\nTracking Events: ${trackinfo.length}');
      if (trackinfo.isNotEmpty) {
        print('Latest Event: ${trackinfo[0]['tracking_detail']}');
        print(
          'Date: ${trackinfo[0]['checkpoint_date']} ${trackinfo[0]['checkpoint_time']}',
        );
      }
    }
  }
}
