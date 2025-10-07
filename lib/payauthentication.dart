import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SecurePay Mobile',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: AuthenticatePaymentPageWidget(),
    );
  }
}

class AuthenticatePaymentPageWidget extends StatefulWidget {
  const AuthenticatePaymentPageWidget({super.key});

  static String routeName = 'AuthenticatePaymentPage';
  static String routePath = '/authenticatePaymentPage';

  @override
  State<AuthenticatePaymentPageWidget> createState() =>
      _AuthenticatePaymentPageWidgetState();
}

class _AuthenticatePaymentPageWidgetState
    extends State<AuthenticatePaymentPageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: Color(0xFFF8F9FA), // Soft grey background
        body: SafeArea(
          top: true,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo Placeholder
                Padding(
                  padding: EdgeInsets.only(bottom: 80),
                  child: Image.asset(
                    'assets/images/Logo.png', // Your logo image path
                    width: 205.36,
                    height: 152.9,
                    fit: BoxFit.fitWidth,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 205.36,
                        height: 152.9,
                        color: Colors.grey[200],
                        child: Center(
                          child: Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 80,
                            color: Colors.grey[600],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Authentication Card
                Padding(
                  padding: EdgeInsets.all(32),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 20,
                          color: Color(0x1A000000), // Soft shadow
                          offset: Offset(0, 4),
                        )
                      ],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.blue, // Blue circular icon background
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.security, // White shield icon
                                color: Colors.white,
                                size: 40,
                              ),
                            ),
                          ),
                          SizedBox(height: 24), // Spacing
                          Column(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              Text(
                                'Authenticate Payment',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter', // Using generic font family
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A1A1A), // Dark text
                                  fontSize: 24,
                                ),
                              ),
                              SizedBox(height: 16), // Spacing
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Text(
                                    'MWK90000', // Placeholder for Amount
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A1A1A),
                                      fontSize: 32,
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Amarylis Hotel', // Placeholder for Merchant
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      color: Color(0xFF757575), // Muted text
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          SizedBox(height: 24), // Spacing
                          Column(
                            mainAxisSize: MainAxisSize.max,
                            children: [
                              // Authenticate with Biometrics Button
                              ElevatedButton.icon(
                                onPressed: () {
                                  print('Authenticate with Biometrics button pressed ...');
                                },
                                icon: Icon(
                                  Icons.fingerprint, // Fingerprint icon
                                  size: 24,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  'Authenticate with Biometrics',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue, // Blue, full-width
                                  minimumSize: Size(double.infinity, 56),
                                  padding: EdgeInsets.symmetric(horizontal: 24),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                              SizedBox(height: 16), // Spacing
                              // Cancel Button
                              TextButton(
                                onPressed: () {
                                  print('Cancel button pressed ...');
                                },
                                style: TextButton.styleFrom(
                                  minimumSize: Size(double.infinity, 48),
                                  padding: EdgeInsets.symmetric(horizontal: 24),
                                  backgroundColor: Colors.transparent,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  'Cancel',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF757575), // Subtle text
                                    fontSize: 16,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}