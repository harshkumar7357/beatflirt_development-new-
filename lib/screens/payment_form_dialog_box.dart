import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beatflirt/core/services/auth_services.dart';

class PaymentFormDialog extends StatefulWidget {
  final String membershipId;
  final String planName;
  final String planPrice;
  final VoidCallback? onPaymentSuccess;

  const PaymentFormDialog({
    super.key,
    required this.membershipId,
    required this.planName,
    required this.planPrice,
    this.onPaymentSuccess,
  });

  @override
  State<PaymentFormDialog> createState() => _PaymentFormDialogState();
}

class _PaymentFormDialogState extends State<PaymentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _middleNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _address1Controller = TextEditingController();
  final TextEditingController _address2Controller = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // Dropdown values
  String? _selectedMonth;
  String? _selectedYear;
  String? _selectedCountry;
  String? _selectedState;

  // Data from API
  List<Map<String, dynamic>> _countries = [];
  List<Map<String, dynamic>> _states = [];
  List<String> _cities = [];

  bool _isLoadingCountries = false;
  bool _isLoadingStates = false;
  bool _isProcessingPayment = false;

  // Supported months
  final List<String> _months = [
    '01', '02', '03', '04', '05', '06', 
    '07', '08', '09', '10', '11', '12'
  ];

  // Supported years (next 15 years)
  final List<String> _years = List.generate(15, (index) => (DateTime.now().year + index).toString());

  @override
  void initState() {
    super.initState();
    _fetchCountries();
  }

  // ==================== API CALLS ====================
  
  // Fetch countries from API when dialog opens
  Future<void> _fetchCountries() async {
    setState(() => _isLoadingCountries = true);
    
    try {
      final token = await AuthService.getToken();
      final headers = {
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
        headers['access-token'] = token;
      }

      final response = await http.get(
        Uri.parse('https://app.beatflirtevent.com/App/auth/getCountry'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (data['status'] == '200' && data['data'] != null) {
          final List<dynamic> list = data['data'];
          setState(() {
            _countries = list.map((e) => {
              'id': e['id']?.toString() ?? '',
              'name': e['name']?.toString() ?? '',
            }).toList();
          });
          return;
        }
      }
      _loadMockCountries();
    } catch (e) {
      _loadMockCountries();
    } finally {
      setState(() => _isLoadingCountries = false);
    }
  }

  void _loadMockCountries() {
    _countries = [
      {'id': '1', 'name': 'United States'},
      {'id': '2', 'name': 'Canada'},
      {'id': '3', 'name': 'United Kingdom'},
      {'id': '4', 'name': 'Australia'},
      {'id': '5', 'name': 'India'},
      {'id': '6', 'name': 'Germany'},
      {'id': '7', 'name': 'France'},
      {'id': '8', 'name': 'Japan'},
      {'id': '9', 'name': 'Brazil'}
    ];
  }

  // Fetch states when country is selected
  Future<void> _fetchStates(String countryId) async {
    setState(() {
      _isLoadingStates = true;
      _selectedState = null;
      _states = [];
      _cities = [];
    });

    try {
      final token = await AuthService.getToken();
      final headers = {
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
        headers['access-token'] = token;
      }

      final response = await http.post(
        Uri.parse('https://app.beatflirtevent.com/App/auth/getState'),
        headers: headers,
        body: json.encode({'country_id': countryId}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (data['status'] == '200' && data['data'] != null) {
          final List<dynamic> list = data['data'];
          setState(() {
            _states = list.map((e) => {
              'id': e['id']?.toString() ?? '',
              'name': e['name']?.toString() ?? '',
              'country_id': e['country_id']?.toString() ?? '',
            }).toList();
          });
          return;
        }
      }
      _loadMockStates(countryId);
    } catch (e) {
      _loadMockStates(countryId);
    } finally {
      setState(() => _isLoadingStates = false);
    }
  }

  void _loadMockStates(String countryId) {
    if (countryId == '5') {
      _states = [
        {'id': '1', 'name': 'Maharashtra'},
        {'id': '2', 'name': 'Delhi'},
        {'id': '3', 'name': 'Karnataka'},
        {'id': '4', 'name': 'Tamil Nadu'},
      ];
    } else {
      _states = [
        {'id': '1', 'name': 'State 1'},
        {'id': '2', 'name': 'State 2'},
        {'id': '3', 'name': 'State 3'},
      ];
    }
  }

  // ==================== VALIDATION ====================
  
  String? _validateCardNumber(String? value) {
    if (value == null || value.isEmpty) return 'This field is required';
    if (value.length < 13 || value.length > 19) return 'Invalid card number';
    return null;
  }

  String? _validateCVV(String? value) {
    if (value == null || value.isEmpty) return 'This field is required';
    if (value.length < 3 || value.length > 4) return 'Invalid CVV';
    return null;
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required';
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required';
    if (value.length < 10) return 'Invalid phone number';
    return null;
  }

  String _generateOrderId() {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random();
    return List.generate(10, (index) => chars[rnd.nextInt(chars.length)]).join();
  }

  // ==================== PAYMENT SUBMISSION ====================
  
  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessingPayment = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';
      final orderId = _generateOrderId();

      final payload = {
        'membership_id': widget.membershipId,
        'user_id': userId,
        'order_id': orderId,
        'plan_name': widget.planName,
        'plan_price': widget.planPrice,
        'amount': widget.planPrice,
        'cardCode': _cvvController.text.trim(),
        'cardNumber': _cardNumberController.text.trim(),
        'month': _selectedMonth,
        'year': _selectedYear,
        'first_name': _firstNameController.text.trim(),
        'middle_name': _middleNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'address1': _address1Controller.text.trim(),
        'address2': _address2Controller.text.trim(),
        'city': _cityController.text.trim(),
        'country': _selectedCountry,
        'state': _selectedState,
        'phone': _phoneController.text.trim(),
        'pin_code': _zipController.text.trim(),
        'plan_year': 'Year',
        'prefix': '',
        'fax': '',
      };

      final token = await AuthService.getToken();
      final headers = {
        'Content-Type': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
        headers['access-token'] = token;
      }

      debugPrint('==================== PAYMENT SUBMIT START ====================');
      debugPrint('TOKEN: $token');
      debugPrint('HEADERS: $headers');
      debugPrint('PAYLOAD: ${json.encode(payload)}');
      debugPrint('==============================================================');

      final response = await http.post(
        Uri.parse('https://app.beatflirtevent.com/App/payment/membership_process_payment'),
        headers: headers,
        body: json.encode(payload),
      );

      debugPrint('==================== PAYMENT SUBMIT RESPONSE ====================');
      debugPrint('STATUS CODE: ${response.statusCode}');
      debugPrint('RESPONSE BODY: ${response.body}');
      debugPrint('=================================================================');

      setState(() => _isProcessingPayment = false);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == '200') {
          if (widget.onPaymentSuccess != null) {
            widget.onPaymentSuccess!();
          }
          _showSuccessDialog(data['transaction_id'] ?? '123456789');
        } else {
          _showErrorDialog(data['message'] ?? 'Payment failed. Please try again.');
        }
      } else {
        _showErrorDialog('Payment failed. Please try again.');
      }
    } catch (e) {
      setState(() => _isProcessingPayment = false);
      _showErrorDialog('An error occurred during payment processing: $e');
    }
  }

  void _showSuccessDialog(String transactionId) {
    Navigator.of(context).pop(); // Close payment form

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4CAF50),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 42),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Your payment was successful',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Thank you for your payment. we will be in contact with more details shortly',
                  style: TextStyle(fontSize: 15, color: Colors.black87),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Text(
                  'Transaction Id : $transactionId',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B0827),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 620,
        constraints: const BoxConstraints(maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF3B0827), Color(0xFF5E1D31)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Payment Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 22),
                    onPressed: () => Navigator.of(context).pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Form
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card Number
                      _buildLabel('Card Number *'),
                      TextFormField(
                        controller: _cardNumberController,
                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                        validator: _validateCardNumber,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(16),
                        ],
                        decoration: _inputDecoration('Enter Card Number'),
                      ),
                      const SizedBox(height: 16),

                      // Expiry + CVV Section
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final useMobileLayout = constraints.maxWidth < 450;
                          if (useMobileLayout) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildLabel('Expiry Month *'),
                                          DropdownButtonFormField<String>(
                                            initialValue: _selectedMonth,
                                            isExpanded: true,
                                            validator: (val) => val == null ? 'Required' : null,
                                            decoration: _inputDecoration('MM'),
                                            items: _months.map((month) {
                                              return DropdownMenuItem(value: month, child: Text(month));
                                            }).toList(),
                                            onChanged: (value) => setState(() => _selectedMonth = value),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          _buildLabel('Expiry Year *'),
                                          DropdownButtonFormField<String>(
                                            initialValue: _selectedYear,
                                            isExpanded: true,
                                            validator: (val) => val == null ? 'Required' : null,
                                            decoration: _inputDecoration('YYYY'),
                                            items: _years.map((year) {
                                              return DropdownMenuItem(value: year, child: Text(year));
                                            }).toList(),
                                            onChanged: (value) => setState(() => _selectedYear = value),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildLabel('CVV *'),
                                TextFormField(
                                  controller: _cvvController,
                                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                                  validator: _validateCVV,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(4),
                                  ],
                                  decoration: _inputDecoration('CVV'),
                                ),
                              ],
                            );
                          } else {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Expiration Month *'),
                                      DropdownButtonFormField<String>(
                                        initialValue: _selectedMonth,
                                        isExpanded: true,
                                        validator: (val) => val == null ? 'Required' : null,
                                        decoration: _inputDecoration('Month'),
                                        items: _months.map((month) {
                                          return DropdownMenuItem(value: month, child: Text(month));
                                        }).toList(),
                                        onChanged: (value) => setState(() => _selectedMonth = value),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Expiry Year *'),
                                      DropdownButtonFormField<String>(
                                        initialValue: _selectedYear,
                                        isExpanded: true,
                                        validator: (val) => val == null ? 'Required' : null,
                                        decoration: _inputDecoration('Year'),
                                        items: _years.map((year) {
                                          return DropdownMenuItem(value: year, child: Text(year));
                                        }).toList(),
                                        onChanged: (value) => setState(() => _selectedYear = value),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('CVV *'),
                                      TextFormField(
                                        controller: _cvvController,
                                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                                        validator: _validateCVV,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(4),
                                        ],
                                        decoration: _inputDecoration('CVV'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Name Section
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final useMobileLayout = constraints.maxWidth < 450;
                          if (useMobileLayout) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('First Name *'),
                                TextFormField(
                                  controller: _firstNameController,
                                  validator: _validateRequired,
                                  decoration: _inputDecoration('First Name'),
                                ),
                                const SizedBox(height: 16),
                                _buildLabel('Middle Name'),
                                TextFormField(
                                  controller: _middleNameController,
                                  decoration: _inputDecoration('Middle Name'),
                                ),
                                const SizedBox(height: 16),
                                _buildLabel('Last Name *'),
                                TextFormField(
                                  controller: _lastNameController,
                                  validator: _validateRequired,
                                  decoration: _inputDecoration('Last Name'),
                                ),
                              ],
                            );
                          } else {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('First Name *'),
                                      TextFormField(
                                        controller: _firstNameController,
                                        validator: _validateRequired,
                                        decoration: _inputDecoration('First Name'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Middle Name'),
                                      TextFormField(
                                        controller: _middleNameController,
                                        decoration: _inputDecoration('Middle Name'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Last Name *'),
                                      TextFormField(
                                        controller: _lastNameController,
                                        validator: _validateRequired,
                                        decoration: _inputDecoration('Last Name'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Address
                      _buildLabel('Address Line 1 *'),
                      TextFormField(
                        controller: _address1Controller,
                        validator: _validateRequired,
                        decoration: _inputDecoration('Address Line 1'),
                      ),
                      const SizedBox(height: 16),

                      _buildLabel('Address Line 2'),
                      TextFormField(
                        controller: _address2Controller,
                        decoration: _inputDecoration('Address Line 2 (Optional)'),
                      ),
                      const SizedBox(height: 16),

                      // Country / State / City Section
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final useMobileLayout = constraints.maxWidth < 450;
                          if (useMobileLayout) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Country *'),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedCountry,
                                  isExpanded: true,
                                  validator: (val) => val == null ? 'Required' : null,
                                  decoration: _inputDecoration('Select Country'),
                                  items: _countries.map((country) {
                                    return DropdownMenuItem(
                                      value: country['id'].toString(),
                                      child: Text(country['name'].toString()),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() => _selectedCountry = value);
                                    if (value != null) _fetchStates(value);
                                  },
                                ),
                                const SizedBox(height: 16),
                                _buildLabel('State *'),
                                DropdownButtonFormField<String>(
                                  initialValue: _selectedState,
                                  isExpanded: true,
                                  validator: (val) => val == null ? 'Required' : null,
                                  decoration: _inputDecoration('Select State'),
                                  items: _states.map((state) {
                                    return DropdownMenuItem(
                                      value: state['name'].toString(),
                                      child: Text(state['name'].toString()),
                                    );
                                  }).toList(),
                                  onChanged: (value) => setState(() => _selectedState = value),
                                ),
                                const SizedBox(height: 16),
                                _buildLabel('City *'),
                                TextFormField(
                                  controller: _cityController,
                                  validator: _validateRequired,
                                  decoration: _inputDecoration('City'),
                                ),
                              ],
                            );
                          } else {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Country *'),
                                      DropdownButtonFormField<String>(
                                        initialValue: _selectedCountry,
                                        isExpanded: true,
                                        validator: (val) => val == null ? 'Required' : null,
                                        decoration: _inputDecoration('Country'),
                                        items: _countries.map((country) {
                                          return DropdownMenuItem(
                                            value: country['id'].toString(),
                                            child: Text(country['name'].toString()),
                                          );
                                        }).toList(),
                                        onChanged: (value) {
                                          setState(() => _selectedCountry = value);
                                          if (value != null) _fetchStates(value);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('State *'),
                                      DropdownButtonFormField<String>(
                                        initialValue: _selectedState,
                                        isExpanded: true,
                                        validator: (val) => val == null ? 'Required' : null,
                                        decoration: _inputDecoration('State'),
                                        items: _states.map((state) {
                                          return DropdownMenuItem(
                                            value: state['name'].toString(),
                                            child: Text(state['name'].toString()),
                                          );
                                        }).toList(),
                                        onChanged: (value) => setState(() => _selectedState = value),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('City *'),
                                      TextFormField(
                                        controller: _cityController,
                                        validator: _validateRequired,
                                        decoration: _inputDecoration('City'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Zip + Phone Section
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final useMobileLayout = constraints.maxWidth < 450;
                          if (useMobileLayout) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Zip/Postal Code *'),
                                TextFormField(
                                  controller: _zipController,
                                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                                  validator: _validateRequired,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  decoration: _inputDecoration('Zip Code'),
                                ),
                                const SizedBox(height: 16),
                                _buildLabel('Phone Number *'),
                                TextFormField(
                                  controller: _phoneController,
                                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                                  validator: _validatePhone,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                                    LengthLimitingTextInputFormatter(15),
                                  ],
                                  decoration: _inputDecoration('Phone Number'),
                                ),
                              ],
                            );
                          } else {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Zip/Postal Code *'),
                                      TextFormField(
                                        controller: _zipController,
                                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                                        validator: _validateRequired,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(10),
                                        ],
                                        decoration: _inputDecoration('Zip Code'),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLabel('Phone Number *'),
                                      TextFormField(
                                        controller: _phoneController,
                                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                                        validator: _validatePhone,
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                                          LengthLimitingTextInputFormatter(15),
                                        ],
                                        decoration: _inputDecoration('Phone Number'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 24),

                      // Supported cards note
                      const Text(
                        '**Supports all major credit cards(Visa, Mastercard, Discover, American Express, japan Credit Bureau (JCB), Diners Club)**',
                        style: TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Buy Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isProcessingPayment ? null : _submitPayment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B0827),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: _isProcessingPayment
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Buy',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF8B4D73)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF8B4D73)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF3B0827), width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    );
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cvvController.dispose();
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _zipController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
}
