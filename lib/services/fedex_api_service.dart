import 'dart:convert';
import 'package:http/http.dart' as http;

class FedExApiService {
  // FedEx API Credentials (Test Environment - Sandbox)
  static const String _apiKey = String.fromEnvironment('FEDEX_API_KEY');
  static const String _secretKey = String.fromEnvironment('FEDEX_SECRET_KEY');
  static const String _accountNumber = String.fromEnvironment(
    'FEDEX_ACCOUNT_NUMBER',
  );
  static const String _baseUrl = 'https://apis-sandbox.fedex.com'; // TEST URL

  String? _accessToken;
  DateTime? _tokenExpiry;

  /// Get OAuth access token
  Future<String?> _getAccessToken() async {
    try {
      if (_apiKey.isEmpty || _secretKey.isEmpty) {
        print('FedEx credentials are not configured');
        return null;
      }

      // Check if we have a valid token
      if (_accessToken != null &&
          _tokenExpiry != null &&
          DateTime.now().isBefore(_tokenExpiry!)) {
        return _accessToken;
      }

      // Request new token
      final url = Uri.parse('$_baseUrl/oauth/token');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'client_credentials',
          'client_id': _apiKey,
          'client_secret': _secretKey,
        },
      );

      print('FedEx OAuth Status: ${response.statusCode}');
      print('FedEx OAuth Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _accessToken = data['access_token'];
        final expiresIn = data['expires_in'] as int? ?? 3600;
        _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
        return _accessToken;
      } else {
        print('Failed to get FedEx access token: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error getting FedEx access token: $e');
      return null;
    }
  }

  /// Get shipping rate from FedEx
  Future<Map<String, dynamic>?> getRate({
    required String senderCountryCode,
    required String senderPostalCode,
    required String senderCity,
    required String receiverCountryCode,
    required String receiverPostalCode,
    required String receiverCity,
    required double weightKg,
    required double lengthCm,
    required double widthCm,
    required double heightCm,
    required DateTime shipDate,
  }) async {
    try {
      if (_accountNumber.isEmpty) {
        print('FedEx account number is not configured');
        return null;
      }

      // Get access token first
      final token = await _getAccessToken();
      if (token == null) {
        print('Failed to get FedEx access token');
        return null;
      }

      // FedEx Rate Quote API endpoint
      final url = Uri.parse('$_baseUrl/rate/v1/rates/quotes');

      // Convert weight to LBS (FedEx uses pounds)
      final weightLbs = weightKg * 2.20462;

      // Build request body according to Comprehensive Rate and Transit Times API docs
      final requestBody = {
        "accountNumber": {"value": _accountNumber},
        "returnTransitTimes": true, // Request transit times
        "requestedShipment": {
          "shipper": {
            "address": {
              "postalCode": senderPostalCode,
              "countryCode": senderCountryCode,
              "city": senderCity,
            },
          },
          "recipient": {
            "address": {
              "postalCode": receiverPostalCode,
              "countryCode": receiverCountryCode,
              "city": receiverCity,
            },
          },
          "shipDateStamp": shipDate.toIso8601String().split('T')[0],
          "pickupType": "DROPOFF_AT_FEDEX_LOCATION",
          "packagingType": "YOUR_PACKAGING", // Specify packaging type
          "requestedPackageLineItems": [
            {
              "weight": {"units": "LB", "value": weightLbs},
              "dimensions": {
                "length": lengthCm.toInt(),
                "width": widthCm.toInt(),
                "height": heightCm.toInt(),
                "units": "CM",
              },
            },
          ],
        },
      };

      print('FedEx Rate Request URL: $url');
      print('FedEx Rate Request Body: ${json.encode(requestBody)}');

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'X-locale': 'en_US',
        },
        body: json.encode(requestBody),
      );

      print('FedEx Rate Status: ${response.statusCode}');
      print('FedEx Rate Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return _parseRateResponse(data);
      } else {
        print('FedEx Rate Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error getting FedEx rate: $e');
      return null;
    }
  }

  /// Parse FedEx rate response
  Map<String, dynamic>? _parseRateResponse(Map<String, dynamic> data) {
    try {
      final output = data['output'];
      if (output == null) return null;

      final rateReplyDetails = output['rateReplyDetails'] as List?;
      if (rateReplyDetails == null || rateReplyDetails.isEmpty) {
        return null;
      }

      // Get the first (usually cheapest) rate option
      final firstRate = rateReplyDetails[0];
      final ratedShipmentDetails = firstRate['ratedShipmentDetails'] as List?;

      if (ratedShipmentDetails == null || ratedShipmentDetails.isEmpty) {
        return null;
      }

      final shipmentRateDetail = ratedShipmentDetails[0]['shipmentRateDetail'];
      final totalNetCharge = shipmentRateDetail['totalNetCharge'];
      final currency = shipmentRateDetail['currency'];

      // Get service type and delivery date
      final serviceType =
          firstRate['serviceType'] ?? 'FEDEX_INTERNATIONAL_PRIORITY';
      final operationalDetail = firstRate['operationalDetail'];
      final transitTime =
          operationalDetail?['deliveryDate'] ??
          operationalDetail?['transitTime'];

      return {
        'price': totalNetCharge?.toDouble() ?? 0.0,
        'currency': currency ?? 'USD',
        'serviceType': serviceType,
        'transitTime': transitTime ?? '3-5 business days',
      };
    } catch (e) {
      print('Error parsing FedEx rate response: $e');
      return null;
    }
  }
}
