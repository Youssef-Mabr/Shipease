import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('=== Testing FedEx API ===\n');

  const apiKey = String.fromEnvironment('FEDEX_API_KEY');
  const secretKey = String.fromEnvironment('FEDEX_SECRET_KEY');
  const accountNumber = String.fromEnvironment('FEDEX_ACCOUNT_NUMBER');
  const baseUrl = 'https://apis.fedex.com';

  if (apiKey.isEmpty || secretKey.isEmpty || accountNumber.isEmpty) {
    print('FedEx environment variables are not configured');
    return;
  }

  try {
    // Step 1: Get OAuth Token
    print('Step 1: Getting OAuth Token...');
    final tokenUrl = Uri.parse('$baseUrl/oauth/token');
    final tokenResponse = await http.post(
      tokenUrl,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'client_credentials',
        'client_id': apiKey,
        'client_secret': secretKey,
      },
    );

    print('Token Status: ${tokenResponse.statusCode}');
    print('Token Response: ${tokenResponse.body}\n');

    if (tokenResponse.statusCode != 200) {
      print('Failed to get token');
      return;
    }

    final tokenData = json.decode(tokenResponse.body);
    final accessToken = tokenData['access_token'];

    // Step 2: Get Rate Quote
    print('Step 2: Getting Rate Quote...');
    final rateUrl = Uri.parse('$baseUrl/rate/v1/rates/quotes');

    final rateBody = {
      "accountNumber": {"value": accountNumber},
      "requestedShipment": {
        "shipper": {
          "address": {
            "postalCode": "50000",
            "countryCode": "MY",
            "city": "Kuala Lumpur",
          },
        },
        "recipient": {
          "address": {
            "postalCode": "10001",
            "countryCode": "US",
            "city": "New York",
          },
        },
        "shipDateStamp": "2026-02-06",
        "pickupType": "DROPOFF_AT_FEDEX_LOCATION",
        "requestedPackageLineItems": [
          {
            "weight": {"units": "LB", "value": 5.0},
            "dimensions": {
              "length": 30,
              "width": 20,
              "height": 15,
              "units": "CM",
            },
          },
        ],
      },
    };

    final rateResponse = await http.post(
      rateUrl,
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
        'X-locale': 'en_US',
      },
      body: json.encode(rateBody),
    );

    print('Rate Status: ${rateResponse.statusCode}');
    print('Rate Response: ${rateResponse.body}');
  } catch (e) {
    print('Error: $e');
  }
}
