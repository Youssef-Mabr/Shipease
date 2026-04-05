import 'dart:convert';
import 'package:http/http.dart' as http;

class AIPredictionService {
  // Cloud Run URL - works from anywhere!
  static const String _baseUrl =
      'https://shipease-ml-api-gwm2fwp77a-uc.a.run.app';

  static const Duration _timeout = Duration(seconds: 30);

  // ─── Health ──────────────────────────────────────────────────────────────
  Future<bool> checkServerHealth() async {
    try {
      print('Checking health at: $_baseUrl/health');
      final response = await http
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(_timeout);
      print('Health response status: ${response.statusCode}');
      print('Health response body: ${response.body}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Check if server is healthy (model will load on first prediction)
        bool isHealthy = data['status'] == 'healthy';
        print('Is healthy: $isHealthy');
        return isHealthy;
      }
      return false;
    } catch (e) {
      print('Health check error: $e');
      return false;
    }
  }

  // ─── Countries ───────────────────────────────────────────────────────────
  Future<List<String>> fetchCountries() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/countries'))
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['countries']);
      }
      return fallbackCountries;
    } catch (_) {
      return fallbackCountries;
    }
  }

  // ─── Cities ──────────────────────────────────────────────────────────────
  Future<List<String>> fetchCities(String country) async {
    try {
      final response = await http
          .get(
            Uri.parse(
              '$_baseUrl/cities?country=${Uri.encodeComponent(country)}',
            ),
          )
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['cities']);
      }
      return _fallbackCities[country] ?? [];
    } catch (_) {
      return _fallbackCities[country] ?? [];
    }
  }

  // ─── Single Prediction ───────────────────────────────────────────────────
  Future<Map<String, dynamic>?> predictShippingCost({
    required String originCountry,
    required String destinationCountry,
    required double weightKg,
    required double lengthCm,
    required double widthCm,
    required double heightCm,
    required String serviceType,
    bool isFragile = false,
    bool isInsured = false,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/predict'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'origin_country': originCountry,
              'destination_country': destinationCountry,
              'weight_kg': weightKg,
              'length_cm': lengthCm,
              'width_cm': widthCm,
              'height_cm': heightCm,
              'service_type': serviceType,
              'is_fragile': isFragile,
              'is_insured': isInsured,
            }),
          )
          .timeout(_timeout);
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (_) {
      return null;
    }
  }

  // ─── Date Range Prediction ────────────────────────────────────────────────
  Future<Map<String, dynamic>?> predictDateRange({
    required String originCountry,
    required String originCity,
    required String destinationCountry,
    required String destinationCity,
    required double weightKg,
    required double lengthCm,
    required double widthCm,
    required double heightCm,
    required DateTime startDate,
    required DateTime endDate,
    bool isFragile = false,
    bool isInsured = false,
  }) async {
    try {
      String _fmt(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final url = '$_baseUrl/predict-range';
      print('Making prediction request to: $url');
      print('Origin: $originCity, $originCountry');
      print('Destination: $destinationCity, $destinationCountry');

      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'origin_country': originCountry,
              'origin_city': originCity,
              'destination_country': destinationCountry,
              'destination_city': destinationCity,
              'weight_kg': weightKg,
              'length_cm': lengthCm,
              'width_cm': widthCm,
              'height_cm': heightCm,
              'start_date': _fmt(startDate),
              'end_date': _fmt(endDate),
              'is_fragile': isFragile,
              'is_insured': isInsured,
            }),
          )
          .timeout(_timeout);

      print('Prediction response status: ${response.statusCode}');
      print('Prediction response body: ${response.body}');

      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (e) {
      print('Prediction error: $e');
      return null;
    }
  }

  // ─── Market Conditions (live factors) ───────────────────────────────────
  /// Returns current real-time pricing factors from /market-conditions.
  /// Includes: fuel surcharge (EIA), seasonal demand, FX conditions.
  Future<Map<String, dynamic>?> fetchMarketConditions({
    String originCountry = '',
    String destinationCountry = '',
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/market-conditions').replace(
        queryParameters: {
          if (originCountry.isNotEmpty) 'origin_country': originCountry,
          if (destinationCountry.isNotEmpty)
            'destination_country': destinationCountry,
        },
      );
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (_) {
      return null;
    }
  }

  // ─── Fallback (offline) ───────────────────────────────────────────────────
  static const Map<String, List<String>> _fallbackCities = {
    'Argentina': ['Buenos Aires', 'Córdoba', 'Rosario', 'Mendoza'],
    'Australia': ['Sydney', 'Melbourne', 'Brisbane', 'Perth', 'Adelaide'],
    'Austria': ['Vienna', 'Graz', 'Linz', 'Salzburg'],
    'Bangladesh': ['Dhaka', 'Chittagong', 'Sylhet', 'Khulna'],
    'Belgium': ['Brussels', 'Antwerp', 'Ghent', 'Liège'],
    'Brazil': [
      'São Paulo',
      'Rio de Janeiro',
      'Brasília',
      'Salvador',
      'Fortaleza',
    ],
    'Canada': ['Toronto', 'Vancouver', 'Montreal', 'Calgary', 'Ottawa'],
    'Chile': ['Santiago', 'Valparaíso', 'Concepción', 'Antofagasta'],
    'China': ['Beijing', 'Shanghai', 'Guangzhou', 'Shenzhen', 'Chengdu'],
    'Egypt': ['Cairo', 'Alexandria', 'Giza', 'Luxor'],
    'France': ['Paris', 'Marseille', 'Lyon', 'Toulouse', 'Nice'],
    'Germany': ['Berlin', 'Hamburg', 'Munich', 'Frankfurt', 'Cologne'],
    'Hong Kong': ['Hong Kong'],
    'India': [
      'Mumbai',
      'Delhi',
      'Bangalore',
      'Chennai',
      'Kolkata',
      'Hyderabad',
    ],
    'Indonesia': ['Jakarta', 'Surabaya', 'Bandung', 'Medan', 'Bali'],
    'Italy': ['Rome', 'Milan', 'Naples', 'Turin', 'Florence'],
    'Japan': ['Tokyo', 'Osaka', 'Kyoto', 'Nagoya', 'Fukuoka'],
    'Kenya': ['Nairobi', 'Mombasa', 'Kisumu', 'Nakuru'],
    'Malaysia': [
      'Kuala Lumpur',
      'Penang',
      'Johor Bahru',
      'Kota Kinabalu',
      'Kuching',
    ],
    'Mexico': ['Mexico City', 'Guadalajara', 'Monterrey', 'Puebla', 'Tijuana'],
    'Morocco': ['Casablanca', 'Rabat', 'Marrakech', 'Fez'],
    'Netherlands': ['Amsterdam', 'Rotterdam', 'The Hague', 'Utrecht'],
    'New Zealand': ['Auckland', 'Wellington', 'Christchurch', 'Hamilton'],
    'Nigeria': ['Lagos', 'Abuja', 'Kano', 'Ibadan', 'Port Harcourt'],
    'Pakistan': ['Karachi', 'Lahore', 'Islamabad', 'Faisalabad', 'Rawalpindi'],
    'Philippines': ['Manila', 'Cebu', 'Davao', 'Quezon City'],
    'Poland': ['Warsaw', 'Krakow', 'Lodz', 'Wroclaw', 'Gdansk'],
    'Qatar': ['Doha', 'Al Rayyan', 'Al Wakrah'],
    'Russia': ['Moscow', 'Saint Petersburg', 'Novosibirsk', 'Yekaterinburg'],
    'Saudi Arabia': ['Riyadh', 'Jeddah', 'Mecca', 'Medina', 'Dammam'],
    'Singapore': ['Singapore'],
    'South Africa': ['Johannesburg', 'Cape Town', 'Durban', 'Pretoria'],
    'South Korea': ['Seoul', 'Busan', 'Incheon', 'Daegu'],
    'Spain': ['Madrid', 'Barcelona', 'Valencia', 'Seville', 'Bilbao'],
    'Switzerland': ['Zurich', 'Geneva', 'Basel', 'Bern'],
    'Thailand': ['Bangkok', 'Chiang Mai', 'Phuket', 'Pattaya'],
    'Turkey': ['Istanbul', 'Ankara', 'Izmir', 'Bursa', 'Antalya'],
    'UAE': ['Dubai', 'Abu Dhabi', 'Sharjah', 'Ajman'],
    'UK': [
      'London',
      'Manchester',
      'Birmingham',
      'Glasgow',
      'Leeds',
      'Liverpool',
    ],
    'USA': [
      'New York',
      'Los Angeles',
      'Chicago',
      'Houston',
      'Phoenix',
      'Philadelphia',
    ],
    'Vietnam': ['Ho Chi Minh City', 'Hanoi', 'Da Nang', 'Hai Phong'],
  };

  static const List<String> fallbackCountries = [
    'Argentina',
    'Australia',
    'Austria',
    'Bangladesh',
    'Belgium',
    'Brazil',
    'Canada',
    'Chile',
    'China',
    'Egypt',
    'France',
    'Germany',
    'Hong Kong',
    'India',
    'Indonesia',
    'Italy',
    'Japan',
    'Kenya',
    'Malaysia',
    'Mexico',
    'Morocco',
    'Netherlands',
    'New Zealand',
    'Nigeria',
    'Pakistan',
    'Philippines',
    'Poland',
    'Qatar',
    'Russia',
    'Saudi Arabia',
    'Singapore',
    'South Africa',
    'South Korea',
    'Spain',
    'Switzerland',
    'Thailand',
    'Turkey',
    'UAE',
    'UK',
    'USA',
    'Vietnam',
  ];
}
