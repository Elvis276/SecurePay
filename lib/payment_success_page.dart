import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentSuccessPage extends StatefulWidget {
  final String merchantName;
  final String amount;
  final String transactionId;
  final String paymentMethod; // e.g., "Visa •••• 1234"

  const PaymentSuccessPage({
    super.key,
    required this.merchantName,
    required this.amount,
    required this.transactionId,
    required this.paymentMethod,
  });

  @override
  State<PaymentSuccessPage> createState() => _PaymentSuccessPageState();
}

class _PaymentSuccessPageState extends State<PaymentSuccessPage> {
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _saveTransaction(); // ✅ Call the function immediately upon widget creation
  }

  Future<void> _saveTransaction() async {
    setState(() {
      _isSaving = true;
    });

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      // In a real app, you would handle this gracefully (e.g., show an error snackbar).
      print("Error: User not logged in, cannot save transaction.");
      setState(() {
        _isSaving = false;
      });
      return;
    }

    try {
      await supabase.from('transactions').insert({
        'user_id': user.id,
        'merchant': widget.merchantName,
        'amount': widget.amount,
        'transaction_id': widget.transactionId,
        'payment_method': widget.paymentMethod,
        'status': 'Completed',
      });
      print("Transaction saved successfully!");
    } catch (e) {
      print("Error saving transaction: $e");
      // You could show a user-facing error here.
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now().toLocal();
    final String formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(now);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF0A0D62),
        title: const Text(
          "Payment Successful",
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 100),
                const SizedBox(height: 16),
                const Text(
                  "Payment Successful",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 24),

                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        _buildDetailRow("Amount Paid:", widget.amount),
                        _buildDetailRow("Merchant:", widget.merchantName),
                        _buildDetailRow("Date & Time:", formattedDate),
                        _buildDetailRow("Transaction ID:", widget.transactionId),
                        _buildDetailRow("Payment Method:", widget.paymentMethod),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () {
                    // Navigate back to the previous screen.
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0A0D62),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: const Text(
                    "Done",
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                  ),

                )
              ],
            ),
          ),
          if (_isSaving)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 16, color: Colors.black54)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}