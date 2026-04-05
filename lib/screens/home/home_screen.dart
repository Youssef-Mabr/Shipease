import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../widgets/loading_overlay.dart';
import '../../utils/countries_data.dart';
import '../../utils/country_codes.dart';
import '../../services/shippo_api_service.dart';
import '../../services/fedex_api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ShippoApiService _shippoService = ShippoApiService();
  final FedExApiService _fedexService = FedExApiService();
  static final Uri _upsRateCalculatorUrl = Uri.parse(
    'https://wwwapps.ups.com/ctc/request?loc=en_US',
  );
  String? _selectedSize;
  final TextEditingController _lengthController = TextEditingController();
  final TextEditingController _widthController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();

  String? _senderCountry;
  String? _senderCity;
  String? _receiverCountry;
  String? _receiverCity;
  DateTime? _shippingDate;

  bool _showResults = false;
  List<Map<String, dynamic>>? _calculatedResults;

  final Map<String, Map<String, dynamic>> _packageSizes = {
    'XS': {'length': '120', 'width': '120', 'height': '50', 'weight': '1'},
    'S': {'length': '220', 'width': '150', 'height': '100', 'weight': '2'},
    'M': {'length': '300', 'width': '200', 'height': '150', 'weight': '5'},
    'L': {'length': '400', 'width': '300', 'height': '200', 'weight': '10'},
    'XL': {'length': '500', 'width': '400', 'height': '300', 'weight': '20'},
  };

  // Mock courier data
  final List<Map<String, dynamic>> _mockCouriers = [
    {
      'name': 'DHL Express',
      'logo': 'assets/images/DHL.png',
      'basePrice': 45.99,
      'deliveryDays': '2-3',
    },
    {
      'name': 'FedEx International',
      'logo': 'assets/images/Fedex.png',
      'basePrice': 52.50,
      'deliveryDays': '3-4',
    },
    {
      'name': 'Aramex',
      'logo': 'assets/images/aramexlogo.png',
      'basePrice': 35.00,
      'deliveryDays': '5-7',
    },
  ];

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _selectSize(String size) {
    setState(() {
      _selectedSize = size;
      final dimensions = _packageSizes[size]!;
      _lengthController.text = dimensions['length'];
      _widthController.text = dimensions['width'];
      _heightController.text = dimensions['height'];
      _weightController.text = dimensions['weight'];
    });
  }

  Future<void> _selectShippingDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _shippingDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _shippingDate) {
      setState(() {
        _shippingDate = picked;
      });
    }
  }

  Future<void> _openUpsRateCalculator() async {
    final opened = await launchUrl(
      _upsRateCalculatorUrl,
      mode: LaunchMode.inAppBrowserView,
    );

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open UPS rate calculator page.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool get _isFormValid {
    return _lengthController.text.isNotEmpty &&
        _widthController.text.isNotEmpty &&
        _heightController.text.isNotEmpty &&
        _weightController.text.isNotEmpty &&
        _senderCountry != null &&
        _senderCity != null &&
        _receiverCountry != null &&
        _receiverCity != null &&
        _shippingDate != null;
  }

  List<Map<String, dynamic>> _calculatePrices() {
    final weight = double.tryParse(_weightController.text) ?? 1.0;
    final volume =
        (double.tryParse(_lengthController.text) ?? 0) *
        (double.tryParse(_widthController.text) ?? 0) *
        (double.tryParse(_heightController.text) ?? 0) /
        1000000; // Convert to cubic meters

    List<Map<String, dynamic>> results = _mockCouriers.map((courier) {
      // Simple price calculation based on weight and volume
      final price = courier['basePrice'] + (weight * 2.5) + (volume * 15);
      return {
        ...courier,
        'calculatedPrice': price,
        'isRealPrice': false, // Mock prices
      };
    }).toList();

    // Sort by price (cheapest first)
    results.sort(
      (a, b) => a['calculatedPrice'].compareTo(b['calculatedPrice']),
    );

    return results;
  }

  Future<List<Map<String, dynamic>>> _getFedExRates({
    required String senderCode,
    required String receiverCode,
    required double lengthMm,
    required double widthMm,
    required double heightMm,
  }) async {
    try {
      // Get address info for postal codes
      final fromInfo = _getAddressInfo(_senderCity!, senderCode);
      final toInfo = _getAddressInfo(_receiverCity!, receiverCode);

      // Call FedEx API
      final fedexResult = await _fedexService.getRate(
        senderCountryCode: senderCode,
        senderPostalCode: fromInfo['zip'] ?? '00000',
        senderCity: _senderCity!,
        receiverCountryCode: receiverCode,
        receiverPostalCode: toInfo['zip'] ?? '00000',
        receiverCity: _receiverCity!,
        weightKg: double.parse(_weightController.text),
        lengthCm: lengthMm / 10,
        widthCm: widthMm / 10,
        heightCm: heightMm / 10,
        shipDate: _shippingDate!,
      );

      if (fedexResult != null && fedexResult['price'] != null) {
        print(
          '✅ Got FedEx rate: ${fedexResult['price']} ${fedexResult['currency']}',
        );
        return [
          {
            'name': 'FedEx ${fedexResult['serviceType'] ?? 'Express'}',
            'logo': 'assets/images/Fedex.png',
            'calculatedPrice': fedexResult['price'],
            'deliveryDays': fedexResult['transitTime'] ?? '2-3',
            'isRealPrice': true,
            'currency': fedexResult['currency'] ?? 'USD',
            'source': 'FedEx Direct',
          },
        ];
      }
    } catch (e) {
      print('⚠️ FedEx API error: $e');
    }

    return []; // Return empty list on error
  }

  Map<String, String> _getAddressInfo(String city, String countryCode) {
    // US cities mapping
    final usCities = {
      'New York': {'state': 'NY', 'zip': '10001'},
      'Los Angeles': {'state': 'CA', 'zip': '90001'},
      'Chicago': {'state': 'IL', 'zip': '60601'},
      'Houston': {'state': 'TX', 'zip': '77001'},
      'Miami': {'state': 'FL', 'zip': '33101'},
    };

    // Malaysia cities mapping
    final myCities = {
      'Kuala Lumpur': {'state': 'KUL', 'zip': '50000'},
      'George Town': {'state': 'PNG', 'zip': '10000'},
      'Ipoh': {'state': 'PRK', 'zip': '30000'},
      'Shah Alam': {'state': 'SGR', 'zip': '40000'},
      'Petaling Jaya': {'state': 'SGR', 'zip': '46000'},
    };

    if (countryCode.toUpperCase() == 'US') {
      return usCities[city] ?? {'state': 'NY', 'zip': '10001'};
    } else if (countryCode.toUpperCase() == 'MY') {
      return myCities[city] ?? {'state': 'KUL', 'zip': '50000'};
    }

    return {'state': '', 'zip': '00000'};
  }

  void _findCheapestShipping() async {
    if (_isFormValid) {
      LoadingHelper.show(context, message: 'Getting real-time rates...');

      try {
        // Get country codes
        final senderCode = CountryCodes.getCountryCode(_senderCountry!);
        final receiverCode = CountryCodes.getCountryCode(_receiverCountry!);

        if (senderCode != null && receiverCode != null) {
          // Shippo test API works for US-origin shipments (domestic + international)
          final isUSOrigin = senderCode.toUpperCase() == 'US';

          if (isUSOrigin) {
            // Get real rates from Shippo for US-origin shipments
            // Note: Dimensions in text fields are in mm, convert to cm
            final lengthMm = double.parse(_lengthController.text);
            final widthMm = double.parse(_widthController.text);
            final heightMm = double.parse(_heightController.text);

            print(
              '📦 US-origin shipment - getting real rates from Shippo AND FedEx',
            );
            print(
              '📦 Package dimensions: ${lengthMm}x${widthMm}x${heightMm} mm',
            );
            print(
              '📦 Converting to: ${lengthMm / 10}x${widthMm / 10}x${heightMm / 10} cm',
            );

            // Call BOTH Shippo and FedEx APIs concurrently
            final results = await Future.wait([
              _shippoService.getShippingRates(
                fromCity: _senderCity!,
                fromCountryCode: senderCode,
                toCity: _receiverCity!,
                toCountryCode: receiverCode,
                weightKg: double.parse(_weightController.text),
                lengthCm: lengthMm / 10, // Convert mm to cm
                widthCm: widthMm / 10, // Convert mm to cm
                heightCm: heightMm / 10, // Convert mm to cm
                shipDate: _shippingDate,
              ),
              // FedEx API call
              _getFedExRates(
                senderCode: senderCode,
                receiverCode: receiverCode,
                lengthMm: lengthMm,
                widthMm: widthMm,
                heightMm: heightMm,
              ),
            ]);

            final shippoRates = results[0] as List<ShippingRate>;
            final fedexRates = results[1] as List<Map<String, dynamic>>;

            // Merge both results
            final List<Map<String, dynamic>> allRates = [];

            // Add Shippo rates
            if (shippoRates.isNotEmpty) {
              allRates.addAll(
                shippoRates.map((rate) {
                  String logoPath = 'assets/images/DHL.png';
                  String displayName = rate.carrier;

                  if (rate.carrier.toLowerCase().contains('fedex')) {
                    logoPath = 'assets/images/Fedex.png';
                    displayName = 'FedEx ${rate.serviceName} (Shippo)';
                  } else if (rate.carrier.toLowerCase().contains('dhl')) {
                    logoPath = 'assets/images/DHL.png';
                    displayName = 'DHL ${rate.serviceName}';
                  } else if (rate.carrier.toLowerCase().contains('aramex')) {
                    logoPath = 'assets/images/aramexlogo.png';
                    displayName = 'Aramex ${rate.serviceName}';
                  } else if (rate.carrier.toLowerCase().contains('ups')) {
                    logoPath =
                        'assets/images/ups-delivery-company-logo-symbol-hd-png-701751694777602klzxvtwtqk.png';
                    displayName = 'UPS ${rate.serviceName}';
                  }

                  return {
                    'name': displayName,
                    'logo': logoPath,
                    'calculatedPrice': rate.amount,
                    'deliveryDays': rate.estimatedDays > 0
                        ? '${rate.estimatedDays}'
                        : '3-5',
                    'isRealPrice': true,
                    'currency': rate.currency,
                    'source': 'Shippo',
                  };
                }).toList(),
              );
            }

            // Add FedEx direct rates
            allRates.addAll(fedexRates);

            if (allRates.isNotEmpty) {
              // Sort by price
              allRates.sort(
                (a, b) => a['calculatedPrice'].compareTo(b['calculatedPrice']),
              );

              _calculatedResults = allRates;
              print(
                '✅ Got ${allRates.length} total rates (${shippoRates.length} Shippo + ${fedexRates.length} FedEx)',
              );
            } else {
              // No Shippo rates, use estimated prices
              print('⚠️ No Shippo rates, using estimates');
              _calculatedResults = _calculatePrices();
            }
          } else {
            // Non-US origin shipment - Shippo test API doesn't support
            print('🌍 Non-US origin shipment - using estimated prices');
            print('   (Shippo test API only works from US)');
            _calculatedResults = _calculatePrices();
          }
        } else {
          // No country codes, use calculated prices
          _calculatedResults = _calculatePrices();
        }

        LoadingHelper.hide(context);
        setState(() {
          _showResults = true;
        });
      } catch (e) {
        print('Error getting rates: $e');
        // On error, use calculated prices
        _calculatedResults = _calculatePrices();
        LoadingHelper.hide(context);
        setState(() {
          _showResults = true;
        });
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildSizeCard(String size) {
    final isSelected = _selectedSize == size;
    final dimensions = _packageSizes[size]!;

    return GestureDetector(
      onTap: () => _selectSize(size),
      child: Container(
        width: 70,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              size,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${dimensions['weight']} kg',
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? Colors.white70 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Package Information Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Package Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),

              // Box Size Selector
              const Text(
                'Box Size',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _selectedSize,
                decoration: InputDecoration(
                  labelText: 'Select Size',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: _packageSizes.keys.map((size) {
                  final dimensions = _packageSizes[size]!;
                  return DropdownMenuItem(
                    value: size,
                    child: Text(
                      '$size - ${dimensions['length']}×${dimensions['width']}×${dimensions['height']} mm, ${dimensions['weight']} kg',
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    _selectSize(value);
                  }
                },
              ),

              const SizedBox(height: 20),

              // Dimensions
              const Text(
                'Dimensions (mm)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _lengthController,
                      decoration: InputDecoration(
                        labelText: 'Length',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('×', style: TextStyle(fontSize: 20)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _widthController,
                      decoration: InputDecoration(
                        labelText: 'Width',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('×', style: TextStyle(fontSize: 20)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _heightController,
                      decoration: InputDecoration(
                        labelText: 'Height',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Weight
              const Text(
                'Weight',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _weightController,
                decoration: InputDecoration(
                  labelText: 'Weight (kg)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Shipping Locations Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shipping Locations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),

              // Sender Location
              Row(
                children: [
                  Icon(Icons.location_on, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  const Text(
                    'Sender Location',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _senderCountry,
                decoration: InputDecoration(
                  labelText: 'Country',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: CountriesData.countries.map((country) {
                  return DropdownMenuItem(value: country, child: Text(country));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _senderCountry = value;
                    _senderCity = null; // Reset city when country changes
                  });
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _senderCity,
                decoration: InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: _senderCountry != null
                    ? CountriesData.citiesByCountry[_senderCountry]!.map((
                        city,
                      ) {
                        return DropdownMenuItem(value: city, child: Text(city));
                      }).toList()
                    : [],
                onChanged: _senderCountry != null
                    ? (value) {
                        setState(() {
                          _senderCity = value;
                        });
                      }
                    : null,
              ),

              const SizedBox(height: 20),

              // Receiver Location
              Row(
                children: [
                  Icon(Icons.location_on, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  const Text(
                    'Receiver Location',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _receiverCountry,
                decoration: InputDecoration(
                  labelText: 'Country',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: CountriesData.countries.map((country) {
                  return DropdownMenuItem(value: country, child: Text(country));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _receiverCountry = value;
                    _receiverCity = null; // Reset city when country changes
                  });
                },
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _receiverCity,
                decoration: InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: _receiverCountry != null
                    ? CountriesData.citiesByCountry[_receiverCountry]!.map((
                        city,
                      ) {
                        return DropdownMenuItem(value: city, child: Text(city));
                      }).toList()
                    : [],
                onChanged: _receiverCountry != null
                    ? (value) {
                        setState(() {
                          _receiverCity = value;
                        });
                      }
                    : null,
              ),

              const SizedBox(height: 20),

              // Shipping Date
              Row(
                children: [
                  Icon(Icons.calendar_today, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  const Text(
                    'Shipping Date',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              InkWell(
                onTap: () => _selectShippingDate(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event, color: Colors.grey.shade600),
                      const SizedBox(width: 12),
                      Text(
                        _shippingDate != null
                            ? '${_shippingDate!.day}/${_shippingDate!.month}/${_shippingDate!.year}'
                            : 'Select shipping date',
                        style: TextStyle(
                          fontSize: 16,
                          color: _shippingDate != null
                              ? Colors.black87
                              : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Find Cheapest Shipping Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isFormValid ? _findCheapestShipping : null,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: _isFormValid
                  ? Colors.blue
                  : Colors.grey.shade300,
              disabledBackgroundColor: Colors.grey.shade300,
            ),
            child: Text(
              'Find Cheapest Shipping',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _isFormValid ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCourierCard(Map<String, dynamic> courier, bool isCheapest) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCheapest ? Colors.green : Colors.grey.shade200,
          width: isCheapest ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Courier Logo
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            padding: const EdgeInsets.all(8),
            child: Image.asset(courier['logo'], fit: BoxFit.contain),
          ),

          const SizedBox(width: 16),

          // Courier Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        courier['name'],
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    if (isCheapest) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'CHEAPEST',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Delivery: ${courier['deliveryDays']} days',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                // Real price or estimate badge + Source badge
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (courier['isRealPrice'] ?? false)
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: (courier['isRealPrice'] ?? false)
                              ? Colors.green.shade200
                              : Colors.orange.shade200,
                        ),
                      ),
                      child: Text(
                        (courier['isRealPrice'] ?? false)
                            ? 'Real-time Price'
                            : 'Estimated Price',
                        style: TextStyle(
                          fontSize: 10,
                          color: (courier['isRealPrice'] ?? false)
                              ? Colors.green.shade700
                              : Colors.orange.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (courier['source'] != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Text(
                          courier['source'],
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '\$${courier['calculatedPrice'].toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),

          // Select Button
          ElevatedButton(
            onPressed: () async {
              final courierName = (courier['name'] ?? '').toString();
              final isUpsSelection = courierName.toLowerCase().contains('ups');

              if (isUpsSelection) {
                await _openUpsRateCalculator();
                return;
              }

              if (!mounted) {
                return;
              }

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Selected $courierName'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isCheapest ? Colors.green : Colors.blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text(
              'Select',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection() {
    final results = _calculatedResults ?? _calculatePrices();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shipping route info
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.location_on, color: Colors.blue.shade700, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'From $_senderCity, $_senderCountry → $_receiverCity, $_receiverCountry',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Results List
        ...results.asMap().entries.map((entry) {
          return _buildCourierCard(entry.value, entry.key == 0);
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ship',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0a1128),
              ),
            ),
            Text(
              'Ease',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
            ),
          ],
        ),
        leading: _showResults
            ? IconButton(
                icon: Icon(Icons.arrow_back, color: Color(0xFF0a1128)),
                onPressed: () {
                  setState(() {
                    _showResults = false;
                  });
                },
              )
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: _showResults ? _buildResultsSection() : _buildInputSection(),
      ),
    );
  }
}
