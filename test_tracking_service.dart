import 'lib/services/tracking_api_service.dart';

void main() async {
  print('🧪 Testing Ship24 Tracking Service Integration\n');

  final service = TrackingApiService();

  // Test tracking number
  final trackingNumber = 'SPXMY061210705652';

  print('📦 Tracking: $trackingNumber\n');

  try {
    final result = await service.trackShipment(trackingNumber);

    if (result != null) {
      print('✅ SUCCESS! Tracking data retrieved:\n');
      print('   Courier: ${result['courier']}');
      print('   Courier Code: ${result['courierCode']}');
      print('   Status: ${result['status']}');
      print('   Current Location: ${result['currentLocation']}');
      print('   Estimated Delivery: ${result['estimatedDelivery']}');
      print('   Timeline Events: ${result['timeline']?.length ?? 0}');

      if (result['timeline'] != null && result['timeline'].isNotEmpty) {
        print('\n📍 Timeline:');
        for (var event in result['timeline']) {
          print(
            '   • ${event['date']} - ${event['event']} @ ${event['location']}',
          );
        }
      }
    } else {
      print('❌ FAILED: No tracking data returned');
    }
  } catch (e) {
    print('❌ ERROR: $e');
  }
}
