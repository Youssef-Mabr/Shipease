import 'dart:convert';
import 'package:http/http.dart' as http;

class ShippoApiService {
  static const String _baseUrl = 'https://api.goshippo.com';
  static const String _apiKey = String.fromEnvironment('SHIPPO_API_KEY');

  /// Get shipping rates from multiple carriers
  /// Returns a list of rate quotes with carrier, service, price, and delivery time
  Future<List<ShippingRate>> getShippingRates({
    required String fromCity,
    required String fromCountryCode,
    required String toCity,
    required String toCountryCode,
    required double weightKg,
    required double lengthCm,
    required double widthCm,
    required double heightCm,
    DateTime? shipDate,
  }) async {
    try {
      if (_apiKey.isEmpty) {
        print('Shippo API key is not configured');
        return [];
      }

      print('📦 Shippo: Getting rates for $fromCity → $toCity');
      print(
        '📦 Weight: ${weightKg}kg, Dimensions: ${lengthCm}x${widthCm}x${heightCm}cm',
      );

      // Get US-specific info if applicable
      final fromInfo = _getCityInfo(fromCity, fromCountryCode);
      final toInfo = _getCityInfo(toCity, toCountryCode);

      // For US shipments, convert to imperial units (Shippo works better with this)
      final bool isUSShipment =
          fromCountryCode.toUpperCase() == 'US' &&
          toCountryCode.toUpperCase() == 'US';

      // Build address objects
      final addressFrom = {
        'city': fromCity,
        'country': fromCountryCode,
        'zip': fromInfo['zip'] ?? '00000',
        'name': 'Sender',
        'street1': '123 Main St', // Required for rates
      };

      final addressTo = {
        'city': toCity,
        'country': toCountryCode,
        'zip': toInfo['zip'] ?? '00000',
        'name': 'Recipient',
        'street1': '456 Oak Ave', // Required for rates
      };

      // Add state for US addresses
      if (fromInfo['state'] != null) {
        addressFrom['state'] = fromInfo['state']!;
      }
      if (toInfo['state'] != null) {
        addressTo['state'] = toInfo['state']!;
      }

      print(
        '📦 From: ${fromCity}, ${fromInfo['state'] ?? fromCountryCode} ${fromInfo['zip']}',
      );
      print(
        '📦 To: ${toCity}, ${toInfo['state'] ?? toCountryCode} ${toInfo['zip']}',
      );

      // Create parcel - use inches/pounds for US shipments
      final parcel = isUSShipment
          ? {
              'length': (lengthCm / 2.54).toStringAsFixed(1), // cm to inches
              'width': (widthCm / 2.54).toStringAsFixed(1),
              'height': (heightCm / 2.54).toStringAsFixed(1),
              'distance_unit': 'in',
              'weight': (weightKg * 2.20462).toStringAsFixed(1), // kg to lbs
              'mass_unit': 'lb',
            }
          : {
              'length': lengthCm.toString(),
              'width': widthCm.toString(),
              'height': heightCm.toString(),
              'distance_unit': 'cm',
              'weight': weightKg.toString(),
              'mass_unit': 'kg',
            };

      // Create shipment to get rates
      final shipmentData = {
        'address_from': addressFrom,
        'address_to': addressTo,
        'parcels': [parcel],
        'async': false, // Get rates immediately
      };

      // Add ship date if provided (format: YYYY-MM-DDThh:mm:ssZ)
      if (shipDate != null) {
        final formattedDate = shipDate.toUtc().toIso8601String();
        shipmentData['shipment_date'] = formattedDate;
        print('📦 Ship date: $formattedDate');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/shipments/'),
        headers: {
          'Authorization': 'ShippoToken $_apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(shipmentData),
      );

      print('📦 Shippo Response Status: ${response.statusCode}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['rates'] != null && data['rates'] is List) {
          final rawRates = data['rates'] as List;

          final rates = rawRates
              .map((rate) => ShippingRate.fromShippoJson(rate))
              .where((rate) => rate.amount > 0) // Filter out invalid rates
              .toList();

          // Sort by price (cheapest first)
          rates.sort((a, b) => a.amount.compareTo(b.amount));

          print('✅ Got ${rates.length} rates from Shippo');
          for (var rate in rates.take(5)) {
            print(
              '   ${rate.carrier} ${rate.serviceName}: \$${rate.amount.toStringAsFixed(2)} (${rate.estimatedDays} days)',
            );
          }

          return rates;
        }
      }

      print('❌ Shippo error: ${response.statusCode}');
      print('Response: ${response.body}');
      return [];
    } catch (e) {
      print('❌ Shippo exception: $e');
      return [];
    }
  }

  /// Get the cheapest rate from available options
  Future<ShippingRate?> getCheapestRate({
    required String fromCity,
    required String fromCountryCode,
    required String toCity,
    required String toCountryCode,
    required double weightKg,
    required double lengthCm,
    required double widthCm,
    required double heightCm,
  }) async {
    final rates = await getShippingRates(
      fromCity: fromCity,
      fromCountryCode: fromCountryCode,
      toCity: toCity,
      toCountryCode: toCountryCode,
      weightKg: weightKg,
      lengthCm: lengthCm,
      widthCm: widthCm,
      heightCm: heightCm,
    );

    return rates.isNotEmpty ? rates.first : null;
  }

  /// Get rates for a specific carrier (e.g., 'fedex', 'dhl_express', 'ups')
  Future<List<ShippingRate>> getRatesForCarrier({
    required String fromCity,
    required String fromCountryCode,
    required String toCity,
    required String toCountryCode,
    required double weightKg,
    required double lengthCm,
    required double widthCm,
    required double heightCm,
    required String carrier,
  }) async {
    final allRates = await getShippingRates(
      fromCity: fromCity,
      fromCountryCode: fromCountryCode,
      toCity: toCity,
      toCountryCode: toCountryCode,
      weightKg: weightKg,
      lengthCm: lengthCm,
      widthCm: widthCm,
      heightCm: heightCm,
    );

    return allRates
        .where(
          (rate) => rate.carrier.toLowerCase().contains(carrier.toLowerCase()),
        )
        .toList();
  }

  /// Get city information including state and zip code
  Map<String, String?> _getCityInfo(String city, String countryCode) {
    final cityLower = city.toLowerCase().trim();
    final country = countryCode.toUpperCase();

    // US cities with state and zip codes
    if (country == 'US') {
      final usCities = {
        'new york': {'state': 'NY', 'zip': '10001'},
        'los angeles': {'state': 'CA', 'zip': '90001'},
        'chicago': {'state': 'IL', 'zip': '60601'},
        'houston': {'state': 'TX', 'zip': '77001'},
        'phoenix': {'state': 'AZ', 'zip': '85001'},
        'philadelphia': {'state': 'PA', 'zip': '19019'},
        'san antonio': {'state': 'TX', 'zip': '78201'},
        'san diego': {'state': 'CA', 'zip': '92101'},
        'dallas': {'state': 'TX', 'zip': '75201'},
        'san jose': {'state': 'CA', 'zip': '95101'},
        'austin': {'state': 'TX', 'zip': '73301'},
        'jacksonville': {'state': 'FL', 'zip': '32099'},
        'fort worth': {'state': 'TX', 'zip': '76101'},
        'columbus': {'state': 'OH', 'zip': '43004'},
        'san francisco': {'state': 'CA', 'zip': '94102'},
        'charlotte': {'state': 'NC', 'zip': '28201'},
        'indianapolis': {'state': 'IN', 'zip': '46201'},
        'seattle': {'state': 'WA', 'zip': '98101'},
        'denver': {'state': 'CO', 'zip': '80201'},
        'washington': {'state': 'DC', 'zip': '20001'},
        'boston': {'state': 'MA', 'zip': '02101'},
        'nashville': {'state': 'TN', 'zip': '37201'},
        'detroit': {'state': 'MI', 'zip': '48201'},
        'portland': {'state': 'OR', 'zip': '97201'},
        'memphis': {'state': 'TN', 'zip': '37501'},
        'miami': {'state': 'FL', 'zip': '33101'},
      };

      return usCities[cityLower] ??
          {'state': 'CA', 'zip': '90001'}; // Default to LA
    }

    // Malaysia cities
    if (country == 'MY') {
      final myCities = {
        'kuala lumpur': {'zip': '50000'},
        'george town': {'zip': '10200'},
        'petaling jaya': {'zip': '46000'},
        'shah alam': {'zip': '40000'},
        'johor bahru': {'zip': '80000'},
      };
      return myCities[cityLower] ?? {'zip': '50000'};
    }

    // Default for other countries
    return {'zip': '00000'};
  }
}

/// Model for shipping rate
class ShippingRate {
  final String carrier;
  final String serviceName;
  final double amount;
  final String currency;
  final int estimatedDays;
  final String? objectId;

  ShippingRate({
    required this.carrier,
    required this.serviceName,
    required this.amount,
    required this.currency,
    required this.estimatedDays,
    this.objectId,
  });

  factory ShippingRate.fromShippoJson(Map<String, dynamic> json) {
    return ShippingRate(
      carrier: json['provider'] ?? 'Unknown',
      serviceName:
          json['servicelevel']?['name'] ??
          json['servicelevel']?['token'] ??
          'Standard',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      currency: json['currency'] ?? 'USD',
      estimatedDays: json['estimated_days'] ?? 0,
      objectId: json['object_id'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'carrier': carrier,
      'serviceName': serviceName,
      'amount': amount,
      'currency': currency,
      'estimatedDays': estimatedDays,
      'objectId': objectId,
    };
  }

  @override
  String toString() {
    return '$carrier $serviceName: $currency $amount (${estimatedDays} days)';
  }
}
