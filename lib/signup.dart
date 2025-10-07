import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For TextInputFormatter
import 'package:intl/intl.dart'; // For date formatting
import 'package:supabase_flutter/supabase_flutter.dart'; // Import Supabase
import 'package:securepay/auth/auth_services.dart'; // Import your AuthService
import 'package:securepay/login.dart'; // Import your login page
import 'package:securepay/home.dart'; // Import your home page

class SignupPageWidget extends StatefulWidget {
  const SignupPageWidget({super.key});

  static String routeName = 'SignupPage';
  static String routePath = '/signupPage';

  @override
  State<SignupPageWidget> createState() => _SignupPageWidgetState();
}

class _SignupPageWidgetState extends State<SignupPageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final formKey = GlobalKey<FormState>(); // Added for form validation

  final fullNameController = TextEditingController();
  final dobController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();


  bool passwordVisibility = false;
  bool confirmPasswordVisibility = false;
  bool acceptTerms = false;
  bool acceptPrivacy = false;
  bool _isLoading = false; // Added for loading state

  DateTime? selectedDate;

  // Initialize AuthService
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    // Access the globally initialized Supabase client
    _authService = AuthService(Supabase.instance.client); // Correct way to initialize AuthService
  }

  @override
  void dispose() {
    fullNameController.dispose();
    dobController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF110580), // Your primary blue
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF110580), // Your primary blue
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        dobController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  // Function to handle signup logic
  Future<void> _handleSignUp() async {
    if (!formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields correctly.')),
      );
      return;
    }

    if (!acceptTerms || !acceptPrivacy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must accept both Terms and Privacy Policy.')),
      );
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final AuthResponse response = await _authService.signUpWithEmailPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        fullName: fullNameController.text.trim(),
        dob: dobController.text.trim(),
        phoneNumber: phoneController.text.trim(),
      );

      if (response.user != null) {
        // User signed up successfully in auth.users


        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign up successful! Please log in.')),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginPageWidget()),
        );
      }
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign up failed: ${e.message}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An unexpected error occurred: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: const Color(0xFFF8F9FA), // Soft grey background
        body: SafeArea(
          top: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  _buildLogo(),
                  const SizedBox(height: 32),

                  // Welcome Card
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 12,
                            color: Color(0x1A000000),
                            offset: Offset(0.0, 6),
                          )
                        ],
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.max,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Welcome Header
                            Column(
                              mainAxisSize: MainAxisSize.max,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Text(
                                  'Create Account',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: Text(
                                    'Fill out the information below to create your SecurePay account.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 16,
                                      color: Colors.grey[600],
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Signup Form Fields
                            Form( // Wrapped form fields in a Form widget
                              key: formKey,
                              autovalidateMode: AutovalidateMode.onUserInteraction, // Validate on user interaction
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  // Full Name Field
                                  _buildTextField(
                                    controller: fullNameController,
                                    hintText: 'Full Name',
                                    icon: Icons.person_outline_rounded,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Full Name is required';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),

                                  // Date of Birth Field
                                  _buildTextField(
                                    controller: dobController,
                                    hintText: 'Date of Birth (YYYY-MM-DD)',
                                    icon: Icons.calendar_today_rounded,
                                    readOnly: true,
                                    onTap: () => _selectDate(context),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Date of Birth is required';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),

                                  // Email Field
                                  _buildTextField(
                                    controller: emailController,
                                    hintText: 'Email address',
                                    icon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Email is required';
                                      }
                                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                                        return 'Enter a valid email address';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),

                                  // Phone Number Field
                                  _buildTextField(
                                    controller: phoneController,
                                    hintText: 'Phone Number',
                                    icon: Icons.phone_outlined,
                                    keyboardType: TextInputType.phone,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Phone Number is required';
                                      }
                                      if (value.length < 10) { // Basic check
                                        return 'Enter a valid phone number';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),

                                  // Password Field
                                  _buildPasswordField(
                                    controller: passwordController,
                                    hintText: 'Password',
                                    visibility: passwordVisibility,
                                    onVisibilityToggle: () {
                                      setState(() {
                                        passwordVisibility = !passwordVisibility;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Password is required';
                                      }
                                      if (value.length < 6) {
                                        return 'Password must be at least 6 characters';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),

                                  // Confirm Password Field
                                  _buildPasswordField(
                                    controller: confirmPasswordController,
                                    hintText: 'Confirm Password',
                                    visibility: confirmPasswordVisibility,
                                    onVisibilityToggle: () {
                                      setState(() {
                                        confirmPasswordVisibility = !confirmPasswordVisibility;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Confirm Password is required';
                                      }
                                      if (value != passwordController.text) {
                                        return 'Passwords do not match';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),


                                  const SizedBox(height: 20),

                                  // Terms and Conditions Checkbox
                                  _buildCheckboxTile(
                                    value: acceptTerms,
                                    onChanged: (newValue) {
                                      setState(() {
                                        acceptTerms = newValue!;
                                      });
                                    },
                                    title: 'I accept the Terms and Conditions',
                                  ),
                                  const SizedBox(height: 10),

                                  // Privacy Policy Checkbox
                                  _buildCheckboxTile(
                                    value: acceptPrivacy,
                                    onChanged: (newValue) {
                                      setState(() {
                                        acceptPrivacy = newValue!;
                                      });
                                    },
                                    title: 'I accept the Privacy Policy',
                                  ),
                                  const SizedBox(height: 20),

                                  // Sign Up Button
                                  ElevatedButton(
                                    onPressed: _isLoading ? null : _handleSignUp, // Connect to _handleSignUp
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF110580), // Primary blue
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(double.infinity, 56),
                                      padding: const EdgeInsets.symmetric(horizontal: 24),
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const CircularProgressIndicator(color: Colors.white)
                                        : const Text(
                                      'Sign Up',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Back to Login Link
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Already have an account? ',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    color: Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    print('Sign In pressed...');
                                    Navigator.of(context).pushReplacement( // Navigate to login page
                                      MaterialPageRoute(builder: (context) => const LoginPageWidget()),
                                    );
                                  },
                                  child: const Text(
                                    'Sign In', // Changed from 'Sign Up' to 'Sign In'
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: Color(0xFF110580), // Primary blue
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ✅ Logo widget
  Widget _buildLogo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        'assets/images/securepay_logo.png',
        width: 253.66,
        height: 128,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 253.66,
          height: 128,
          decoration: BoxDecoration(
            color: const Color(0xFF110580),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Center(
            child: Text(
              'SecurePay',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Helper method for building common text fields
  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    IconData? icon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    VoidCallback? onTap,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator, // Added validator parameter
  }) {
    return Container(
      width: double.infinity,
      child: TextFormField(
        controller: controller,
        autofocus: false,
        textCapitalization: TextCapitalization.none,
        textInputAction: TextInputAction.next,
        obscureText: false,
        readOnly: readOnly,
        onTap: onTap,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator, // Applied validator
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            fontFamily: 'Inter',
            color: Colors.grey[600],
            fontSize: 16,
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.grey[300]!,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: Color(0xFF110580), // Primary blue
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          errorBorder: OutlineInputBorder( // Added error border style
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedErrorBorder: OutlineInputBorder( // Added focused error border style
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          filled: true,
          fillColor: const Color(0xFFF8F9FA), // Light grey background
          contentPadding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          prefixIcon: icon != null
              ? Icon(
            icon,
            color: Colors.grey[600],
            size: 20,
          )
              : null,
        ),
        style: const TextStyle(
          fontFamily: 'Inter',
          color: Colors.black87,
          fontSize: 16,
        ),
      ),
    );
  }

  // Helper method for building password fields
  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hintText,
    required bool visibility,
    required VoidCallback onVisibilityToggle,
    String? Function(String?)? validator, // Added validator parameter
  }) {
    return Container(
      width: double.infinity,
      child: TextFormField(
        controller: controller,
        autofocus: false,
        textCapitalization: TextCapitalization.none,
        textInputAction: TextInputAction.done,
        obscureText: !visibility,
        validator: validator, // Applied validator
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            fontFamily: 'Inter',
            color: Colors.grey[600],
            fontSize: 16,
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.grey[300]!,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: Color(0xFF110580),
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          errorBorder: OutlineInputBorder( // Added error border style
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedErrorBorder: OutlineInputBorder( // Added focused error border style
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          filled: true,
          fillColor: const Color(0xFFF8F9FA),
          contentPadding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          prefixIcon: Icon(
            Icons.lock_outlined,
            color: Colors.grey[600],
            size: 20,
          ),
          suffixIcon: InkWell(
            onTap: onVisibilityToggle,
            child: Icon(
              visibility ? Icons.visibility_outlined : Icons.visibility_off_outlined,
              color: Colors.grey[600],
              size: 20,
            ),
          ),
        ),
        style: const TextStyle(
          fontFamily: 'Inter',
          color: Colors.black87,
          fontSize: 16,
        ),
      ),
    );
  }

  // Helper method for building checkbox tiles
  Widget _buildCheckboxTile({
    required bool value,
    required ValueChanged<bool?> onChanged,
    required String title,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Checkbox(
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF110580), // Primary blue
          checkColor: Colors.white,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(!value), // Toggle checkbox on text tap
            child: Text(
              title,
              style: TextStyle(
                fontFamily: 'Inter',
                color: Colors.grey[700],
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
