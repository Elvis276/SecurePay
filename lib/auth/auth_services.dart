import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crypto/crypto.dart'; // Import for SHA256 hashing
import 'dart:convert'; // For utf8.encode

class AuthService {
  final SupabaseClient _supabase;

  AuthService(this._supabase);

  // Helper to hash PIN using SHA256
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin); // Data to be hashed
    final digest = sha256.convert(bytes); // Hash it
    return digest.toString(); // Get the hex string
  }

  // Sign in with email and password
  Future<AuthResponse> signInWithEmailPassword(
      String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Sign in with OTP (Magic Link or Email OTP)
  Future<void> signInWithOtp({required String email}) async {
    await _supabase.auth.signInWithOtp(
      email: email,
      emailRedirectTo: 'io.supabase.flutterquickstart://login-callback/', // Replace with your deep link if using Magic Links
    );
  }

  // Verify OTP code
  Future<AuthResponse> verifyOtp({required String email, required String token}) async {
    return await _supabase.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.email, // Or OtpType.sms if using phone
    );
  }

  // Sign up with email, password, and additional user data
  Future<AuthResponse> signUpWithEmailPassword({
    required String email,
    required String password,
    String? fullName,
    String? dob, // Date of Birth as String (e.g., 'YYYY-MM-DD')
    String? phoneNumber,
    // PIN is handled separately after user creation
  }) async {
    final Map<String, dynamic> userMetadata = {};
    if (fullName != null) {
      userMetadata['full_name'] = fullName;
    }
    if (dob != null) {
      userMetadata['date_of_birth'] = dob;
    }

    if (email.isNotEmpty) {
      return await _supabase.auth.signUp(
        email: email,
        password: password,
        data: userMetadata, // Pass other fields as user_metadata
      );
    } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
      return await _supabase.auth.signUp(
        phone: phoneNumber,
        password: password, // Password is still required for phone sign-up
        data: userMetadata,
      );
    } else {
      throw AuthException('You must provide either an email or a phone number for signup.');
    }
  }

  // Store hashed PIN directly in the user_pins table
  Future<void> storeHashedPin(String userId, String pin) async {
    final hashedPin = _hashPin(pin);
    try {
      await _supabase
          .from('user_pins')
          .upsert({'user_id': userId, 'hashed_pin': hashedPin}, onConflict: 'user_id');
    } catch (e) {
      throw Exception('Failed to store PIN: $e');
    }
  }

  // New: Retrieve hashed PIN and verify
  Future<bool> verifyPin(String userId, String pin) async {
    final enteredPinHash = _hashPin(pin);

    try {
      final data = await _supabase
          .from('user_pins')
          .select('hashed_pin')
          .eq('user_id', userId)
          .maybeSingle(); // returns Map<String, dynamic>? or null

      if (data == null) {
        print('PIN not found for user.');
        return false;
      }

      final storedHashedPin = data['hashed_pin'] as String;
      return enteredPinHash == storedHashedPin;
    } catch (e) {
      print('Error fetching PIN: $e');
      return false;
    }
  }


  // Sign out the current user
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // Get the current user session
  Session? getCurrentSession() {
    return _supabase.auth.currentSession;
  }

  // Get the current user
  User? getCurrentUser() {
    return _supabase.auth.currentUser;
  }

  // Listen to authentication state changes
  Stream<AuthState> onAuthStateChange() {
    return _supabase.auth.onAuthStateChange;
  }

  // Send password reset email (can be used for PIN recovery)
  Future<void> resetPasswordForEmail(String email) async {
    await _supabase.auth.resetPasswordForEmail(email);
  }

  // Update user metadata (e.g., for other profile fields)
  Future<UserResponse> updateUserMetadata({String? fullName, String? dob, String? phoneNumber}) async {
    final Map<String, dynamic> updates = {};
    if (fullName != null) {
      updates['full_name'] = fullName;
    }
    if (dob != null) {
      updates['date_of_birth'] = dob;
    }
    if (phoneNumber != null) {
      updates['phone_number'] = phoneNumber;
    }
    return await _supabase.auth.updateUser(UserAttributes(data: updates));
  }
}
