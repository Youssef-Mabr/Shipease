import 'package:flutter/material.dart';
import '../../services/tracking_api_service.dart';
import '../../services/firebase_service.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final TextEditingController _trackingNumberController =
      TextEditingController();
  final FirebaseService _firebaseService = FirebaseService();
  bool _isLoading = false;
  Map<String, dynamic>? _trackingResult;
  String? _errorMessage;
  String _selectedCourier = 'Auto-detect';
  bool _showCourierSelector = false;

  @override
  void dispose() {
    _trackingNumberController.dispose();
    super.dispose();
  }

  void _trackShipment() async {
    setState(() {
      _errorMessage = null;
    });

    // Validation
    if (_trackingNumberController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a tracking number';
      });
      return;
    }

    // Show loading
    setState(() {
      _isLoading = true;
      _trackingResult = null;
    });

    try {
      // Use Track123 API to track shipment
      final apiService = TrackingApiService();

      print('=== Starting tracking request ===');
      print('Tracking number: ${_trackingNumberController.text.trim()}');
      print('Courier: $_selectedCourier');

      // Use auto-detect unless user specifically selected a courier
      final courierToUse = _selectedCourier == 'Auto-detect'
          ? null
          : _selectedCourier;

      final trackingData = await apiService.trackShipment(
        _trackingNumberController.text.trim(),
        courier: courierToUse,
      );

      print('=== Tracking data received: $trackingData ===');

      if (trackingData == null) {
        setState(() {
          _isLoading = false;
          _showCourierSelector = true; // Show courier selector on failure
          _errorMessage =
              'Unable to find tracking information.\n'
              'Please select the courier from the dropdown above and try again.';
        });
        return;
      }

      setState(() {
        _isLoading = false;
        _trackingResult = trackingData;
        _showCourierSelector = false; // Hide on success
      });

      // Store tracking data in Firestore asynchronously (non-blocking)
      // This runs in the background and doesn't affect UI rendering
      _storeTrackingDataInBackground(trackingData);
    } catch (e) {
      print('Tracking error: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error: ${e.toString()}';
      });
    }
  }

  /// Store tracking data in Firestore in the background
  /// Errors here will not affect the tracking display
  void _storeTrackingDataInBackground(Map<String, dynamic> trackingData) {
    // Check if user is logged in
    print('=== Attempting to store tracking data ===');
    print('User ID: ${_firebaseService.currentUserId}');
    print('Courier: ${trackingData['courier']}');
    print('Tracking Number: ${trackingData['trackingNumber']}');

    if (_firebaseService.currentUserId == null) {
      print('❌ User not logged in - skipping Firestore storage');
      return;
    }

    // Run asynchronously without awaiting
    _firebaseService
        .storeTrackingData(
          courierName: trackingData['courier'] ?? 'Unknown',
          trackingNumber: trackingData['trackingNumber'] ?? '',
          currentStatus: trackingData['status'] ?? 'Unknown',
          currentLocation: trackingData['currentLocation'] ?? 'Unknown',
          lastUpdateTime: _parseLastUpdateTime(trackingData),
        )
        .then((_) {
          print('✅ Successfully stored tracking data in Firestore');
          // Show success message
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Saved to tracking history'),
                  ],
                ),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
          }
        })
        .catchError((error) {
          // Log error but don't show to user
          print('❌ Background storage error: $error');
        });
  }

  /// Parse the last update time from tracking data
  /// Falls back to current time if not available
  DateTime _parseLastUpdateTime(Map<String, dynamic> trackingData) {
    try {
      // Check if there's a timeline with events
      final timeline = trackingData['timeline'] as List?;
      if (timeline != null && timeline.isNotEmpty) {
        final latestEvent = timeline[0];
        final dateStr = latestEvent['date'] as String?;
        if (dateStr != null && dateStr.isNotEmpty) {
          return DateTime.parse(dateStr);
        }
      }
    } catch (e) {
      print('Error parsing last update time: $e');
    }
    // Fallback to current time
    return DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _firebaseService.currentUserId != null;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0a1128), Color(0xFF001f54), Color(0xFF034078)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Header
                const Text(
                  'Track Your Shipment',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your tracking number below',
                  style: TextStyle(fontSize: 16, color: Colors.white70),
                ),

                // Login Warning Banner
                if (!isLoggedIn) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.orange.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Not logged in. Tracking will work but won\'t be saved to history.',
                            style: TextStyle(
                              color: Colors.orange.shade900,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Tracking Number Input
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _trackingNumberController,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      hintText: 'Enter Tracking Number',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      prefixIcon: const Icon(
                        Icons.qr_code_scanner,
                        color: Color(0xFF034078),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: (value) {
                      if (_errorMessage != null) {
                        setState(() {
                          _errorMessage = null;
                          // Reset to auto-detect when user changes tracking number
                          if (!_showCourierSelector) {
                            _selectedCourier = 'Auto-detect';
                          }
                        });
                      }
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // Courier Selector - Only show when needed
                if (_showCourierSelector) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCourier,
                        isExpanded: true,
                        hint: const Text('Select Courier'),
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xFF034078),
                        ),
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                        ),
                        dropdownColor: Colors.white,
                        items: const [
                          DropdownMenuItem(
                            value: 'Auto-detect',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.auto_fix_high,
                                  color: Color(0xFF034078),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('Auto-detect Courier'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Shopee Express',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_shipping,
                                  color: Color(0xFFFF6B35),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('Shopee Express'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'DHL',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_shipping,
                                  color: Color(0xFFFF6B35),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('DHL'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'FedEx',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_shipping,
                                  color: Color(0xFFFF6B35),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('FedEx'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Aramex',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_shipping,
                                  color: Color(0xFFFF6B35),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('Aramex'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'J&T Express',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_shipping,
                                  color: Color(0xFFFF6B35),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('J&T Express'),
                              ],
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Ninja Van',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.local_shipping,
                                  color: Color(0xFFFF6B35),
                                  size: 20,
                                ),
                                SizedBox(width: 12),
                                Text('Ninja Van Malaysia'),
                              ],
                            ),
                          ),
                        ],
                        onChanged: (String? value) {
                          if (value != null) {
                            setState(() {
                              _selectedCourier = value;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ] else ...[
                  // Show manual selection option
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showCourierSelector = true;
                      });
                    },
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text(
                      'Can\'t find your shipment? Select courier manually',
                      style: TextStyle(fontSize: 13),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                  ),
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.red.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Track Shipment Button
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _trackShipment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B35),
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 5,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'Track Shipment',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 32),

                // Tracking Results
                if (_trackingResult != null) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header Section
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(
                            color: Color(0xFF034078),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.local_shipping,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _trackingResult!['courier'],
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Tracking #: ${_trackingResult!['trackingNumber']}',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Info Banner for Pending Status
                        if (_trackingResult!['status'] == 'Pending' &&
                            (_trackingResult!['timeline'].length <= 1)) ...[
                          Container(
                            margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Colors.blue.shade700,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Fetching tracking data...',
                                        style: TextStyle(
                                          color: Colors.blue.shade900,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Tracking registered successfully. Details may take 1-2 hours to appear. Pull down to refresh.',
                                        style: TextStyle(
                                          color: Colors.blue.shade700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // Status Section
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Current Status
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.green.shade200,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: Colors.green.shade700,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _trackingResult!['status'],
                                      style: TextStyle(
                                        color: Colors.green.shade700,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Current Location
                              _buildInfoRow(
                                Icons.location_on,
                                'Current Location',
                                _trackingResult!['currentLocation'],
                              ),

                              const SizedBox(height: 16),

                              // Estimated Delivery
                              _buildInfoRow(
                                Icons.calendar_today,
                                'Estimated Delivery',
                                _trackingResult!['estimatedDelivery'],
                              ),

                              const SizedBox(height: 24),

                              // Divider
                              const Divider(thickness: 1),

                              const SizedBox(height: 16),

                              // Timeline Header
                              const Text(
                                'Shipment Timeline',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF034078),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Timeline
                              ...(_trackingResult!['timeline'] as List).map((
                                step,
                              ) {
                                return _buildTimelineStep(
                                  step['date'],
                                  step['event'],
                                  step['location'],
                                  step['completed'],
                                  step == _trackingResult!['timeline'].last,
                                );
                              }).toList(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF034078), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineStep(
    String date,
    String event,
    String location,
    bool completed,
    bool isLast,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: completed
                    ? const Color(0xFF034078)
                    : Colors.grey.shade300,
                shape: BoxShape.circle,
                border: Border.all(
                  color: completed
                      ? const Color(0xFF034078)
                      : Colors.grey.shade400,
                  width: 2,
                ),
              ),
              child: completed
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 60,
                color: completed
                    ? const Color(0xFF034078)
                    : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: completed ? Colors.black87 : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  location,
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
