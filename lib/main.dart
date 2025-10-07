import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Supabase
import 'package:flutter_stripe/flutter_stripe.dart'; // Stripe SDK
import 'package:securepay/login.dart'; // Login Page
import 'package:securepay/main_navigation_wrapper.dart'; // Main Navigation Wrapper

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Stripe
  Stripe.publishableKey =
  'pk_test_51S569V2Ii02TpwQFMkf0DbzMShQRlJcdude7jRVMHf1L7lraq6S9zIzjXcYmoXka3riXPYOyvwz72bsGY994Pj8900JUvAaOFh';
  await Stripe.instance.applySettings(); // Apply settings before using Stripe

  // ✅ Initialize Supabase
  await Supabase.initialize(
    anonKey:
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlxY3h1bXZwdm9zcnF3YmNkY3VuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ0MjU2NDIsImV4cCI6MjA3MDAwMTY0Mn0.gHBxTmOvCCCDqIIZM9gpSvsxvBnUmTRUngcK0pTQ1Tk",
    url: "https://yqcxumvpvosrqwbcdcun.supabase.co",
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ✅ Check if user is already authenticated
    final initialPage = Supabase.instance.client.auth.currentSession == null
        ? const LoginPageWidget()
        : const MainNavigationWrapper();

    return MaterialApp(
      title: 'SecurePay Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Inter',
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 60),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          contentPadding: const EdgeInsets.all(27),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: Colors.grey.shade300,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(
              width: 3,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      home: LoginPageWidget(), // ✅ Use correct initial page based on session
    );
  }
}
