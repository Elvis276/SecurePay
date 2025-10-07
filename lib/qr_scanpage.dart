import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:securepay/qrconfirmation.dart';

class QRScanPage extends StatefulWidget {
  const QRScanPage({super.key});

  @override
  State<QRScanPage> createState() => _QRScanPageState();
}

class _QRScanPageState extends State<QRScanPage> {
  bool _isProcessing = false;

  void _handleScannedCode(BuildContext context, String code) {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      final qrData = jsonDecode(code);

      if (qrData['transactionId'] != null &&
          qrData['merchantId'] != null &&
          qrData['amount'] != null &&
          qrData['stripeId'] != null) { // ✅ expect stripe_id now

        Navigator.of(context).pushReplacement(PageRouteBuilder(
          pageBuilder: (_, __, ___) => QRCodeResultPageWidget(
            transactionId: qrData['transactionId'],
            merchantId: qrData['merchantId'],
            amount: qrData['amount'],
            stripeId: qrData['stripeId'], // ✅ pass stripe_id to next screen
          ),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 400),
        ));
      } else {
        _showError(context, "Invalid QR Code: Missing fields.");
        _isProcessing = false;
      }
    } catch (e) {
      _showError(context, "Invalid QR Code format.");
      _isProcessing = false;
    }
  }


  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR Code')),
      body: MobileScanner(
        onDetect: (capture) {
          final barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            final String code = barcode.rawValue ?? '';
            if (code.isNotEmpty) {
              print('Scanned: $code');
              _handleScannedCode(context, code);
              break;
            }
          }
        },
      ),
    );
  }
}
