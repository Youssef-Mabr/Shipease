import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  /// Store tracking data in Firestore after successful API response
  /// This runs asynchronously and doesn't block the UI
  Future<void> storeTrackingData({
    required String courierName,
    required String trackingNumber,
    required String currentStatus,
    required String currentLocation,
    required DateTime lastUpdateTime,
  }) async {
    try {
      final userId = currentUserId;
      print('📦 Firestore Storage - User ID: $userId');

      if (userId == null) {
        print('❌ Cannot store tracking data: User not logged in');
        print('⚠️ Please log in to save tracking history');
        return;
      }

      print('✅ User logged in, storing tracking data...');

      // Create a unique document ID based on userId and trackingNumber
      // IMPORTANT: Clean tracking number to avoid issues with special characters
      final cleanTrackingNumber = trackingNumber.trim().toUpperCase();
      final docId = '${userId}_$cleanTrackingNumber';

      print('📝 Creating document ID: $docId');
      print('📝 Clean tracking number: $cleanTrackingNumber');

      // Reference to the tracked_shipments collection
      final docRef = _firestore.collection('tracked_shipments').doc(docId);

      // Check if document already exists
      final docSnapshot = await docRef.get();
      print('📝 Document exists: ${docSnapshot.exists}');

      if (docSnapshot.exists) {
        // Update existing document
        await docRef.update({
          'courierName': courierName,
          'currentStatus': currentStatus,
          'currentLocation': currentLocation,
          'lastUpdateTime': Timestamp.fromDate(lastUpdateTime),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Updated tracking data for $trackingNumber');
      } else {
        // Create new document
        await docRef.set({
          'userId': userId,
          'courierName': courierName,
          'trackingNumber': trackingNumber,
          'currentStatus': currentStatus,
          'currentLocation': currentLocation,
          'lastUpdateTime': Timestamp.fromDate(lastUpdateTime),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('✅ Created new tracking data for $trackingNumber in Firestore');
      }

      // Also log the search in tracking_history (optional but recommended)
      await _logTrackingHistory(
        courierName: courierName,
        trackingNumber: trackingNumber,
      );
    } catch (e) {
      // Storage errors should not affect tracking display
      print('❌ Error storing tracking data: $e');
      print('Stack trace: ${StackTrace.current}');
    }
  }

  /// Log each tracking search attempt in tracking_history collection
  /// Used for shipment history in profile screen
  Future<void> _logTrackingHistory({
    required String courierName,
    required String trackingNumber,
  }) async {
    try {
      final userId = currentUserId;
      if (userId == null) return;

      await _firestore.collection('tracking_history').add({
        'userId': userId,
        'courierName': courierName,
        'trackingNumber': trackingNumber,
        'searchedAt': FieldValue.serverTimestamp(),
      });

      print('Logged tracking history for $trackingNumber');
    } catch (e) {
      print('Error logging tracking history: $e');
    }
  }

  /// Get user's tracked shipments (for history/profile screen)
  Future<List<Map<String, dynamic>>> getTrackedShipments() async {
    try {
      final userId = currentUserId;
      if (userId == null) {
        print('Cannot get tracked shipments: User not logged in');
        return [];
      }

      final querySnapshot = await _firestore
          .collection('tracked_shipments')
          .where('userId', isEqualTo: userId)
          .orderBy('updatedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        // Convert Firestore Timestamps to DateTime for easier handling
        return {
          ...data,
          'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
          'updatedAt': (data['updatedAt'] as Timestamp?)?.toDate(),
          'lastUpdateTime': (data['lastUpdateTime'] as Timestamp?)?.toDate(),
        };
      }).toList();
    } catch (e) {
      print('Error getting tracked shipments: $e');
      return [];
    }
  }

  /// Get user's tracking search history (for activity log)
  Future<List<Map<String, dynamic>>> getTrackingHistory({
    int limit = 50,
  }) async {
    try {
      final userId = currentUserId;
      if (userId == null) {
        print('Cannot get tracking history: User not logged in');
        return [];
      }

      final querySnapshot = await _firestore
          .collection('tracking_history')
          .where('userId', isEqualTo: userId)
          .orderBy('searchedAt', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          ...data,
          'searchedAt': (data['searchedAt'] as Timestamp?)?.toDate(),
        };
      }).toList();
    } catch (e) {
      print('Error getting tracking history: $e');
      return [];
    }
  }

  /// Delete a tracked shipment
  Future<void> deleteTrackedShipment(String trackingNumber) async {
    try {
      final userId = currentUserId;
      if (userId == null) return;

      final docId = '${userId}_$trackingNumber';
      await _firestore.collection('tracked_shipments').doc(docId).delete();
      print('Deleted tracked shipment: $trackingNumber');
    } catch (e) {
      print('Error deleting tracked shipment: $e');
    }
  }

  /// Clear all tracking history for current user
  Future<void> clearTrackingHistory() async {
    try {
      final userId = currentUserId;
      if (userId == null) return;

      final batch = _firestore.batch();
      final querySnapshot = await _firestore
          .collection('tracking_history')
          .where('userId', isEqualTo: userId)
          .get();

      for (var doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print('Cleared tracking history');
    } catch (e) {
      print('Error clearing tracking history: $e');
    }
  }
}
