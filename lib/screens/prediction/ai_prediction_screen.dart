import 'package:flutter/material.dart';
import '../../services/ai_prediction_service.dart';

class AIPredictionScreen extends StatefulWidget {
  const AIPredictionScreen({super.key});

  @override
  State<AIPredictionScreen> createState() => _AIPredictionScreenState();
}

class _AIPredictionScreenState extends State<AIPredictionScreen> {
  final _service = AIPredictionService();

  // â”€â”€ Location selections â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  String? _senderCountry;
  String? _senderCity;
  String? _receiverCountry;
  String? _receiverCity;

  List<String> _allCountries = AIPredictionService.fallbackCountries;
  List<String> _senderCities = [];
  List<String> _receiverCities = [];

  // â”€â”€ Package info â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  String? _selectedSize;
  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();

  static const Map<String, Map<String, String>> _packageSizes = {
    'XS': {'length': '12', 'width': '12', 'height': '5', 'weight': '1'},
    'S': {'length': '22', 'width': '15', 'height': '10', 'weight': '2'},
    'M': {'length': '30', 'width': '20', 'height': '15', 'weight': '5'},
    'L': {'length': '40', 'width': '30', 'height': '20', 'weight': '10'},
    'XL': {'length': '50', 'width': '40', 'height': '30', 'weight': '20'},
  };

  // â”€â”€ Dates â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  DateTime? _startDate;
  DateTime? _endDate;

  // â”€â”€ State â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  bool _isLoadingCountries = false;
  bool _isLoadingSenderCities = false;
  bool _isLoadingReceiverCities = false;
  bool _isPredicting = false;
  bool _isLoadingMarket = false;
  String? _errorMessage;
  Map<String, dynamic>? _result; // API response from /predict-range
  Map<String, dynamic>? _marketSnapshot; // Live market conditions

  @override
  void initState() {
    super.initState();
    _loadCountries(); // background refresh from API
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  // â”€â”€ Load data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _loadCountries() async {
    setState(() => _isLoadingCountries = true);
    final countries = await _service.fetchCountries();
    if (mounted)
      setState(() {
        _allCountries = countries;
        _isLoadingCountries = false;
      });
  }

  Future<void> _loadMarketConditions({
    String origin = '',
    String dest = '',
  }) async {
    setState(() => _isLoadingMarket = true);
    final snapshot = await _service.fetchMarketConditions(
      originCountry: origin,
      destinationCountry: dest,
    );
    if (mounted)
      setState(() {
        _marketSnapshot = snapshot;
        _isLoadingMarket = false;
      });
  }

  Future<void> _loadCities(String country, {required bool isSender}) async {
    setState(() {
      if (isSender)
        _isLoadingSenderCities = true;
      else
        _isLoadingReceiverCities = true;
    });
    final cities = await _service.fetchCities(country);
    if (!mounted) return;
    setState(() {
      if (isSender) {
        _isLoadingSenderCities = false;
        _senderCities = cities;
        _senderCity = null;
      } else {
        _isLoadingReceiverCities = false;
        _receiverCities = cities;
        _receiverCity = null;
      }
    });
  }

  // â”€â”€ Package size preset â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void _selectSize(String size) {
    final d = _packageSizes[size]!;
    setState(() {
      _selectedSize = size;
      _lengthController.text = d['length']!;
      _widthController.text = d['width']!;
      _heightController.text = d['height']!;
      _weightController.text = d['weight']!;
      _errorMessage = null;
    });
  }

  // â”€â”€ Date picker â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (_startDate ?? now)
          : (_endDate ?? now.add(const Duration(days: 7))),
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF034078),
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(_startDate!))
          _endDate = null;
      } else {
        _endDate = picked;
      }
      _errorMessage = null;
    });
  }

  // â”€â”€ Validation â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  String? _validate() {
    if (_senderCountry == null || _senderCity == null)
      return 'Please select sender country and city';
    if (_receiverCountry == null || _receiverCity == null)
      return 'Please select receiver country and city';
    if (_lengthController.text.isEmpty ||
        _widthController.text.isEmpty ||
        _heightController.text.isEmpty ||
        _weightController.text.isEmpty)
      return 'Please enter package dimensions and weight';
    if (_startDate == null || _endDate == null)
      return 'Please select a date range';
    if (_endDate!.difference(_startDate!).inDays < 1)
      return 'End date must be after start date';
    if (_endDate!.difference(_startDate!).inDays > 14)
      return 'Date range cannot exceed 14 days';
    return null;
  }

  // â”€â”€ Predict â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _predict() async {
    final err = _validate();
    if (err != null) {
      setState(() => _errorMessage = err);
      return;
    }

    // Domestic shipping notice
    if (_senderCountry == _receiverCountry) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF034078)),
              SizedBox(width: 8),
              Text('Domestic Shipping'),
            ],
          ),
          content: Text(
            'You selected $_senderCountry â†’ $_receiverCountry.\n\n'
            'The AI will estimate based on distance between '
            '$_senderCity and $_receiverCity within the same country.\n\n'
            'For exact domestic rates, contact your local carrier directly.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF034078),
              ),
              child: const Text(
                'Continue Anyway',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() {
      _isPredicting = true;
      _errorMessage = null;
      _result = null;
    });

    final result = await _service.predictDateRange(
      originCountry: _senderCountry!,
      originCity: _senderCity!,
      destinationCountry: _receiverCountry!,
      destinationCity: _receiverCity!,
      weightKg: double.tryParse(_weightController.text) ?? 1.0,
      lengthCm: double.tryParse(_lengthController.text) ?? 10.0,
      widthCm: double.tryParse(_widthController.text) ?? 10.0,
      heightCm: double.tryParse(_heightController.text) ?? 10.0,
      startDate: _startDate!,
      endDate: _endDate!,
    );

    setState(() {
      _isPredicting = false;
      if (result != null) {
        _result = result;
      } else {
        _errorMessage =
            'Could not reach AI server. Make sure ml_api_server_geographic.py is running.';
      }
    });
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  BUILD
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  @override
  Widget build(BuildContext context) {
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
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                const Text(
                  'Predict Best Shipping Days',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Select locations, package size and date range to see price trends per day',
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                ),
                const SizedBox(height: 32),

                // â”€â”€ Sender â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                _sectionTitle('Sender Information'),
                const SizedBox(height: 12),
                _locationRow(isSender: true),

                const SizedBox(height: 24),

                // â”€â”€ Receiver â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                _sectionTitle('Receiver Information'),
                const SizedBox(height: 12),
                _locationRow(isSender: false),

                const SizedBox(height: 24),

                // â”€â”€ Package â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                _sectionTitle('Package Information'),
                const SizedBox(height: 12),
                _packageCard(),

                const SizedBox(height: 24),

                // â”€â”€ Date Range â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                _sectionTitle('Date Range'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _dateTile(
                        'Start Date',
                        _startDate,
                        () => _pickDate(true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dateTile(
                        'End Date',
                        _endDate,
                        () => _pickDate(false),
                      ),
                    ),
                  ],
                ),

                // â”€â”€ Error â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  _errorBanner(_errorMessage!),
                ],

                const SizedBox(height: 24),

                // â”€â”€ Predict Button â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isPredicting ? null : _predict,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B35),
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 5,
                    ),
                    child: _isPredicting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.psychology, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'Predict Cheapest Days',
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

                if (_isPredicting) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child: Text(
                      'Analyzing shipping price trends...',
                      style: TextStyle(
                        color: Colors.white70,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],

                // â”€â”€ Results â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                if (_result != null) ...[
                  const SizedBox(height: 32),
                  _resultsCard(),
                ],

                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  //  WIDGET BUILDERS
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  );

  // â”€â”€ Location row (country dropdown + city dropdown) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _locationRow({required bool isSender}) {
    final country = isSender ? _senderCountry : _receiverCountry;
    final city = isSender ? _senderCity : _receiverCity;
    final cities = isSender ? _senderCities : _receiverCities;

    return Row(
      children: [
        Expanded(
          child: _whiteDropdown<String>(
            label: 'Country',
            icon: Icons.public,
            value: country,
            items: _allCountries,
            hint: _isLoadingCountries ? 'Loading...' : 'Select Country',
            onChanged: (v) {
              setState(() {
                if (isSender) {
                  _senderCountry = v;
                  _senderCity = null;
                } else {
                  _receiverCountry = v;
                  _receiverCity = null;
                }
                _errorMessage = null;
              });
              if (v != null) {
                _loadCities(v, isSender: isSender);
                final o = isSender ? v : (_senderCountry ?? '');
                final d = isSender ? (_receiverCountry ?? '') : v;
                if (o.isNotEmpty && d.isNotEmpty)
                  _loadMarketConditions(origin: o, dest: d);
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _whiteDropdown<String>(
            label: 'City',
            icon: Icons.location_city,
            value: city,
            items: cities,
            hint: country == null
                ? 'Select Country First'
                : ((isSender
                          ? _isLoadingSenderCities
                          : _isLoadingReceiverCities)
                      ? 'Loading...'
                      : (cities.isEmpty ? 'No cities found' : 'Select City')),
            onChanged:
                (country == null ||
                    (isSender
                        ? _isLoadingSenderCities
                        : _isLoadingReceiverCities) ||
                    cities.isEmpty)
                ? null
                : (v) {
                    setState(() {
                      if (isSender)
                        _senderCity = v;
                      else
                        _receiverCity = v;
                      _errorMessage = null;
                    });
                  },
          ),
        ),
      ],
    );
  }

  // â”€â”€ Generic white dropdown â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _whiteDropdown<T>({
    required String label,
    required IconData icon,
    required T? value,
    required List<T> items,
    required String hint,
    required ValueChanged<T?>? onChanged,
  }) {
    return Container(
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
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF034078), fontSize: 12),
          prefixIcon: Icon(icon, color: const Color(0xFF034078), size: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
        hint: Text(
          hint,
          style: TextStyle(color: Colors.grey[400], fontSize: 13),
        ),
        isExpanded: true,
        items: items
            .map(
              (item) => DropdownMenuItem<T>(
                value: item,
                child: Text(
                  item.toString(),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  // â”€â”€ Package card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _packageCard() {
    return Container(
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
          // Size selector
          const Text(
            'Box Size',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF034078),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedSize,
            decoration: InputDecoration(
              labelText: 'Select Preset Size',
              labelStyle: const TextStyle(
                color: Color(0xFF034078),
                fontSize: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            items: _packageSizes.entries
                .map(
                  (e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(
                      '${e.key} â€” ${e.value['length']}Ã—${e.value['width']}Ã—${e.value['height']} cm, ${e.value['weight']} kg',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) _selectSize(v);
            },
          ),
          const SizedBox(height: 16),

          // Dimensions
          const Text(
            'Custom Dimensions (cm)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF034078),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _numField(_lengthController, 'Length')),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Ã—',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(child: _numField(_widthController, 'Width')),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Ã—',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(child: _numField(_heightController, 'Height')),
            ],
          ),
          const SizedBox(height: 16),

          // Weight
          const Text(
            'Weight (kg)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF034078),
            ),
          ),
          const SizedBox(height: 8),
          _numField(
            _weightController,
            'Weight (kg)',
            icon: Icons.monitor_weight,
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String label, {IconData? icon}) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => setState(() => _errorMessage = null),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF034078), fontSize: 12),
        prefixIcon: icon != null
            ? Icon(icon, color: const Color(0xFF034078), size: 20)
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  // â”€â”€ Date tile â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _dateTile(String label, DateTime? date, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  color: Color(0xFF034078),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  date != null
                      ? '${date.day}/${date.month}/${date.year}'
                      : 'Select Date',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: date != null ? Colors.black87 : Colors.grey[400],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€ Error banner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _errorBanner(String msg) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Colors.red.shade200),
    ),
    child: Row(
      children: [
        Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            msg,
            style: TextStyle(color: Colors.red.shade700, fontSize: 14),
          ),
        ),
      ],
    ),
  );

  // â”€â”€ Results card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _resultsCard() {
    final days = List<Map<String, dynamic>>.from(_result!['daily_predictions']);
    final cheapest = _result!['cheapest_day'] as Map<String, dynamic>;
    final isDomestic = _result!['is_domestic'] as bool;
    final distance = _result!['distance_km'];
    final route = _result!['origin'] + ' -> ' + _result!['destination'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Route info strip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              const Icon(Icons.route, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  route,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '${distance.toStringAsFixed(0)} km',
                style: const TextStyle(fontSize: 12, color: Colors.white60),
              ),
              if (isDomestic) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'Domestic',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Best day hero card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green.shade600, Colors.green.shade400],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.star_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Best Day to Ship',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${cheapest['day_name']}, ${_fmtDate(cheapest['date'])}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Lowest predicted cost in your selected range',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Calendar card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Shipping Cost Calendar',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF034078),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Prices shown: avg of Economy & Standard. Tap day for all details',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              _calendarGrid(days, cheapestDate: cheapest['date'] as String),
              const SizedBox(height: 16),
              _legend(),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Live market conditions
        if (_isLoadingMarket)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white70,
                  ),
                ),
                SizedBox(width: 10),
                Text(
                  'Fetching live market data...',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
          )
        else if (_marketSnapshot != null)
          _marketConditionsCard(_marketSnapshot!),
      ],
    );
  }

  // â”€â”€ Legend â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  // ── Live Market Conditions card ──────────────────────────────────────────
  Widget _marketConditionsCard(Map<String, dynamic> snap) {
    final fuel = snap['fuel_surcharge'] as Map<String, dynamic>;
    final seasonal = snap['seasonal_demand'] as Map<String, dynamic>;
    final fx = snap['fx_conditions'] as Map<String, dynamic>;
    final overall = snap['overall_impact'] as String;
    final sentiment = snap['market_sentiment'] as String;

    Color sentimentColor;
    IconData sentimentIcon;
    final overallMult = (snap['overall_multiplier'] as num).toDouble();
    if (overallMult < 0.95) {
      sentimentColor = Colors.green.shade700;
      sentimentIcon = Icons.thumb_up;
    } else if (overallMult < 1.10) {
      sentimentColor = Colors.blue.shade700;
      sentimentIcon = Icons.check_circle;
    } else if (overallMult < 1.30) {
      sentimentColor = Colors.orange.shade700;
      sentimentIcon = Icons.warning_amber;
    } else {
      sentimentColor = Colors.red.shade700;
      sentimentIcon = Icons.trending_up;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: sentimentColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sentimentColor.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(sentimentIcon, size: 16, color: sentimentColor),
              const SizedBox(width: 6),
              Text(
                'Live Market Conditions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: sentimentColor,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: sentimentColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Overall $overall',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: sentimentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            sentiment,
            style: TextStyle(fontSize: 11, color: sentimentColor),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _mktTile(
                Icons.local_gas_station,
                'Fuel',
                fuel['impact'] as String,
                '\$${fuel['price_usd']} • ${(fuel['price_type'] as String).split(' ').take(2).join(' ')}',
                Colors.deepPurple,
              ),
              const SizedBox(width: 8),
              _mktTile(
                Icons.event,
                'Seasonal',
                seasonal['impact'] as String,
                seasonal['season'] as String,
                Colors.teal,
              ),
              const SizedBox(width: 8),
              _mktTile(
                Icons.currency_exchange,
                'FX Rates',
                fx['impact'] as String,
                fx['note'] as String,
                Colors.indigo,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mktTile(
    IconData icon,
    String title,
    String impact,
    String sub,
    Color color,
  ) {
    final isPositive = impact.startsWith('+') && impact != '+0%';
    final isNeutral =
        impact == '0% (neutral)' ||
        impact.startsWith('+0') ||
        impact.startsWith('-0');
    final tileColor = isNeutral
        ? Colors.grey.shade600
        : isPositive
        ? Colors.red.shade600
        : Colors.green.shade600;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: color),
                const SizedBox(width: 3),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              impact,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: tileColor,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              sub,
              style: TextStyle(fontSize: 9, color: Colors.grey.shade600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _calendarGrid(
    List<Map<String, dynamic>> days, {
    String cheapestDate = '',
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 0.72,
      ),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        final level = day['price_level'] as String;
        final color = _levelColor(level);
        final isBest = day['date'] == cheapestDate;

        // Calculate merged price (Economy + Standard) / 2
        final prices = day['prices'] as Map<String, dynamic>;
        final economy = (prices['Economy'] as num).toDouble();
        final standard = (prices['Standard'] as num).toDouble();
        final mergedPrice = (economy + standard) / 2;

        return InkWell(
          onTap: () => _showDayDetail(day),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              color: isBest ? Colors.green.shade600 : color.withOpacity(0.15),
              border: Border.all(
                color: isBest ? Colors.green.shade700 : color,
                width: isBest ? 2.5 : 1.5,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: isBest
                  ? [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isBest)
                  const Icon(Icons.star_rounded, size: 8, color: Colors.white)
                else
                  const SizedBox(height: 8),
                Text(
                  day['day_name'] as String,
                  style: TextStyle(
                    fontSize: 6.5,
                    fontWeight: FontWeight.bold,
                    color: isBest ? Colors.white : color,
                  ),
                ),
                Text(
                  '${day['day_number']}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isBest ? Colors.white : color,
                  ),
                ),
                Text(
                  '\$${mergedPrice.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: isBest ? Colors.white : color,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDayDetail(Map<String, dynamic> day) {
    final prices = day['prices'] as Map<String, dynamic>;
    final level = day['price_level'] as String;
    final factors = day['factors'] as Map<String, dynamic>?;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('${day['day_name']}, ${_fmtDate(day['date'])}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _priceRow('Economy', prices['Economy'], Colors.green),
              const Divider(),
              _priceRow('Standard', prices['Standard'], Colors.blue),
              const Divider(),
              _priceRow('Express', prices['Express'], Colors.orange),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _levelColor(level).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _levelLabel(level),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _levelColor(level),
                  ),
                ),
              ),
              if (factors != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Why this price?',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                _factorRow(
                  Icons.local_gas_station,
                  'Fuel Surcharge',
                  'Brent Crude ${factors['fuel'] is Map ? (factors['fuel'] as Map)['price_type'] ?? '' : ''}',
                  (factors['fuel'] is Map
                          ? (factors['fuel'] as Map)['multiplier']
                          : factors['fuel']) ??
                      1.0,
                ),
                _factorRow(
                  Icons.calendar_today,
                  'Seasonal Demand',
                  '',
                  (factors['seasonal'] is Map
                          ? (factors['seasonal'] as Map)['multiplier']
                          : factors['seasonal']) ??
                      1.0,
                ),
                _factorRow(
                  Icons.schedule,
                  'Lead Time',
                  '',
                  (factors['lead_time'] is Map
                          ? (factors['lead_time'] as Map)['multiplier']
                          : factors['lead_time']) ??
                      1.0,
                ),
                _factorRow(
                  Icons.today,
                  'Day of Week',
                  '',
                  (factors['day_of_week'] is Map
                          ? (factors['day_of_week'] as Map)['multiplier']
                          : factors['day_of_week']) ??
                      1.0,
                ),
                const Divider(),
                _factorRow(
                  Icons.calculate,
                  'Combined Factor',
                  '',
                  (factors['combined'] is Map
                          ? (factors['combined'] as Map)['multiplier']
                          : factors['combined']) ??
                      1.0,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, dynamic price, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(
            '\$${(price as num).toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _factorRow(IconData icon, String label, String sub, dynamic mult) {
    final m = (mult is num ? mult : 1.0).toDouble();
    final pct = ((m - 1.0) * 100).round();
    final pctStr = pct > 0 ? '+$pct%' : '$pct%';
    final Color pctColor = pct > 10
        ? Colors.red.shade700
        : pct > 2
        ? Colors.orange.shade700
        : pct < -3
        ? Colors.green.shade700
        : Colors.grey.shade600;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                  ),
              ],
            ),
          ),
          Text(
            pctStr,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: pctColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _legendChip(Colors.green, 'Cheapest', 'Tue/Wed'),
        _legendChip(Colors.amber.shade700, 'Average', 'Mon/Thu'),
        _legendChip(Colors.orange, 'Expensive', 'Fri/Sun'),
        _legendChip(Colors.red, 'Most Exp', 'Saturday'),
      ],
    );
  }

  Widget _legendChip(Color color, String label, String sub) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withOpacity(0.3),
            border: Border.all(color: color, width: 2),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            ),
            Text(sub, style: TextStyle(fontSize: 9, color: Colors.grey[600])),
          ],
        ),
      ],
    );
  }

  // â”€â”€ Helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Color _levelColor(String level) {
    switch (level) {
      case 'cheapest':
        return Colors.green;
      case 'average':
        return Colors.amber.shade700;
      case 'expensive':
        return Colors.orange;
      case 'very_expensive':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _levelLabel(String level) {
    switch (level) {
      case 'cheapest':
        return 'Best day to ship!';
      case 'average':
        return 'Normal shipping cost';
      case 'expensive':
        return 'Above average cost';
      case 'very_expensive':
        return 'Avoid if possible - High cost';
      default:
        return '';
    }
  }

  String _fmtDate(String iso) {
    final d = DateTime.parse(iso);
    return '${d.day}/${d.month}/${d.year}';
  }
}
