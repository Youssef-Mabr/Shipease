import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import '../../widgets/loading_overlay.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String _selectedCountryCode = '+1';
  bool _passwordVisible = false;
  bool _confirmPasswordVisible = false;

  // Field validation states
  bool _phoneValid = false;
  bool _emailValid = false;
  bool _passwordValid = false;
  bool _confirmPasswordValid = false;

  // Error messages
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;

  final List<Map<String, String>> _countryCodes = [
    {'code': '+1', 'country': 'United States', 'flag': '🇺🇸'},
    {'code': '+1-CA', 'country': 'Canada', 'flag': '🇨🇦'},
    {'code': '+20', 'country': 'Egypt', 'flag': '🇪🇬'},
    {'code': '+27', 'country': 'South Africa', 'flag': '🇿🇦'},
    {'code': '+30', 'country': 'Greece', 'flag': '🇬🇷'},
    {'code': '+31', 'country': 'Netherlands', 'flag': '🇳🇱'},
    {'code': '+32', 'country': 'Belgium', 'flag': '🇧🇪'},
    {'code': '+33', 'country': 'France', 'flag': '🇫🇷'},
    {'code': '+34', 'country': 'Spain', 'flag': '🇪🇸'},
    {'code': '+36', 'country': 'Hungary', 'flag': '🇭🇺'},
    {'code': '+39', 'country': 'Italy', 'flag': '🇮🇹'},
    {'code': '+40', 'country': 'Romania', 'flag': '🇷🇴'},
    {'code': '+41', 'country': 'Switzerland', 'flag': '🇨🇭'},
    {'code': '+43', 'country': 'Austria', 'flag': '🇦🇹'},
    {'code': '+44', 'country': 'United Kingdom', 'flag': '🇬🇧'},
    {'code': '+45', 'country': 'Denmark', 'flag': '🇩🇰'},
    {'code': '+46', 'country': 'Sweden', 'flag': '🇸🇪'},
    {'code': '+47', 'country': 'Norway', 'flag': '🇳🇴'},
    {'code': '+48', 'country': 'Poland', 'flag': '🇵🇱'},
    {'code': '+49', 'country': 'Germany', 'flag': '🇩🇪'},
    {'code': '+51', 'country': 'Peru', 'flag': '🇵🇪'},
    {'code': '+52', 'country': 'Mexico', 'flag': '🇲🇽'},
    {'code': '+53', 'country': 'Cuba', 'flag': '🇨🇺'},
    {'code': '+54', 'country': 'Argentina', 'flag': '🇦🇷'},
    {'code': '+55', 'country': 'Brazil', 'flag': '🇧🇷'},
    {'code': '+56', 'country': 'Chile', 'flag': '🇨🇱'},
    {'code': '+57', 'country': 'Colombia', 'flag': '🇨🇴'},
    {'code': '+58', 'country': 'Venezuela', 'flag': '🇻🇪'},
    {'code': '+60', 'country': 'Malaysia', 'flag': '🇲🇾'},
    {'code': '+61', 'country': 'Australia', 'flag': '🇦🇺'},
    {'code': '+62', 'country': 'Indonesia', 'flag': '🇮🇩'},
    {'code': '+63', 'country': 'Philippines', 'flag': '🇵🇭'},
    {'code': '+64', 'country': 'New Zealand', 'flag': '🇳🇿'},
    {'code': '+65', 'country': 'Singapore', 'flag': '🇸🇬'},
    {'code': '+66', 'country': 'Thailand', 'flag': '🇹🇭'},
    {'code': '+81', 'country': 'Japan', 'flag': '🇯🇵'},
    {'code': '+82', 'country': 'South Korea', 'flag': '🇰🇷'},
    {'code': '+84', 'country': 'Vietnam', 'flag': '🇻🇳'},
    {'code': '+86', 'country': 'China', 'flag': '🇨🇳'},
    {'code': '+90', 'country': 'Turkey', 'flag': '🇹🇷'},
    {'code': '+91', 'country': 'India', 'flag': '🇮🇳'},
    {'code': '+92', 'country': 'Pakistan', 'flag': '🇵🇰'},
    {'code': '+93', 'country': 'Afghanistan', 'flag': '🇦🇫'},
    {'code': '+94', 'country': 'Sri Lanka', 'flag': '🇱🇰'},
    {'code': '+95', 'country': 'Myanmar', 'flag': '🇲🇲'},
    {'code': '+98', 'country': 'Iran', 'flag': '🇮🇷'},
    {'code': '+212', 'country': 'Morocco', 'flag': '🇲🇦'},
    {'code': '+213', 'country': 'Algeria', 'flag': '🇩🇿'},
    {'code': '+216', 'country': 'Tunisia', 'flag': '🇹🇳'},
    {'code': '+218', 'country': 'Libya', 'flag': '🇱🇾'},
    {'code': '+220', 'country': 'Gambia', 'flag': '🇬🇲'},
    {'code': '+221', 'country': 'Senegal', 'flag': '🇸🇳'},
    {'code': '+223', 'country': 'Mali', 'flag': '🇲🇱'},
    {'code': '+224', 'country': 'Guinea', 'flag': '🇬🇳'},
    {'code': '+225', 'country': 'Ivory Coast', 'flag': '🇨🇮'},
    {'code': '+226', 'country': 'Burkina Faso', 'flag': '🇧🇫'},
    {'code': '+227', 'country': 'Niger', 'flag': '🇳🇪'},
    {'code': '+228', 'country': 'Togo', 'flag': '🇹🇬'},
    {'code': '+229', 'country': 'Benin', 'flag': '🇧🇯'},
    {'code': '+230', 'country': 'Mauritius', 'flag': '🇲🇺'},
    {'code': '+231', 'country': 'Liberia', 'flag': '🇱🇷'},
    {'code': '+232', 'country': 'Sierra Leone', 'flag': '🇸🇱'},
    {'code': '+233', 'country': 'Ghana', 'flag': '🇬🇭'},
    {'code': '+234', 'country': 'Nigeria', 'flag': '🇳🇬'},
    {'code': '+235', 'country': 'Chad', 'flag': '🇹🇩'},
    {'code': '+236', 'country': 'Central African Rep.', 'flag': '🇨🇫'},
    {'code': '+237', 'country': 'Cameroon', 'flag': '🇨🇲'},
    {'code': '+238', 'country': 'Cape Verde', 'flag': '🇨🇻'},
    {'code': '+239', 'country': 'São Tomé', 'flag': '🇸🇹'},
    {'code': '+240', 'country': 'Equatorial Guinea', 'flag': '🇬🇶'},
    {'code': '+241', 'country': 'Gabon', 'flag': '🇬🇦'},
    {'code': '+242', 'country': 'Congo', 'flag': '🇨🇬'},
    {'code': '+243', 'country': 'DR Congo', 'flag': '🇨🇩'},
    {'code': '+244', 'country': 'Angola', 'flag': '🇦🇴'},
    {'code': '+245', 'country': 'Guinea-Bissau', 'flag': '🇬🇼'},
    {'code': '+246', 'country': 'British Indian Ocean', 'flag': '🇮🇴'},
    {'code': '+248', 'country': 'Seychelles', 'flag': '🇸🇨'},
    {'code': '+249', 'country': 'Sudan', 'flag': '🇸🇩'},
    {'code': '+250', 'country': 'Rwanda', 'flag': '🇷🇼'},
    {'code': '+251', 'country': 'Ethiopia', 'flag': '🇪🇹'},
    {'code': '+252', 'country': 'Somalia', 'flag': '🇸🇴'},
    {'code': '+253', 'country': 'Djibouti', 'flag': '🇩🇯'},
    {'code': '+254', 'country': 'Kenya', 'flag': '🇰🇪'},
    {'code': '+255', 'country': 'Tanzania', 'flag': '🇹🇿'},
    {'code': '+256', 'country': 'Uganda', 'flag': '🇺🇬'},
    {'code': '+257', 'country': 'Burundi', 'flag': '🇧🇮'},
    {'code': '+258', 'country': 'Mozambique', 'flag': '🇲🇿'},
    {'code': '+260', 'country': 'Zambia', 'flag': '🇿🇲'},
    {'code': '+261', 'country': 'Madagascar', 'flag': '🇲🇬'},
    {'code': '+262', 'country': 'Réunion', 'flag': '🇷🇪'},
    {'code': '+263', 'country': 'Zimbabwe', 'flag': '🇿🇼'},
    {'code': '+264', 'country': 'Namibia', 'flag': '🇳🇦'},
    {'code': '+265', 'country': 'Malawi', 'flag': '🇲🇼'},
    {'code': '+266', 'country': 'Lesotho', 'flag': '🇱🇸'},
    {'code': '+267', 'country': 'Botswana', 'flag': '🇧🇼'},
    {'code': '+268', 'country': 'Eswatini', 'flag': '🇸🇿'},
    {'code': '+269', 'country': 'Comoros', 'flag': '🇰🇲'},
    {'code': '+290', 'country': 'Saint Helena', 'flag': '🇸🇭'},
    {'code': '+291', 'country': 'Eritrea', 'flag': '🇪🇷'},
    {'code': '+297', 'country': 'Aruba', 'flag': '🇦🇼'},
    {'code': '+298', 'country': 'Faroe Islands', 'flag': '🇫🇴'},
    {'code': '+299', 'country': 'Greenland', 'flag': '🇬🇱'},
    {'code': '+350', 'country': 'Gibraltar', 'flag': '🇬🇮'},
    {'code': '+351', 'country': 'Portugal', 'flag': '🇵🇹'},
    {'code': '+352', 'country': 'Luxembourg', 'flag': '🇱🇺'},
    {'code': '+353', 'country': 'Ireland', 'flag': '🇮🇪'},
    {'code': '+354', 'country': 'Iceland', 'flag': '🇮🇸'},
    {'code': '+355', 'country': 'Albania', 'flag': '🇦🇱'},
    {'code': '+356', 'country': 'Malta', 'flag': '🇲🇹'},
    {'code': '+357', 'country': 'Cyprus', 'flag': '🇨🇾'},
    {'code': '+358', 'country': 'Finland', 'flag': '🇫🇮'},
    {'code': '+359', 'country': 'Bulgaria', 'flag': '🇧🇬'},
    {'code': '+370', 'country': 'Lithuania', 'flag': '🇱🇹'},
    {'code': '+371', 'country': 'Latvia', 'flag': '🇱🇻'},
    {'code': '+372', 'country': 'Estonia', 'flag': '🇪🇪'},
    {'code': '+373', 'country': 'Moldova', 'flag': '🇲🇩'},
    {'code': '+374', 'country': 'Armenia', 'flag': '🇦🇲'},
    {'code': '+375', 'country': 'Belarus', 'flag': '🇧🇾'},
    {'code': '+376', 'country': 'Andorra', 'flag': '🇦🇩'},
    {'code': '+377', 'country': 'Monaco', 'flag': '🇲🇨'},
    {'code': '+378', 'country': 'San Marino', 'flag': '🇸🇲'},
    {'code': '+380', 'country': 'Ukraine', 'flag': '🇺🇦'},
    {'code': '+381', 'country': 'Serbia', 'flag': '🇷🇸'},
    {'code': '+382', 'country': 'Montenegro', 'flag': '🇲🇪'},
    {'code': '+383', 'country': 'Kosovo', 'flag': '🇽🇰'},
    {'code': '+385', 'country': 'Croatia', 'flag': '🇭🇷'},
    {'code': '+386', 'country': 'Slovenia', 'flag': '🇸🇮'},
    {'code': '+387', 'country': 'Bosnia', 'flag': '🇧🇦'},
    {'code': '+389', 'country': 'North Macedonia', 'flag': '🇲🇰'},
    {'code': '+420', 'country': 'Czech Republic', 'flag': '🇨🇿'},
    {'code': '+421', 'country': 'Slovakia', 'flag': '🇸🇰'},
    {'code': '+423', 'country': 'Liechtenstein', 'flag': '🇱🇮'},
    {'code': '+500', 'country': 'Falkland Islands', 'flag': '🇫🇰'},
    {'code': '+501', 'country': 'Belize', 'flag': '🇧🇿'},
    {'code': '+502', 'country': 'Guatemala', 'flag': '🇬🇹'},
    {'code': '+503', 'country': 'El Salvador', 'flag': '🇸🇻'},
    {'code': '+504', 'country': 'Honduras', 'flag': '🇭🇳'},
    {'code': '+505', 'country': 'Nicaragua', 'flag': '🇳🇮'},
    {'code': '+506', 'country': 'Costa Rica', 'flag': '🇨🇷'},
    {'code': '+507', 'country': 'Panama', 'flag': '🇵🇦'},
    {'code': '+508', 'country': 'Saint Pierre', 'flag': '🇵🇲'},
    {'code': '+509', 'country': 'Haiti', 'flag': '🇭🇹'},
    {'code': '+590', 'country': 'Guadeloupe', 'flag': '🇬🇵'},
    {'code': '+591', 'country': 'Bolivia', 'flag': '🇧🇴'},
    {'code': '+592', 'country': 'Guyana', 'flag': '🇬🇾'},
    {'code': '+593', 'country': 'Ecuador', 'flag': '🇪🇨'},
    {'code': '+594', 'country': 'French Guiana', 'flag': '🇬🇫'},
    {'code': '+595', 'country': 'Paraguay', 'flag': '🇵🇾'},
    {'code': '+596', 'country': 'Martinique', 'flag': '🇲🇶'},
    {'code': '+597', 'country': 'Suriname', 'flag': '🇸🇷'},
    {'code': '+598', 'country': 'Uruguay', 'flag': '🇺🇾'},
    {'code': '+599', 'country': 'Curaçao', 'flag': '🇨🇼'},
    {'code': '+670', 'country': 'East Timor', 'flag': '🇹🇱'},
    {'code': '+672', 'country': 'Antarctica', 'flag': '🇦🇶'},
    {'code': '+673', 'country': 'Brunei', 'flag': '🇧🇳'},
    {'code': '+674', 'country': 'Nauru', 'flag': '🇳🇷'},
    {'code': '+675', 'country': 'Papua New Guinea', 'flag': '🇵🇬'},
    {'code': '+676', 'country': 'Tonga', 'flag': '🇹🇴'},
    {'code': '+677', 'country': 'Solomon Islands', 'flag': '🇸🇧'},
    {'code': '+678', 'country': 'Vanuatu', 'flag': '🇻🇺'},
    {'code': '+679', 'country': 'Fiji', 'flag': '🇫🇯'},
    {'code': '+680', 'country': 'Palau', 'flag': '🇵🇼'},
    {'code': '+681', 'country': 'Wallis and Futuna', 'flag': '🇼🇫'},
    {'code': '+682', 'country': 'Cook Islands', 'flag': '🇨🇰'},
    {'code': '+683', 'country': 'Niue', 'flag': '🇳🇺'},
    {'code': '+685', 'country': 'Samoa', 'flag': '🇼🇸'},
    {'code': '+686', 'country': 'Kiribati', 'flag': '🇰🇮'},
    {'code': '+687', 'country': 'New Caledonia', 'flag': '🇳🇨'},
    {'code': '+688', 'country': 'Tuvalu', 'flag': '🇹🇻'},
    {'code': '+689', 'country': 'French Polynesia', 'flag': '🇵🇫'},
    {'code': '+690', 'country': 'Tokelau', 'flag': '🇹🇰'},
    {'code': '+691', 'country': 'Micronesia', 'flag': '🇫🇲'},
    {'code': '+692', 'country': 'Marshall Islands', 'flag': '🇲🇭'},
    {'code': '+850', 'country': 'North Korea', 'flag': '🇰🇵'},
    {'code': '+852', 'country': 'Hong Kong', 'flag': '🇭🇰'},
    {'code': '+853', 'country': 'Macau', 'flag': '🇲🇴'},
    {'code': '+855', 'country': 'Cambodia', 'flag': '🇰🇭'},
    {'code': '+856', 'country': 'Laos', 'flag': '🇱🇦'},
    {'code': '+880', 'country': 'Bangladesh', 'flag': '🇧🇩'},
    {'code': '+886', 'country': 'Taiwan', 'flag': '🇹🇼'},
    {'code': '+960', 'country': 'Maldives', 'flag': '🇲🇻'},
    {'code': '+961', 'country': 'Lebanon', 'flag': '🇱🇧'},
    {'code': '+962', 'country': 'Jordan', 'flag': '🇯🇴'},
    {'code': '+963', 'country': 'Syria', 'flag': '🇸🇾'},
    {'code': '+964', 'country': 'Iraq', 'flag': '🇮🇶'},
    {'code': '+965', 'country': 'Kuwait', 'flag': '🇰🇼'},
    {'code': '+966', 'country': 'Saudi Arabia', 'flag': '🇸🇦'},
    {'code': '+967', 'country': 'Yemen', 'flag': '🇾🇪'},
    {'code': '+968', 'country': 'Oman', 'flag': '🇴🇲'},
    {'code': '+970', 'country': 'Palestine', 'flag': '🇵🇸'},
    {'code': '+971', 'country': 'UAE', 'flag': '🇦🇪'},
    {'code': '+972', 'country': 'Israel', 'flag': '🇮🇱'},
    {'code': '+973', 'country': 'Bahrain', 'flag': '🇧🇭'},
    {'code': '+974', 'country': 'Qatar', 'flag': '🇶🇦'},
    {'code': '+975', 'country': 'Bhutan', 'flag': '🇧🇹'},
    {'code': '+976', 'country': 'Mongolia', 'flag': '🇲🇳'},
    {'code': '+977', 'country': 'Nepal', 'flag': '🇳🇵'},
    {'code': '+992', 'country': 'Tajikistan', 'flag': '🇹🇯'},
    {'code': '+993', 'country': 'Turkmenistan', 'flag': '🇹🇲'},
    {'code': '+994', 'country': 'Azerbaijan', 'flag': '🇦🇿'},
    {'code': '+995', 'country': 'Georgia', 'flag': '🇬🇪'},
    {'code': '+996', 'country': 'Kyrgyzstan', 'flag': '🇰🇬'},
    {'code': '+998', 'country': 'Uzbekistan', 'flag': '🇺🇿'},
  ];

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  int get _completedFields {
    int count = 0;
    if (_phoneValid) count++;
    if (_emailValid) count++;
    if (_passwordValid) count++;
    if (_confirmPasswordValid) count++;
    return count;
  }

  Color get _progressColor {
    switch (_completedFields) {
      case 1:
        return Colors.red;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.yellow.shade700;
      case 4:
        return Colors.green;
      default:
        return Colors.grey.shade300;
    }
  }

  double get _progressValue {
    return _completedFields / 4;
  }

  void _validatePhone(String value) {
    setState(() {
      if (value.isEmpty) {
        _phoneError = null;
        _phoneValid = false;
      } else if (value.length < 7 || value.length > 15) {
        _phoneError = 'Phone number must be 7-15 digits';
        _phoneValid = false;
      } else if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
        _phoneError = 'Please enter only numbers';
        _phoneValid = false;
      } else {
        _phoneError = null;
        _phoneValid = true;
      }
    });
  }

  void _validateEmail(String value) {
    setState(() {
      if (value.isEmpty) {
        _emailError = null;
        _emailValid = false;
      } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
        _emailError = 'Please enter a valid email address';
        _emailValid = false;
      } else {
        _emailError = null;
        _emailValid = true;
      }
    });
  }

  void _validatePassword(String value) {
    setState(() {
      if (value.isEmpty) {
        _passwordError = null;
        _passwordValid = false;
      } else if (value.length < 6) {
        _passwordError = 'Password must be at least 6 characters';
        _passwordValid = false;
      } else {
        _passwordError = null;
        _passwordValid = true;
        // Re-validate confirm password if it's filled
        if (_confirmPasswordController.text.isNotEmpty) {
          _validateConfirmPassword(_confirmPasswordController.text);
        }
      }
    });
  }

  void _validateConfirmPassword(String value) {
    setState(() {
      if (value.isEmpty) {
        _confirmPasswordError = null;
        _confirmPasswordValid = false;
      } else if (value != _passwordController.text) {
        _confirmPasswordError = 'Passwords do not match';
        _confirmPasswordValid = false;
      } else {
        _confirmPasswordError = null;
        _confirmPasswordValid = true;
      }
    });
  }

  bool get _isFormValid {
    return _phoneValid &&
        _emailValid &&
        _passwordValid &&
        _confirmPasswordValid;
  }

  void _handleRegister() async {
    if (_isFormValid) {
      LoadingHelper.show(context, message: 'Creating account...');

      try {
        // Create user with Firebase
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

        LoadingHelper.hide(context);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          // Navigate to login screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        }
      } on FirebaseAuthException catch (e) {
        LoadingHelper.hide(context);
        String errorMessage;
        switch (e.code) {
          case 'weak-password':
            errorMessage = 'The password is too weak';
            break;
          case 'email-already-in-use':
            errorMessage = 'An account already exists with this email';
            break;
          case 'invalid-email':
            errorMessage = 'Invalid email address';
            break;
          case 'operation-not-allowed':
            errorMessage = 'Email/password accounts are not enabled';
            break;
          default:
            errorMessage = 'Registration failed: ${e.message}';
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        LoadingHelper.hide(context);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('An error occurred: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all fields correctly'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0a1128), Color(0xFF001f54), Color(0xFF034078)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),

                  // Title
                  const Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Fill in the details to get started',
                    style: TextStyle(fontSize: 16, color: Colors.white70),
                  ),

                  const SizedBox(height: 30),

                  // Progress Bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progress: $_completedFields/4 fields completed',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: Colors.grey.shade200,
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _progressValue,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: _progressColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // Phone Number Field with Country Code
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Country Code Dropdown
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: DropdownButton<String>(
                          value: _selectedCountryCode,
                          underline: const SizedBox(),
                          isExpanded: false,
                          items: _countryCodes.map((country) {
                            return DropdownMenuItem(
                              value: country['code'],
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    country['flag']!,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    country['code']!.split('-')[0],
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedCountryCode = value!;
                            });
                          },
                          selectedItemBuilder: (BuildContext context) {
                            return _countryCodes.map((country) {
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    country['flag']!,
                                    style: const TextStyle(fontSize: 20),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    country['code']!.split('-')[0],
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              );
                            }).toList();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Phone Number Input
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          style: const TextStyle(color: Colors.black),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            labelText: 'Phone Number',
                            labelStyle: TextStyle(color: Colors.grey.shade700),
                            hintText: 'Enter phone number',
                            hintStyle: TextStyle(color: Colors.grey.shade400),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: _phoneError != null
                                    ? Colors.red
                                    : Colors.grey.shade300,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: _phoneError != null
                                    ? Colors.red
                                    : Colors.blue,
                                width: 2,
                              ),
                            ),
                            prefixIcon: Icon(
                              Icons.phone_outlined,
                              color: Colors.grey.shade600,
                            ),
                            errorText: _phoneError,
                            errorMaxLines: 2,
                          ),
                          keyboardType: TextInputType.phone,
                          onChanged: _validatePhone,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Email Field
                  TextField(
                    controller: _emailController,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      labelText: 'Email',
                      labelStyle: TextStyle(color: Colors.grey.shade700),
                      hintText: 'Enter your email',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _emailError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _emailError != null ? Colors.red : Colors.blue,
                          width: 2,
                        ),
                      ),
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        color: Colors.grey.shade600,
                      ),
                      errorText: _emailError,
                      errorMaxLines: 2,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: _validateEmail,
                  ),

                  const SizedBox(height: 16),

                  // Password Field
                  TextField(
                    controller: _passwordController,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      labelText: 'Password',
                      labelStyle: TextStyle(color: Colors.grey.shade700),
                      hintText: 'Enter password (min 6 characters)',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _passwordError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _passwordError != null
                              ? Colors.red
                              : Colors.blue,
                          width: 2,
                        ),
                      ),
                      prefixIcon: Icon(
                        Icons.lock_outlined,
                        color: Colors.grey.shade600,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _passwordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey.shade600,
                        ),
                        onPressed: () {
                          setState(() {
                            _passwordVisible = !_passwordVisible;
                          });
                        },
                      ),
                      errorText: _passwordError,
                      errorMaxLines: 2,
                    ),
                    obscureText: !_passwordVisible,
                    onChanged: _validatePassword,
                  ),

                  const SizedBox(height: 16),

                  // Confirm Password Field
                  TextField(
                    controller: _confirmPasswordController,
                    style: const TextStyle(color: Colors.black),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      labelText: 'Confirm Password',
                      labelStyle: TextStyle(color: Colors.grey.shade700),
                      hintText: 'Re-enter your password',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _confirmPasswordError != null
                              ? Colors.red
                              : Colors.grey.shade300,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _confirmPasswordError != null
                              ? Colors.red
                              : Colors.blue,
                          width: 2,
                        ),
                      ),
                      prefixIcon: Icon(
                        Icons.lock_outlined,
                        color: Colors.grey.shade600,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _confirmPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: Colors.grey.shade600,
                        ),
                        onPressed: () {
                          setState(() {
                            _confirmPasswordVisible = !_confirmPasswordVisible;
                          });
                        },
                      ),
                      errorText: _confirmPasswordError,
                      errorMaxLines: 2,
                    ),
                    obscureText: !_confirmPasswordVisible,
                    onChanged: _validateConfirmPassword,
                  ),

                  const SizedBox(height: 30),

                  // Create Account Button
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    child: ElevatedButton(
                      onPressed: _isFormValid ? _handleRegister : null,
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
                        'Create Account',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _isFormValid
                              ? Colors.white
                              : Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Already have account link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Already have an account? ',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
