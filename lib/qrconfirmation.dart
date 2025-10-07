import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:securepay/payment_success_page.dart';

class QRCodeResultPageWidget extends StatefulWidget {
  final String transactionId;
  final String merchantId;
  final String amount;
  final String stripeId;

  const QRCodeResultPageWidget({
    super.key,
    required this.transactionId,
    required this.merchantId,
    required this.amount,
    required this.stripeId,
  });

  static String routeName = 'QRCodeResultPage';
  static String routePath = '/qRCodeResultPage';

  @override
  State<QRCodeResultPageWidget> createState() => _QRCodeResultPageWidgetState();
}

class _QRCodeResultPageWidgetState extends State<QRCodeResultPageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  // Local auth + secure storage
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  bool _authInProgress = false;

  void _proceedToPayment() async {
    // Check if biometrics is available before attempting to launch the flow
    final bool canAuthenticate = await _localAuth.canCheckBiometrics;
    final bool isDeviceSupported = await _localAuth.isDeviceSupported();

    if (canAuthenticate && isDeviceSupported) {
      // Biometrics available, proceed directly to the fingerprint prompt
      await _handleBiometricFlow();
    } else {
      // Biometrics not available, show a message or fall back to an alternative.
      // Since you removed the PIN option, we just show a message.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometric authentication is required but not available on this device.')),
      );
    }
  }


  Future<void> _handleBiometricFlow() async {
    setState(() => _authInProgress = true);
    try {
      final bool canCheck = await _localAuth.canCheckBiometrics;
      final bool isDeviceSupported = await _localAuth.isDeviceSupported();
      if (!canCheck && !isDeviceSupported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Biometric authentication is not available on this device.')),
        );
        setState(() => _authInProgress = false);
        return;
      }

      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to confirm payment',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: false,
          useErrorDialogs: true,
        ),
      );

      if (didAuthenticate) {
        await _processPayment(authMethod: 'biometric');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Authentication failed or canceled.')),
        );
      }
    } on PlatformException catch (e) {
      debugPrint('Biometric error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Biometric error: ${e.message}')),
      );
    } catch (e) {
      debugPrint('Biometric error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Authentication error: $e')),
      );
    } finally {
      setState(() => _authInProgress = false);
    }
  }


  // In your _QRCodeResultPageWidgetState class
  Future<void> _processPayment({required String authMethod}) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Expanded(child: Text('Processing payment...')),
              ],
            ),
          ),
        );
      },
    );

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception("User not logged in");

      // ✅ Modified select to also fetch 'brand' and 'last4'
      final cards = await supabase
          .from('cards')
          .select('stripe_customer_id, token, is_default, brand, last4')
          .eq('user_id', user.id);

      if (cards.isEmpty) {
        throw Exception('No saved card found.');
      }

      Map<String, dynamic> cardData;
      final defaultCard = cards.firstWhere(
            (c) => c['is_default'] == true,
        orElse: () => cards[0],
      );
      cardData = defaultCard;

      final storedPaymentMethodId = (cardData['token'] as String?)?.trim();
      final customerId = (cardData['stripe_customer_id'] as String?)?.trim();

      // ✅ Extract the brand and last4 from the fetched card data
      final cardBrand = cardData['brand'] as String? ?? 'N/A';
      final cardLast4 = cardData['last4'] as String? ?? 'N/A';

      final paymentMethodString = '$cardBrand •••• $cardLast4'; // ✅ Construct the new string

      debugPrint('Fetched Card Data: $cardData');
      debugPrint('Stored PM ID: "$storedPaymentMethodId" (length: ${storedPaymentMethodId?.length ?? 0})');
      debugPrint('Customer ID: "$customerId" (length: ${customerId?.length ?? 0})');

      if (storedPaymentMethodId == null || storedPaymentMethodId.isEmpty ||
          customerId == null || customerId.isEmpty) {
        throw Exception("No saved card or Stripe customer found. PM ID: '$storedPaymentMethodId', Customer ID: '$customerId'. Please add a card first.");
      }

      if (!storedPaymentMethodId.startsWith('pm_') || !customerId.startsWith('cus_')) {
        throw Exception("Invalid saved IDs. PM: '$storedPaymentMethodId', Customer: '$customerId'. Resave card.");
      }

      final amountDollars = double.tryParse(widget.amount.replaceAll(r'$', '')) ?? 0.0;
      final amountCents = (amountDollars * 100).toInt();

      final response = await http.post(
        Uri.parse('https://d572ede230ef.ngrok-free.app/create-payment-intent.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'amount': amountCents,
          'customer_id': customerId,
          'payment_method_id': storedPaymentMethodId,
          'stripe_id': widget.stripeId,
        }),
      );

      debugPrint('=== PaymentIntent Debug ===');
      debugPrint('Sent Amount (cents): $amountCents');
      debugPrint('Customer ID: $customerId');
      debugPrint('Payment Method ID: $storedPaymentMethodId');
      debugPrint('Status Code: ${response.statusCode}');
      debugPrint('Response Headers: ${response.headers}');
      debugPrint('Raw Response Body: ${response.body}');

      if (response.statusCode != 200) {
        String detailedError = 'HTTP ${response.statusCode}: ';
        try {
          final errData = jsonDecode(response.body);
          detailedError += '${errData['error'] ?? errData['message'] ?? 'Unknown backend error'}';
          debugPrint('Parsed Backend Error: $detailedError');
        } catch (parseErr) {
          detailedError += 'Non-JSON response: ${response.body.substring(0, response.body.length.clamp(0, 200))}...';
          debugPrint('Parse failed (not JSON): $parseErr');
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create payment: $detailedError'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 10),
              action: SnackBarAction(
                label: 'Copy Log',
                textColor: Colors.white,
                onPressed: () => Clipboard.setData(ClipboardData(text: detailedError)),
              ),
            ),
          );
        }
        throw Exception('Failed to create payment intent: $detailedError');
      }

      final piData = jsonDecode(response.body);
      debugPrint('PI Data: $piData');

      if (piData['status'] == 'succeeded') {
        if (mounted) Navigator.of(context).pop();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentSuccessPage(
              merchantName: widget.merchantId,
              amount: "MWK${widget.amount}",
              transactionId: widget.transactionId,
              paymentMethod: paymentMethodString, // ✅ Pass the correct string
            ),
          ),
        );
        debugPrint('Payment processed via $authMethod. PaymentIntent ID: ${piData['payment_intent_id']}');
      } else {
        if (mounted) Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: ${piData['error'] ?? piData['status']}')),
        );
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: $e')),
      );
      debugPrint('Payment error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF110580), // Deep blue background
        automaticallyImplyLeading: false, // Prevents Flutter from adding its own back button
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.white, // White back arrow
            size: 24,
          ),
          onPressed: () => Navigator.of(context).pop(), // Pop the current screen
        ),
        title: const Text(
          'Scan Result',
          style: TextStyle(
            fontFamily: 'Inter',
            color: Colors.white, // White text
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        toolbarHeight: 80, // Match the height of the other AppBar
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 32),
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0A0D62),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.qr_code_scanner, color: Color(0xFFF4F6F8), size: 60),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'QR Code Detected!',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A803C),
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Payment request found',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 8,
                        color: Color(0x1A000000),
                        offset: Offset(0.0, 2),
                      )
                    ],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.credit_card, color: Color(0xFF4285F4), size: 24),
                            SizedBox(width: 12),
                            Text(
                              'Payment Request',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildField("Merchant:", widget.merchantId),
                        const SizedBox(height: 12),
                        _buildField("Amount:", "MWK${widget.amount}"),
                        const SizedBox(height: 12),
                        _buildField("Reference:", widget.transactionId),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _proceedToPayment,
                //icon: const Icon(Icons.shield, size: 20, color: Colors.white),
                label: const Text(
                  'Proceed to Payment',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0A0D62),
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFF8F9FA),
                  minimumSize: const Size(double.infinity, 56),
                  side: const BorderSide(color: Color(0xFFE5E7EB), width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Back to Scanner',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
              fontSize: 16,
              color: Colors.black87,
            )),
        Text(value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.black87,
            )),
      ],
    );
  }
}
