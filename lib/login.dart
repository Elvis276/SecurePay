import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For TextInputFormatter
import 'package:securepay/signup.dart';
import 'package:securepay/main_navigation_wrapper.dart'; // CHANGED: Import MainNavigationWrapper instead of home.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:securepay/auth/auth_services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:securepay/password_recovery_page.dart';

class LoginPageWidget extends StatefulWidget {
  const LoginPageWidget({super.key});

  static String routeName = 'LoginPage';
  static String routePath = '/loginPage';

  @override
  State<LoginPageWidget> createState() => _LoginPageWidgetWidgetState();
}

class _LoginPageWidgetWidgetState extends State<LoginPageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final formKey = GlobalKey<FormState>(); // For form validation

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoginLoading = false;
  bool _isBiometricLoading = false;
  bool _biometricsAvailable = false;

  late final AuthService _authService;
  late final LocalAuthentication _localAuth;

  @override
  void initState() {
    super.initState();
    _authService = AuthService(Supabase.instance.client);
    _localAuth = LocalAuthentication();
    _checkBiometricsAvailability();
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkBiometricsAvailability() async {
    try {
      bool canCheck = await _localAuth.canCheckBiometrics;
      List<BiometricType> availableTypes = await _localAuth.getAvailableBiometrics();
      if (!mounted) return;
      setState(() {
        _biometricsAvailable = canCheck && availableTypes.isNotEmpty;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _biometricsAvailable = false);
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    if (_isBiometricLoading) return;
    setState(() => _isBiometricLoading = true);
    try {
      final currentUser = _authService.getCurrentUser();
      if (currentUser == null) {
        _showSnack('No active session. Please sign up or log in with email/password first.');
        return;
      }

      bool authenticated = await _localAuth.authenticate(
        localizedReason: 'Authenticate to access SecurePay',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
      if (!mounted) return;
      if (authenticated) {
        _navigateToHome();
      } else {
        _showSnack('Biometric authentication failed or cancelled.');
      }
    } on PlatformException catch (e) {
      if (mounted) {
        _showSnack('Biometric error: ${e.message}');
      }
    } catch (e) {
      if (mounted) {
        _showSnack('An unexpected error occurred: $e');
      }
    } finally {
      if (mounted) setState(() => _isBiometricLoading = false);
    }
  }

  Future<void> _handlePasswordLogin() async {
    if (_isLoginLoading) return;
    if (!formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isLoginLoading = true);
    try {
      await _authService.signInWithEmailPassword(
        emailController.text.trim(),
        passwordController.text.trim(),
      );
      _navigateToHome();
    } on AuthException catch (e) {
      _showSnack('Login failed: ${e.message}');
    } catch (e) {
      _showSnack('An unexpected error occurred: $e');
    } finally {
      if (mounted) setState(() => _isLoginLoading = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationWrapper()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: const Color(0xFFF8F9FA),
        body: SafeArea(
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
                  _buildLoginCard(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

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

  Widget _buildLoginCard() {
    return Padding(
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
          child: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildHeader(
                  'Login',
                  'Use your biometrics or email and password to access your account.',
                ),
                const SizedBox(height: 24),
                if (_biometricsAvailable) ...[
                  _buildBiometricButton(),
                  const SizedBox(height: 20),
                  _buildDivider('Or log in with password'),
                  const SizedBox(height: 20),
                ],
                _buildEmailField(),
                const SizedBox(height: 20),
                _buildPasswordField(),
                const SizedBox(height: 20),
                _buildPasswordLoginButton(),
                const SizedBox(height: 12),
                _buildForgotPasswordLink(),
                const SizedBox(height: 24),
                _buildSignupLink(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String title, String subtitle) {
    return Column(
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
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
            subtitle,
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
    );
  }

  Widget _buildBiometricButton() {
    return ElevatedButton.icon(
      onPressed: _isBiometricLoading ? null : _authenticateWithBiometrics,
      icon: const Icon(Icons.fingerprint, color: Colors.white),
      label: _isBiometricLoading
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text(
        'Login with Biometrics',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white, // ✅ Explicit white text
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0A0D62),
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildDivider(String text) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              color: Colors.grey[300],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              color: Colors.grey[300],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Container(
      width: double.infinity,
      child: TextFormField(
        controller: emailController,
        autofocus: false,
        textCapitalization: TextCapitalization.none,
        textInputAction: TextInputAction.next,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(
          hintText: 'Email address',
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
          errorBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedErrorBorder: OutlineInputBorder(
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
            Icons.email_outlined,
            color: Colors.grey[600],
            size: 20,
          ),
        ),
        style: const TextStyle(
          fontFamily: 'Inter',
          color: Colors.black87,
          fontSize: 16,
        ),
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
    );
  }

  Widget _buildPasswordField() {
    return Container(
      width: double.infinity,
      child: TextFormField(
        controller: passwordController,
        autofocus: false,
        textCapitalization: TextCapitalization.none,
        textInputAction: TextInputAction.done,
        obscureText: true,
        decoration: InputDecoration(
          hintText: 'Password',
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
          errorBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              color: Colors.red,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          focusedErrorBorder: OutlineInputBorder(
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
            Icons.lock_outline_rounded,
            color: Colors.grey[600],
            size: 20,
          ),
        ),
        style: const TextStyle(
          fontFamily: 'Inter',
          color: Colors.black87,
          fontSize: 16,
        ),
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
    );
  }

  Widget _buildPasswordLoginButton() {
    return ElevatedButton(
      onPressed: _isLoginLoading ? null : _handlePasswordLogin,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0A0D62),
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      child: _isLoginLoading
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text(
        'Login with Password',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white, // ✅ Explicit white text to match
        ),
      ),
    );
  }

  Widget _buildForgotPasswordLink() {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PasswordRecoveryPageWidget(),
            ),
          );
        },
        child: const Text(
          'Forgot Password?',
          style: TextStyle(
            fontFamily: 'Inter',
            color: Color(0xFF110580),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSignupLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Don\'t have an account? ',
          style: TextStyle(
            fontFamily: 'Inter',
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SignupPageWidget()),
            );
          },
          child: const Text(
            'Sign Up',
            style: TextStyle(
              fontFamily: 'Inter',
              color: Color(0xFF110580),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
