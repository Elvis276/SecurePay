import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabase = Supabase.instance.client;

class SettingsPage1Widget extends StatefulWidget {
  const SettingsPage1Widget({super.key});

  static String routeName = 'SettingsPage1';
  static String routePath = '/settingsPage1';

  @override
  State<SettingsPage1Widget> createState() => _SettingsPage1WidgetState();
}

class _SettingsPage1WidgetState extends State<SettingsPage1Widget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  bool biometricEnabled = false;
  bool twoFactorEnabled = false;
  List<Map<String, dynamic>> paymentMethods = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricSetting();
    _loadTwoFactorSetting();
    _loadPaymentMethods();
  }

  /// Load biometric setting from Supabase
  Future<void> _loadBiometricSetting() async {
    try {
      final response = await supabase
          .from('user_settings')
          .select('biometric_enabled')
          .eq('user_id', supabase.auth.currentUser!.id)
          .maybeSingle();
      setState(() {
        biometricEnabled = response?['biometric_enabled'] ?? false;
      });
    } catch (e) {
      print('Error loading biometric setting: $e');
    }
  }

  /// Toggle biometric and update Supabase
  Future<void> _toggleBiometric(bool value) async {
    setState(() => biometricEnabled = value);
    try {
      await supabase.from('user_settings').upsert({
        'user_id': supabase.auth.currentUser!.id,
        'biometric_enabled': biometricEnabled,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Biometric ${biometricEnabled ? "enabled" : "disabled"}')),
      );
    } catch (e) {
      print('Error updating biometric: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating biometric')),
      );
    }
  }

  /// Load two-factor authentication setting
  Future<void> _loadTwoFactorSetting() async {
    try {
      final response = await supabase
          .from('user_settings')
          .select('two_factor_enabled')
          .eq('user_id', supabase.auth.currentUser!.id)
          .maybeSingle();
      setState(() {
        twoFactorEnabled = response?['two_factor_enabled'] ?? false;
      });
    } catch (e) {
      print('Error loading 2FA setting: $e');
    }
  }

  /// Toggle 2FA and update Supabase
  Future<void> _toggleTwoFactor(bool value) async {
    setState(() => twoFactorEnabled = value);
    try {
      await supabase.from('user_settings').upsert({
        'user_id': supabase.auth.currentUser!.id,
        'two_factor_enabled': twoFactorEnabled,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Two-Factor Authentication ${twoFactorEnabled ? "enabled" : "disabled"}')),
      );
    } catch (e) {
      print('Error updating 2FA: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating 2FA')),
      );
    }
  }

  /// Load payment methods from Supabase
  Future<void> _loadPaymentMethods() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase
          .from('payment_methods')
          .select()
          .eq('user_id', supabase.auth.currentUser!.id);
      setState(() {
        paymentMethods = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      print('Error loading payment methods: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching payment methods')),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: const Color(0xFFF8F9FA),
        body: SafeArea(
          top: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 32),
                  // Logo
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FA),
                      boxShadow: const [
                        BoxShadow(
                          blurRadius: 8,
                          color: Color(0x1A000000),
                          offset: Offset(0, 2),
                        )
                      ],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/securepay_logo.png',
                          width: 190.92,
                          height: 128.3,
                          fit: BoxFit.fitWidth,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.account_balance_wallet_rounded,
                                size: 60, color: Colors.grey[600]);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Settings Title
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: const [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.settings_rounded,
                              color: Color(0xFF0A0D62), size: 28),
                          SizedBox(width: 12),
                          Text('Settings',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2C3E50),
                                  fontSize: 28)),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text('Manage your SecurePay Mobile preferences',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Color(0xFF6C757D), fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Biometric Card
                  _buildSettingCard(
                    icon: Icons.fingerprint_rounded,
                    iconBg: const Color(0xFFE3F2FD),
                    title: 'Biometric Authentication',
                    subtitle: 'Fingerprint & Face ID enabled',
                    trailing: Switch(
                      value: biometricEnabled,
                      onChanged: _toggleBiometric,
                      activeColor: const Color(0xFF007BFF),
                    ),
                  ),
                  // Two-Factor Authentication Card
                  _buildSettingCard(
                    icon: Icons.shield_rounded,
                    iconBg: const Color(0xFFFFF3E0),
                    title: 'Two-Factor Authentication',
                    subtitle: 'Extra security for payments',
                    trailing: Switch(
                      value: twoFactorEnabled,
                      onChanged: _toggleTwoFactor,
                      activeColor: const Color(0xFF007BFF),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Payment Methods Card
                  _buildSettingCard(
                    icon: Icons.credit_card_rounded,
                    iconBg: const Color(0xFFE3F2FD),
                    title: 'Payment Methods',
                    subtitle: '${paymentMethods.length} cards linked',
                    trailing: TextButton(
                      onPressed: () {
                        // Navigate to payment methods page (to manage)
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFE3F2FD),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Manage',
                          style: TextStyle(
                              color: Color(0xFF007BFF),
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // App Settings Card
                  _buildSettingCard(
                    icon: Icons.settings_suggest_rounded,
                    iconBg: const Color(0xFFE8F5E9),
                    title: 'App Settings',
                    subtitle: 'Notifications, privacy & more',
                    trailing: TextButton(
                      onPressed: () {
                        // Navigate to app settings page
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFE3F2FD),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Configure',
                          style: TextStyle(
                              color: Color(0xFF007BFF),
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingCard({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: const [
            BoxShadow(
              blurRadius: 12,
              color: Color(0x1A000000),
              offset: Offset(0, 3),
            )
          ],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Center(
                    child: Icon(icon, color: const Color(0xFF0A0D62), size: 28)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2C3E50),
                            fontSize: 18)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Color(0xFF6C757D), fontSize: 14)),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
