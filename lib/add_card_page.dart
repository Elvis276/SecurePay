import 'package:flutter/material.dart';
import 'package:securepay/card_page.dart';
import 'package:securepay/widgets/app_navigation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddCardPage extends StatefulWidget {
  const AddCardPage({super.key});

  @override
  State<AddCardPage> createState() => _AddCardPageState();
}

class _AddCardPageState extends State<AddCardPage> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _cardHolderNameController = TextEditingController();

  bool _isLoading = false;
  CardFieldInputDetails? _cardFieldInput;

  Future<void> _saveCardToSupabase({
    required String token,
    required String customerId,
  }) async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in to save a card.')),
        );
        return;
      }

      await supabase.from('cards').insert({
        'user_id': user.id,
        'stripe_customer_id': customerId,
        'brand': _cardFieldInput!.brand,
        'last4': _cardFieldInput!.last4,
        'expiry_month': _cardFieldInput!.expiryMonth,
        'expiry_year': _cardFieldInput!.expiryYear,
        'is_default': false,
        'token': token,
        'holder_name': _cardHolderNameController.text.trim(),
      });
    } catch (e) {
      debugPrint('Supabase insert error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved with Stripe, but failed to store in Supabase: $e')),
      );
    }
  }

  void _addCard() async {
    if (_formKey.currentState!.validate()) {
      if (_cardFieldInput == null || !_cardFieldInput!.complete) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter complete card details.')),
        );
        return;
      }

      setState(() => _isLoading = true);

      try {
        final supabase = Supabase.instance.client;
        final user = supabase.auth.currentUser;
        if (user == null) throw Exception("User not logged in.");
        final email = user.email;
        final name = _cardHolderNameController.text;

        Stripe.publishableKey =
        'pk_test_51S569V2Ii02TpwQFMkf0DbzMShQRlJcdude7jRVMHf1L7lraq6S9zIzjXcYmoXka3riXPYOyvwz72bsGY994Pj8900JUvAaOFh';

        // 1️⃣ Create PaymentMethod
        final paymentMethod = await Stripe.instance.createPaymentMethod(
          params: PaymentMethodParams.card(
            paymentMethodData: PaymentMethodData(
              billingDetails: BillingDetails(
                email: user.email,
                name: _cardHolderNameController.text,
              ),
            ),
          ),
        );

        // 2️⃣ Call backend to create SetupIntent
        final response = await http.post(
          Uri.parse("https://scmerd.org/stripe/save-card.php"),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "payment_method_id": paymentMethod.id,
            "email": email,
            "name": name,
          }),
        );

        final responseData = jsonDecode(response.body);

// If backend says confirmation is needed
        if (responseData['status'] == 'requires_confirmation') {
          final clientSecret = responseData['client_secret'];

          // Confirm SetupIntent on device
          final setupIntentResult = await Stripe.instance.confirmSetupIntent(
            paymentIntentClientSecret: clientSecret, // required
            params: PaymentMethodParams.cardFromMethodId(
              paymentMethodData: PaymentMethodDataCardFromMethod(
                paymentMethodId: paymentMethod.id, // the PaymentMethod you just created
              ),
            ),
          );


          if (setupIntentResult.status == 'Succeeded') {
            final customerId = responseData['customer_id'];
            await _saveCardToSupabase(
              token: paymentMethod.id,
              customerId: customerId,
            );
            _handleSuccess();
          } else {
            throw Exception('Setup failed: ${setupIntentResult.status}');
          }

        } else if (responseData['status'] == 'succeeded') {
          // Already succeeded on backend
          final customerId = responseData['customer_id'];
          await _saveCardToSupabase(
            token: paymentMethod.id,
            customerId: customerId,
          );
          _handleSuccess();
        } else {
          throw Exception(responseData['error'] ?? 'Setup failed');
        }

      } catch (e) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        debugPrint('Error adding card: $e');
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleSuccess() {
    final newCard = SavedCard(
      cardBrand: _cardFieldInput?.brand ?? 'Card',
      maskedNumber: '**** **** **** ${_cardFieldInput?.last4 ?? ''}',
      expiryDate: '${_cardFieldInput?.expiryMonth}/${_cardFieldInput?.expiryYear}',
    );

    Navigator.pop(context, newCard);
  }

  @override
  void dispose() {
    _cardHolderNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Add a New Card'),
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
      ),
      body: SafeArea(
        top: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Column(
                  children: [
                    Icon(Icons.credit_card_rounded, size: 80, color: Color(0xFF110580)),
                    SizedBox(height: 16),
                    Text(
                      'Add a New Card',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Securely save your payment card for faster checkout.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    CardField(
                      onCardChanged: (card) {
                        setState(() {
                          _cardFieldInput = card;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _cardHolderNameController,
                      decoration: InputDecoration(
                        labelText: 'Cardholder Name',
                        hintText: 'John Doe',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter the cardholder name.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _addCard,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF110580),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                        'Save Card',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    Icon(Icons.lock, color: Colors.green, size: 24),
                    SizedBox(height: 8),
                    Text(
                      'Your card details are securely encrypted.',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      'We do not store your full card number on our servers.',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        selectedIndex: 2,
        onTabTapped: (index) {},
      ),
    );
  }
}
