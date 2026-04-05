import 'dart:convert';
import 'package:http/http.dart' as http;

class TrackingApiService {
  // TrackingMore API Configuration
  static const String _apiKey = '3enjc68v-vmhw-89r8-z16c-kk1s6o63ais5';
  static const String _baseUrl = 'https://api.trackingmore.com/v4';

  // Track shipment using TrackingMore API
  Future<Map<String, dynamic>?> trackShipment(
    String trackingNumber, {
    String? courier,
  }) async {
    try {
      print('📦 TrackingMore: Tracking $trackingNumber');

      String? carrierCode = courier == null
          ? null
          : _mapCourierToTrackingMoreCode(courier);

      if (carrierCode == null || carrierCode == 'auto') {
        carrierCode = _guessCarrierFromTrackingNumber(trackingNumber);
      }

      if (carrierCode == null || carrierCode == 'auto') {
        carrierCode = await _detectCarrierCode(trackingNumber);
      }

      if (carrierCode == null || carrierCode == 'auto') {
        print('❌ Unable to detect carrier code for $trackingNumber');
        return null;
      }

      final createPayload = <String, dynamic>{
        'tracking_number': trackingNumber,
        'courier_code': carrierCode,
      };

      final createResponse = await http.post(
        Uri.parse('$_baseUrl/trackings/create'),
        headers: {
          'Tracking-Api-Key': _apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(createPayload),
      );

      print('📦 Create Response: ${createResponse.statusCode}');

      if (createResponse.statusCode == 200 ||
          createResponse.statusCode == 201) {
        final createData =
            jsonDecode(createResponse.body) as Map<String, dynamic>;

        final queryCarrier = carrierCode;
        final getData = await _fetchTrackingDetails(
          trackingNumber,
          queryCarrier,
        );
        if (getData != null) {
          final parsed = _parseTrackingMoreResponse(getData, trackingNumber);
          if (parsed != null) {
            return parsed;
          }
        }

        // Last fallback: parse create response directly.
        return _parseTrackingMoreResponse(createData, trackingNumber);
      } else {
        Map<String, dynamic>? errorBody;
        try {
          errorBody = jsonDecode(createResponse.body) as Map<String, dynamic>;
        } catch (_) {
          errorBody = null;
        }

        final errorCode = errorBody?['meta']?['code'];
        if (errorCode == 4101) {
          final queryCarrier = carrierCode;
          final getData = await _fetchTrackingDetails(
            trackingNumber,
            queryCarrier,
          );
          if (getData != null) {
            final parsed = _parseTrackingMoreResponse(getData, trackingNumber);
            if (parsed != null) {
              return parsed;
            }
          }
        }

        print(
          '❌ HTTP Error: ${createResponse.statusCode} - ${createResponse.body}',
        );
      }

      return null;
    } catch (e) {
      print('❌ TrackingMore API Exception: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _fetchTrackingDetails(
    String trackingNumber,
    String courierCode,
  ) async {
    final getResponse = await http.get(
      Uri.parse(
        '$_baseUrl/trackings/get?tracking_numbers=$trackingNumber&courier_code=$courierCode',
      ),
      headers: {'Tracking-Api-Key': _apiKey},
    );

    print('📦 Fetch Response (GET): ${getResponse.statusCode}');

    if (getResponse.statusCode == 200) {
      return jsonDecode(getResponse.body) as Map<String, dynamic>;
    }

    print('❌ Fetch Error: ${getResponse.body}');

    return null;
  }

  Future<String?> _detectCarrierCode(String trackingNumber) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/couriers/detect'),
        headers: {
          'Tracking-Api-Key': _apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'tracking_number': trackingNumber}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final payload = data['data'];
        if (payload is List && payload.isNotEmpty) {
          final first = payload.first as Map<String, dynamic>;
          return (first['courier_code'] ?? first['carrier_code'])?.toString();
        }
        if (payload is Map && payload['couriers'] is List) {
          final couriers = payload['couriers'] as List;
          if (couriers.isNotEmpty) {
            final first = couriers.first as Map<String, dynamic>;
            return (first['courier_code'] ?? first['carrier_code'])?.toString();
          }
        }
      }
    } catch (e) {
      print('❌ Carrier detect error: $e');
    }

    return null;
  }

  String? _guessCarrierFromTrackingNumber(String trackingNumber) {
    final normalized = trackingNumber.trim().toUpperCase();
    if (normalized.startsWith('SPX')) {
      return 'spx-my';
    }
    if (normalized.startsWith('JNT')) {
      return 'jnt';
    }
    if (normalized.startsWith('NJV') || normalized.startsWith('NINJA')) {
      return 'ninjavan-my';
    }
    return null;
  }

  Map<String, dynamic>? _parseTrackingMoreResponse(
    Map<String, dynamic> data,
    String trackingNumber,
  ) {
    try {
      final payload = data['data'];
      if (payload == null) {
        return null;
      }

      if (payload is! Map && payload is! List) {
        return null;
      }
      final item = payload is List
          ? (payload.isEmpty
                ? <String, dynamic>{}
                : Map<String, dynamic>.from(payload.first as Map))
          : Map<String, dynamic>.from(payload as Map);

      if (item.isEmpty) {
        return null;
      }

      final carrierCode = (item['courier_code'] ?? 'Unknown').toString();
      final status = _mapTrackingMoreStatus(item['status']);
      final latestEvent = _getLatestTrackingMoreEvent(item);
      final currentLocation =
          latestEvent['location'] ?? latestEvent['status'] ?? status;

      final timeline = _buildTrackingMoreTimeline(item, latestEvent);

      final estimatedDelivery =
          item['scheduled_delivery_date'] ??
          item['latest_checkpoint_time'] ??
          'TBD';

      return {
        'courier': _getFriendlyCourierName(carrierCode),
        'courierCode': carrierCode,
        'trackingNumber': trackingNumber,
        'status': status,
        'currentLocation': currentLocation,
        'estimatedDelivery': estimatedDelivery,
        'timeline': timeline,
      };
    } catch (e) {
      print('❌ Error parsing TrackingMore response: $e');
      return null;
    }
  }

  String _mapTrackingMoreStatus(dynamic status) {
    final normalized = status?.toString().toLowerCase() ?? 'pending';
    switch (normalized) {
      case 'delivered':
        return 'Delivered';
      case 'transit':
      case 'intransit':
      case 'in_transit':
        return 'In Transit';
      case 'pickup':
      case 'pickup_ready':
        return 'Ready for Pickup';
      case 'exception':
        return 'Exception';
      case 'expired':
        return 'Expired';
      case 'pending':
      default:
        return 'Pending';
    }
  }

  Map<String, dynamic> _getLatestTrackingMoreEvent(Map<String, dynamic> item) {
    final events = item['origin_info']?['trackinfo'] as List? ?? [];
    if (events.isEmpty) {
      return {
        'date': DateTime.now().toIso8601String(),
        'status': 'Tracking information received',
        'location': 'Awaiting first scan',
      };
    }
    final latest = events.first as Map;
    return {
      'date': latest['checkpoint_date'] ?? latest['date'] ?? '',
      'status':
          latest['tracking_detail'] ??
          latest['checkpoint_delivery_status'] ??
          latest['raw_status'] ??
          '',
      'location':
          latest['location'] ?? latest['city'] ?? latest['country_iso2'] ?? '',
    };
  }

  List<Map<String, dynamic>> _buildTrackingMoreTimeline(
    Map<String, dynamic> item,
    Map<String, dynamic> latestEvent,
  ) {
    final events = item['origin_info']?['trackinfo'] as List? ?? [];
    if (events.isEmpty) {
      return [
        {
          'date': latestEvent['date'] ?? DateTime.now().toIso8601String(),
          'event': latestEvent['status'] ?? 'Tracking information received',
          'location': latestEvent['location'] ?? 'Awaiting first scan',
          'completed': true,
        },
      ];
    }

    return events.map<Map<String, dynamic>>((event) {
      return {
        'date': event['checkpoint_date'] ?? event['date'] ?? '',
        'event':
            event['tracking_detail'] ??
            event['checkpoint_delivery_status'] ??
            event['raw_status'] ??
            'Update',
        'location':
            event['location'] ?? event['city'] ?? event['country_iso2'] ?? '',
        'completed': true,
      };
    }).toList();
  }

  // Get friendly courier name
  String _getFriendlyCourierName(String code) {
    final names = {
      'spx-my': 'Shopee Express',
      'jnt': 'J&T Express',
      'ninjavan-my': 'Ninja Van',
      'dhl': 'DHL',
      'fedex': 'FedEx',
      'ups': 'UPS',
      'aramex': 'Aramex',
      'usps': 'USPS',
    };
    return names[code.toLowerCase()] ?? code.toUpperCase();
  }

  String _mapCourierToTrackingMoreCode(String courierName) {
    final name = courierName.toLowerCase().trim();
    switch (name) {
      case 'shopee express':
      case 'spx':
      case 'spx-my':
        return 'spx-my';
      case 'j&t express':
      case 'jnt':
        return 'jnt';
      case 'ninja van':
      case 'ninja van malaysia':
      case 'ninjavan':
        return 'ninjavan-my';
      case 'dhl':
        return 'dhl';
      case 'fedex':
        return 'fedex';
      case 'ups':
        return 'ups';
      case 'aramex':
        return 'aramex';
      default:
        return 'auto';
    }
  }

  // Get list of supported couriers (simplified for TrackingMore)
  Future<List<Map<String, String>>> getSupportedCouriers() async {
    // TrackingMore supports auto-detect, return common ones for reference
    return [
      {'code': 'spx-my', 'name': 'Shopee Express'},
      {'code': 'jnt', 'name': 'J&T Express'},
      {'code': 'ninjavan-my', 'name': 'Ninja Van'},
      {'code': 'dhl', 'name': 'DHL'},
      {'code': 'fedex', 'name': 'FedEx'},
      {'code': 'ups', 'name': 'UPS'},
      {'code': 'aramex', 'name': 'Aramex'},
    ];
  }
}
